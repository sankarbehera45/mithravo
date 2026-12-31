'use strict';

const { createHash } = require('node:crypto');
const { Refused } = require('./applications');
const { approvedFor, candidate, supports } = require('./search');
const { commissionBps, hold, settle, shown } = require('./payments');
const { day, hour, minute, available, deadline, daylight } = require('./schedule');

function check(ok, code = 'conflict') {
  if (!ok) throw new Refused(code === 'input' ? 400 : code === 'denied' ? 403 : 409, code);
}
function id(value) {
  check(typeof value === 'string' && /^[a-zA-Z0-9_-]{1,128}$/.test(value), 'input');
  return value;
}
function text(value, max = 600) {
  check(typeof value === 'string' && value.trim() && value.length <= max, 'input');
  return value.trim();
}
const key = (...values) => createHash('sha256').update(JSON.stringify(values)).digest('hex');
const status = (b, now) => b.state === 'pending' && b.deadline <= now ? 'expired'
  : b.state === 'accepted' && b.payBy <= now ? 'unpaid' : b.state;
const offerRef = (db, b) => db.doc('categories/' + id(b.category) + '/areas/' + id(b.area) + '/offers/' + id(b.offerId));
const blockRef = (db, a, b) => db.doc('blocks/' + key(...[a,b].sort()));

function summary(doc, uid, now) {
  const b = doc.data();
  return { id: doc.id, role: b.provider === uid ? 'provider' : 'customer',
    state: status(b, now), start: b.start, deadline: b.deadline, terms: b.terms,
    area: b.area, category: b.category, offerId: b.offerId, updated: b.updated,
    due: b.due, reviewed: !!b.reviewed, replacement: !!b.replaces,
    payBy: b.payBy ?? null, ...shown(b, b.provider === uid) };
}

async function eligibility(db, tx, b, now, accepting) {
  const ref = offerRef(db, b);
  const [config, listing] = await tx.getAll(db.doc('categories/' + b.category), ref);
  const offer = listing.data();
  const start = b.start;
  check(Number.isSafeInteger(start) && start >= now + (accepting ? 1 : day), 'unavailable');
  check(supports(config.data(), b.area) && offer?.starts?.includes(start), 'unavailable');
  const base = candidate(offer, { radiusKm: 50 }, now - (accepting ? day : 0), config.data().styles);
  check(base && daylight(start, base.durationMinutes), 'unavailable');
  const provider = offer.providerId;
  check(provider !== b.customer && (!accepting || b.provider === provider), 'denied');
  const [profile, blocked, customer, owner] = await tx.getAll(db.doc('providers/' + provider),
    blockRef(db, b.customer, provider), db.doc('accounts/' + b.customer), db.doc('accounts/' + provider));
  const p = profile.data();
  check(!blocked.exists && !customer.get('suspended') && !owner.get('suspended'), 'denied');
  check(approvedFor(p, b.category) && available(p, offer, start, b.replaces, now), 'unavailable');
  const { nextStart, ...publicTerms } = base;
  const terms = { ...publicTerms, name: p.displayName };
  check(Object.keys(terms).every(k => b.terms?.[k] === terms[k]), 'changed');
  return { provider, profile, terms };
}

async function request(db, tx, who, input, now) {
  check(who.phone && input.adult === true, 'denied');
  const { category, area, offerId, start, terms } = input;
  const customer = who.uid;
  const requestRef = db.doc('requests/' + key(customer, id(input.retry)));
  const previous = await tx.get(requestRef);
  if (previous.exists) return { id: previous.get('booking') };
  const replaces = input.replaces ? id(input.replaces) : null;
  const args = { category, area, offerId, start, terms, customer, replaces };
  const current = await eligibility(db, tx, args, now, false);
  if (replaces) {
    const old = (await tx.get(db.doc('bookings/' + replaces))).data();
    check(old?.customer === customer && old.provider === current.provider && old.state === 'confirmed' &&
      old.start > now && start !== old.start);
  }
  const unique = db.doc('pending/' + key(customer, current.provider, start));
  const pending = await tx.get(unique);
  if (pending.exists) {
    const existing = await tx.get(db.doc('bookings/' + pending.get('booking')));
    if (existing.exists && status(existing.data(), now) === 'pending') {
      check(existing.get('offerId') === offerId && existing.get('replaces') === replaces);
      tx.set(requestRef, { booking: existing.id });
      return { id: existing.id };
    }
  }
  const ref = db.collection('bookings').doc();
  const source = input.attribution === true && ['profile', 'search', 'repeat'].includes(input.source)
    ? input.source : 'unknown';
  tx.create(ref, { ...args, terms: current.terms, provider: current.provider, source,
    commissionBps, adult: true, state: 'pending', created: now, updated: now, deadline: deadline(now),
    due: start + current.terms.durationMinutes * minute + current.terms.deliveryDays * day });
  tx.set(requestRef, { booking: ref.id });
  tx.set(unique, { booking: ref.id });
  return { id: ref.id };
}

async function change(db, tx, who, input, now) {
  const ref = db.doc('bookings/' + id(input.booking));
  const doc = await tx.get(ref), b = doc.data();
  const customer = b?.customer === who.uid, provider = b?.provider === who.uid;
  check(customer || provider, 'denied');
  const state = status(b, now);
  const { action } = input;
  const save = (state, extra = {}) => {
    tx.update(ref, { state, updated: now, ...extra });
    tx.create(ref.collection('events').doc(), { action, actor: who.uid, at: now });
    return { id: ref.id, state };
  };
  if (action === 'report' || action === 'block') {
    if (action === 'block') tx.set(blockRef(db, b.customer, b.provider), { actor: who.uid, at: now });
    tx.create(db.collection('cases').doc(), { action, booking: ref.id, actor: who.uid,
      subject: customer ? b.provider : b.customer, reason: text(input.reason), state: 'open', at: now });
    return { reported: true };
  }
  if (action === 'withdraw' || action === 'decline') {
    check(state === 'pending' && (action === 'withdraw' ? customer : provider));
    return save(customer ? 'withdrawn' : 'declined');
  }
  if (action === 'cancel') {
    check(['accepted', 'confirmed'].includes(state) && b.start > now);
    const profile = await tx.get(db.doc('providers/' + b.provider));
    tx.update(profile.ref, { reservations: profile.get('reservations').filter(r => r.id !== ref.id) });
    return save('cancelled', { reason: text(input.reason), ...settle(db, tx, ref.id, b, 'refunded', now) });
  }
  const [account, blocked] = await tx.getAll(db.doc('accounts/' + who.uid), blockRef(db,b.customer,b.provider));
  check(!account.get('suspended'), 'denied');
  if (action === 'accept') {
    check(provider && who.phone && who.email && state === 'pending');
    const { profile } = await eligibility(db, tx, b, now, true);
    const reservations = (profile.get('reservations') ?? []).filter(r =>
      r.end > now - day && r.id !== b.replaces);
    // The time is held for a day while the customer pays, never into the session.
    const payBy = Math.min(now + day, b.start - 2 * hour);
    check(payBy > now, 'unavailable');
    let payment = null;
    if (b.replaces) {
      const old = await tx.get(db.doc('bookings/' + b.replaces));
      const before = old.data();
      check(before.state === 'confirmed' && before.start > now);
      // The same price carries over. A different one is refunded and paid again.
      const same = before.payment?.state === 'held' && before.payment.amount === b.terms.totalPaise;
      if (same) payment = hold(db, tx, ref.id, b, now, old.id);
      tx.update(old.ref, { state: 'rescheduled', updated: now, replacedBy: ref.id,
        ...settle(db, tx, old.id, before, same ? 'moved' : 'refunded', now) });
    }
    reservations.push({ id: ref.id, start: b.start, end: b.start + b.terms.durationMinutes * minute,
      ...(payment ? {} : { until: payBy }) });
    tx.update(profile.ref, { reservations });
    return payment ? save('confirmed', { payment }) : save('accepted', { payBy });
  }
  if (action === 'pay') {
    check(customer && state === 'accepted' && !blocked.exists);
    const [profile, owner] = await tx.getAll(db.doc('providers/' + b.provider), db.doc('accounts/' + b.provider));
    check(profile.get('active') && !owner.get('suspended'), 'unavailable');
    // The person must have seen this exact amount.
    check(input.amount === b.terms.totalPaise, 'changed');
    tx.update(profile.ref, { reservations: profile.get('reservations').map(({ until, ...slot }) =>
      slot.id === ref.id || !until ? slot : { ...slot, until }) });
    return save('confirmed', { payment: hold(db, tx, ref.id, b, now) });
  }
  if (action === 'refund') {
    // The promised day passed and nothing was marked delivered.
    check(customer && ['confirmed', 'attended'].includes(state) && now > b.due && b.payment?.state === 'held');
    return save('refunded', settle(db, tx, ref.id, b, 'refunded', now));
  }
  if (action === 'message') {
    check(!blocked.exists && ['confirmed','attended','delivered'].includes(state), 'denied');
    const message = ref.collection('messages').doc(key(who.uid, id(input.retry)));
    if (!(await tx.get(message)).exists) {
      tx.create(message, { author: customer ? 'customer' : 'provider', body: text(input.body), at: now });
      tx.update(ref, { updated: now });
    }
    return { id: ref.id };
  }
  if (action === 'attend') {
    check(provider && state === 'confirmed' && now >= b.start);
    return save('attended');
  }
  if (action === 'deliver') {
    check(provider && state === 'attended' && !blocked.exists);
    tx.create(ref.collection('messages').doc(), { author: 'provider', at: now, body: text(input.body) });
    return save('delivered', { deliveredAt: now, followUp: now + 2 * day });
  }
  if (action === 'receive') {
    check(customer && state === 'delivered');
    return save('completed', { receivedAt: now, ...settle(db, tx, ref.id, b, 'released', now) });
  }
  if (action === 'review') {
    check(customer && state === 'completed' && !b.reviewed);
    check(Number.isInteger(input.rating) && input.rating >= 1 && input.rating <= 5, 'input');
    const profile = await tx.get(db.doc('providers/' + b.provider));
    tx.create(db.doc('reviews/' + ref.id), { provider: b.provider, rating: input.rating,
      body: text(input.body, 300), at: now, visible: true });
    tx.update(profile.ref, { count: (profile.get('count') ?? 0) + 1,
      stars: (profile.get('stars') ?? 0) + input.rating });
    return save('completed', { reviewed: true });
  }
  check(false, 'input');
}

module.exports = { request, change, check, key, summary, text, id, offerRef, blockRef, status };
