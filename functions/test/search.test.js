'use strict';

const { beforeEach, after, test } = require('node:test');
const assert = require('node:assert/strict');
const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { search, details, InvalidSearch } = require('../search');
const { area, category, path, offerPath, populate } = require('./inventory');

assert.match(process.env.FIRESTORE_EMULATOR_HOST, /^127\.0\.0\.1:/);
const app = initializeApp({ projectId: 'demo-mithravo' });
const db = getFirestore(app);
const input = { category, area, radiusKm: 5, budgetPaise: 200000 };
const now = Date.parse('2027-01-01T10:30:00Z');
const find = async (overrides = {}) => (await search(db, { ...input, ...overrides }, now)).items;
beforeEach(async () => {
  await db.recursiveDelete(db.collection(offerPath.slice(0,-1)));
  await populate(db, now);
});
after(() => deleteApp(app));

test('R03 includes both boundaries and excludes over-budget and travel failures', async () => {
  const items = await find();
  assert.deepEqual(items.map(i => i.name), ['Anu', 'Kiran']);
  assert.deepEqual(Object.keys(items[0]).sort(), ['deliveryDays', 'distanceM', 'durationMinutes',
    'exclusions', 'id', 'inclusions', 'name', 'nextStart', 'style', 'totalPaise']);
  assert.deepEqual(await find({ radiusKm: 1 }), []);
  assert.equal((await find({ radiusKm: 50, budgetPaise: 200100 })).length, 3);
  assert.deepEqual((await find({ style: 'couple', date: '2027-01-03' })).map(i => i.name), ['Kiran']);
  assert.deepEqual(await find({ date: '2027-01-02' }), []);
});

test('disabled and unsupported inventory fails closed', async () => {
  assert.deepEqual(await find({ area: 'madhapur' }), []);
  await db.doc('providers/anu').update({ identityChecked: false });
  await db.doc('providers/kiran').update({ approvedCategories: [] });
  assert.deepEqual(await find(), []);
  await populate(db, now);
  await db.doc('providers/anu').update({ active: false });
  await db.doc('providers/kiran').update({ emailVerified: false });
  assert.deepEqual(await find(), []);
  await populate(db, now);
  await db.doc(path).update({ active: false });
  assert.deepEqual(await find(), []);
});

test('unavailable and stale inventory excluded, 24 hours is inclusive', async () => {
  await db.doc(offerPath + 'anu').update({ starts: [] });
  await db.doc(offerPath + 'kiran').update({ starts: [now + 86400000 - 1] });
  assert.deepEqual(await find(), []);
  await db.doc(offerPath + 'kiran').update({ starts: [now + 86400000] });
  assert.equal((await find()).length, 1);
});

test('reject invalid input before querying', async () => {
  for (const bad of [{ radiusKm: 0 }, { radiusKm: 51 }, { radiusKm: 1.5 }, { date: '2027-02-30' },
    { budgetPaise: -1 }, { area: '../secret' }, { after: {} }, { latitude: 17 }]) {
    await assert.rejects(find(bad), InvalidSearch);
  }
});

test('equal-distance pagination skips filtered documents without losing the next match', async () => {
  const offer = (await db.doc(offerPath + 'anu').get()).data();
  const batch = db.batch();
  for (let i = 0; i < 20; i++) {
    batch.set(db.doc(offerPath + 'a' + i), { ...offer, starts: [] });
  }
  await batch.commit();
  const page = await search(db, input, now);
  assert.deepEqual(page.items, []);
  assert.ok(page.after);
  assert.deepEqual((await find({ after: page.after })).map(i => i.name), ['Anu', 'Kiran']);
});

test('details return every upcoming opening and only public profile fields', async () => {
  const id = 'anu';
  const start = Date.parse('2027-01-03T10:30:00Z');
  await db.doc(offerPath + id).update({
    starts: [start + 86400000, now, start, start, now + 86400000 - 1],
  });
  const offer = await details(db, { category, area, id }, now);
  assert.deepEqual(Object.keys(offer).sort(), ['about', 'deliveryDays', 'distanceM',
    'durationMinutes', 'exclusions', 'experienceYears', 'id', 'inclusions', 'languages', 'name',
    'nextStart', 'openings', 'style', 'totalPaise']);
  assert.deepEqual(offer.openings, [start, start + 86400000]);
  assert.equal(offer.nextStart, start);
  assert.deepEqual(offer.languages, ['Telugu', 'English']);
  const sparse = await details(db, { category, area, id: 'maya' }, now);
  assert.deepEqual([sparse.about, sparse.languages, sparse.experienceYears], [null, [], null]);
});

test('details fail closed for withdrawn, unapproved and unreachable packages', async () => {
  const open = (overrides = {}) => details(db, { category, area, id: 'anu', ...overrides }, now);
  assert.ok(await open());
  assert.equal(await open({ id: 'missing' }), null);
  assert.equal(await open({ id: 'ravi' }), null);
  assert.equal(await open({ area: 'madhapur' }), null);
  for (const [target, change] of [
    [offerPath + 'anu', { active: false }], [offerPath + 'anu', { starts: [] }],
    ['providers/anu', { active: false }], ['providers/anu', { identityChecked: false }],
    ['providers/anu', { emailVerified: false }], ['providers/anu', { approvedCategories: [] }],
    [path, { active: false }], [path, { areas: [] }],
  ]) {
    await populate(db, now);
    await db.doc(target).update(change);
    assert.equal(await open(), null, target + ' ' + JSON.stringify(change));
  }
  for (const bad of [{ id: '../providers/anu' }, { id: '' }, { area: 'A' }, { radiusKm: 5 }]) {
    await assert.rejects(open(bad), InvalidSearch);
  }
});

test('advanced filters use checked data and distinguish unrated photographers',async()=>{
  assert.deepEqual((await find({language:'telugu',experience:3,period:'Afternoon'})).map(i=>i.name),['Anu']);
  assert.deepEqual(await find({period:'Morning'}),[]);
  assert.deepEqual(await find({rating:4}),[]);
  await db.doc('providers/anu').update({count:2,stars:9});
  assert.deepEqual((await find({rating:4})).map(i=>i.name),['Anu']);
  assert.deepEqual(await find({rating:5}),[]);
  await assert.rejects(find({rating:6}),InvalidSearch);
});
