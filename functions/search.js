'use strict';

const { FieldPath } = require('firebase-admin/firestore');

const { available } = require('./schedule');
const day = 86400000;
const ist = 330 * 60000;
const pageSize = 20;
const maxRadiusKm = 50;
const maxOpenings = 30;
const slug = value => typeof value === 'string' && /^[a-z][a-z0-9-]{0,39}$/.test(value);
const identifier = value => typeof value === 'string' && /^[A-Za-z0-9_-]{1,128}$/.test(value);
const positive = n => Number.isSafeInteger(n) && n > 0;
const text = value => typeof value === 'string' && value.trim() && value.length <= 400;
const calendarDay = instant => new Date(instant + ist).toISOString().slice(0, 10);

class InvalidSearch extends Error {}

function validate(input) {
  const allowed = ['category', 'area', 'radiusKm', 'budgetPaise', 'date', 'style', 'after','period','language','experience','rating','portfolio'];
  if (!input || typeof input !== 'object' ||
      Object.keys(input).some(key => !allowed.includes(key)) ||
      !slug(input.category) || !slug(input.area) ||
      !positive(input.radiusKm) || input.radiusKm > maxRadiusKm ||
      ('budgetPaise' in input && !positive(input.budgetPaise)) ||
      ('period' in input && !['Morning','Afternoon'].includes(input.period)) ||
      ('language' in input && (!text(input.language) || input.language.length>40)) ||
      ('experience' in input && (!positive(input.experience) || input.experience>60)) ||
      ('rating' in input && (!positive(input.rating) || input.rating>5)) ||
      ('portfolio' in input && input.portfolio!==true) ||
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

// Upcoming starts with at least 24 hours' notice, earliest first.
function openings(offer, now, date) {
  const starts = offer.starts.filter(start => Number.isSafeInteger(start) &&
    start >= now + day && start < 8640000000000000 - ist &&
    (!date || calendarDay(start) === date));
  return [...new Set(starts)].sort((a, b) => a - b);
}

function approvedFor(profile, category) {
  return profile?.active === true && profile.identityChecked === true &&
    profile.emailVerified === true && Array.isArray(profile.approvedCategories) &&
    profile.approvedCategories.includes(category) && Boolean(text(profile.displayName));
}

function supports(config, area) {
  return config?.active === true && config.model === 'scheduled' &&
    Array.isArray(config.areas) && config.areas.includes(area) && Array.isArray(config.styles);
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
  const [next] = openings(offer, now, input.date);
  if (next === undefined) return null;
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
  if (!supports(config, input.area) || (input.style && !config.styles.includes(input.style))) {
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
    matches.push({ id: doc.id, providerId: offer.providerId, terms, offer });
  }
  const profiles = refs.size ? await db.getAll(...refs.values()) : [];
  const approved = new Map();
  for (const profile of profiles) {
    const p = profile.data();
    if (approvedFor(p, input.category)) approved.set(profile.id, p);
  }
  const items = matches.filter(m => approved.has(m.providerId))
    .flatMap(m => {
      const p = approved.get(m.providerId);
      if (input.language && !p.languages?.some(l=>l.toLowerCase()===input.language.toLowerCase())) return [];
      if ((p.experienceYears??0)<(input.experience??0) || (input.portfolio && !p.portfolio?.length)) return [];
      if (input.rating && (!p.count || p.stars/p.count<input.rating)) return [];
      const nextStart = openings(m.offer, now, input.date).find(t => available(p, m.offer, t, null, now) &&
        (!input.period || ((t+ist)%day<day/2?'Morning':'Afternoon')===input.period));
      return nextStart ? [{ ...m.terms, nextStart, id: m.id, name: p.displayName }] : [];
    });
  const last = docs[pageSize - 1];
  const after = docs.length > pageSize ? { id: last.id, distanceM: last.get('distanceM') } : null;
  return { items, after };
}

// Reads one package again so a result opened later never shows withdrawn terms.
// Returns null for anything a guest may not see, without saying why.
async function details(db, input, now = Date.now()) {
  if (!input || typeof input !== 'object' ||
      Object.keys(input).some(key => !['category', 'area', 'id'].includes(key)) ||
      !slug(input.category) || !slug(input.area) || !identifier(input.id)) {
    throw new InvalidSearch();
  }
  const category = db.collection('categories').doc(input.category);
  const [config, listing] = await db.getAll(category,
    category.collection('areas').doc(input.area).collection('offers').doc(input.id));
  if (!supports(config.data(), input.area) || !listing.exists) return null;
  const offer = listing.data();
  const terms = candidate(offer, { radiusKm: maxRadiusKm }, now, config.data().styles);
  if (!terms) return null;
  const profile = (await db.collection('providers').doc(offer.providerId).get()).data();
  if (!approvedFor(profile, input.category)) return null;
  const free = openings(offer, now).filter(t => available(profile, offer, t, null, now));
  if (!free.length) return null;
  const reviews = profile.count ? (await db.collection('reviews').where('provider','==',offer.providerId).get())
    .docs.filter(d=>d.get('visible')===true).sort((a,b)=>b.get('at')-a.get('at'))
    .slice(0,10).map(d=>({rating:d.get('rating'),body:d.get('body')})) : [];
  return {
    ...terms, nextStart: free[0],
    ...(profile.portfolio?.length?{portfolio:profile.portfolio}:{}),
    ...(reviews.length ? {reviews,rating:profile.stars/profile.count,count:profile.count}:{}),
    id: input.id,
    name: profile.displayName,
    about: text(profile.about) ? profile.about : null,
    languages: Array.isArray(profile.languages)
      ? profile.languages.filter(text).slice(0, 10) : [],
    experienceYears: positive(profile.experienceYears) ? profile.experienceYears : null,
    openings: free.slice(0, maxOpenings),
  };
}

module.exports = { approvedFor, candidate, search, details, supports, InvalidSearch };
