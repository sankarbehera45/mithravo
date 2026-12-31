'use strict';

const { FieldPath } = require('firebase-admin/firestore');

const day = 86400000;
const ist = 330 * 60000;
const pageSize = 20;
const slug = value => typeof value === 'string' && /^[a-z][a-z0-9-]{0,39}$/.test(value);
const identifier = value => typeof value === 'string' && /^[A-Za-z0-9_-]{1,128}$/.test(value);
const positive = n => Number.isSafeInteger(n) && n > 0;
const text = value => typeof value === 'string' && value.trim() && value.length <= 400;
const calendarDay = instant => new Date(instant + ist).toISOString().slice(0, 10);

class InvalidSearch extends Error {}

function validate(input) {
  const allowed = ['category', 'area', 'radiusKm', 'budgetPaise', 'date', 'style', 'after'];
  if (!input || typeof input !== 'object' ||
      Object.keys(input).some(key => !allowed.includes(key)) ||
      !slug(input.category) || !slug(input.area) ||
      !positive(input.radiusKm) || input.radiusKm > 50 ||
      ('budgetPaise' in input && !positive(input.budgetPaise)) ||
      ('style' in input && !slug(input.style))) throw new InvalidSearch();
  if ('date' in input) {
    const d = input.date;
    if (typeof d !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(d) ||
        !Number.isFinite(Date.parse(d)) || calendarDay(Date.parse(d)) !== d) {
      throw new InvalidSearch();
    }
  }
  if ('after' in input) {
    const after = input.after;
    if (!after || !identifier(after.id) || !Number.isInteger(after.distanceM) ||
        after.distanceM < 0 || after.distanceM > input.radiusKm * 1000) {
      throw new InvalidSearch();
    }
  }
}

// Availability comes from server-published openings, never from the caller.
// This projection is informational. Reservation needs a new transaction.
function candidate(offer, input, now, styles) {
  if (offer.active !== true || !identifier(offer.providerId) ||
      !Number.isInteger(offer.distanceM) || offer.distanceM < 0 ||
      !positive(offer.travelLimitM) || offer.distanceM > offer.travelLimitM ||
      offer.distanceM > input.radiusKm * 1000 ||
      !positive(offer.totalPaise) || offer.totalPaise > (input.budgetPaise ?? Infinity) ||
      !styles.includes(offer.style) || (input.style && input.style !== offer.style) ||
      !positive(offer.durationMinutes) || !positive(offer.deliveryDays) ||
      !text(offer.inclusions) || !text(offer.exclusions) || !Array.isArray(offer.starts)) {
    return null;
  }
  let next = Infinity;
  for (const start of offer.starts) {
    if (!Number.isSafeInteger(start) || start < now + day || start >= next ||
        start >= 8640000000000000 - ist) continue;
    if (!input.date || calendarDay(start) === input.date) next = start;
  }
  if (!Number.isFinite(next)) return null;
  return {
    style: offer.style,
    distanceM: offer.distanceM,
    totalPaise: offer.totalPaise,
    durationMinutes: offer.durationMinutes,
    inclusions: offer.inclusions,
    exclusions: offer.exclusions,
    deliveryDays: offer.deliveryDays,
    nextStart: next,
  };
}

async function search(db, input, now = Date.now()) {
  validate(input);
  const category = db.collection('categories').doc(input.category);
  const config = (await category.get()).data();
  if (config?.active !== true || config.model !== 'scheduled' ||
      !Array.isArray(config.areas) || !config.areas.includes(input.area) ||
      !Array.isArray(config.styles) || (input.style && !config.styles.includes(input.style))) {
    return { items: [], after: null };
  }
  let query = category.collection('areas').doc(input.area).collection('offers')
    .where('active', '==', true)
    .where('distanceM', '<=', input.radiusKm * 1000)
    .orderBy('distanceM').orderBy(FieldPath.documentId());
  if (input.after) query = query.startAfter(input.after.distanceM, input.after.id);
  const { docs } = await query.limit(pageSize + 1).get();
  const matches = [];
  const refs = new Map();
  for (const doc of docs.slice(0, pageSize)) {
    const offer = doc.data();
    const terms = candidate(offer, input, now, config.styles);
    if (!terms) continue;
    refs.set(offer.providerId, db.collection('providers').doc(offer.providerId));
    matches.push({ id: offer.providerId, terms });
  }
  const profiles = refs.size ? await db.getAll(...refs.values()) : [];
  const approved = new Map();
  for (const profile of profiles) {
    const p = profile.data();
    if (p?.active === true && p.identityChecked === true && p.emailVerified === true &&
        Array.isArray(p.approvedCategories) && p.approvedCategories.includes(input.category) &&
        text(p.displayName)) approved.set(profile.id, p.displayName);
  }
  const items = matches.filter(m => approved.has(m.id))
    .map(m => ({ ...m.terms, name: approved.get(m.id) }));
  const last = docs[pageSize - 1];
  const after = docs.length > pageSize ? { id: last.id, distanceM: last.get('distanceM') } : null;
  return { items, after };
}

module.exports = { search, InvalidSearch };
