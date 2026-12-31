'use strict';

const { beforeEach, after, test } = require('node:test');
const assert = require('node:assert/strict');
const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');
const { application, identify, Refused } = require('../applications');

assert.match(process.env.FIRESTORE_EMULATOR_HOST, /^127\.0\.0\.1:/);
assert.match(process.env.FIREBASE_AUTH_EMULATOR_HOST, /^127\.0\.0\.1:/);
// Test files run at the same time, so this one uses its own project data.
const app = initializeApp({ projectId: 'demo-mithravo-applications' });
const db = getFirestore(app);
// The Auth emulator signs tokens for the project it was started with.
const authApp = initializeApp({ projectId: 'demo-mithravo' }, 'auth');
const auth = getAuth(authApp);
const person = { uid: 'meera', phone: true, email: true };
const agreed = ['adult', 'checks', 'rights'];
const draft = {
  kind: 'individual', performerName: 'Meera', about: 'Quiet outdoor portraits.',
  languages: ['Telugu'], experienceYears: 0, area: 'gachibowli', travelLimitKm: 5,
  style: 'solo', totalPaise: 180000, durationMinutes: 45, deliveryDays: 3,
  inclusions: '12 edited portraits', exclusions: 'Prints',
};
const run = (input, who = person) => application(db, who, input);
const refused = (code, fields) => error => error instanceof Refused && error.code === code &&
  (!fields || assert.deepEqual(error.fields, fields) === undefined);

beforeEach(async () => {
  await db.recursiveDelete(db.collection('applications'));
  await db.doc('categories/photography').set({
    active: true, model: 'scheduled', areas: ['gachibowli'], styles: ['solo', 'couple'],
  });
});
after(() => Promise.all([deleteApp(app), deleteApp(authApp)]));

test('a draft is private to its owner, trimmed and may be incomplete', async () => {
  assert.equal((await run({ action: 'get' })).state, 'none');
  const saved = await run({ action: 'save', draft: {
    kind: 'individual', businessName: 'Old studio', performerName: '  Meera ', about: ' ',
  } });
  assert.deepEqual(saved, {
    state: 'draft', draft: { kind: 'individual', performerName: 'Meera' },
    phoneVerified: true, emailVerified: true,
  });
  assert.deepEqual((await run({ action: 'get' })).draft, saved.draft);
  assert.equal((await run({ action: 'get' }, { ...person, uid: 'other' })).state, 'none');
});

test('bad values, unknown fields and attempts to self-approve are refused', async () => {
  for (const [key, value] of [['totalPaise', -1], ['totalPaise', 1.5], ['travelLimitKm', 51],
    ['languages', ['A', 'A']], ['about', 'x'.repeat(401)], ['area', '../x'], ['state', 'approved'],
    ['identityChecked', true], ['constructor', 'x']]) {
    await assert.rejects(run({ action: 'save', draft: { [key]: value } }), refused('input', [key]));
  }
  for (const input of [{}, { action: 'approve' }, { action: 'toString' },
    { action: 'get', uid: 'other' }, { action: 'save' }]) {
    await assert.rejects(run(input), refused('input'));
  }
  assert.equal((await db.collection('applications').get()).size, 0);
});

test('sending needs verified contacts, every answer and all consents', async () => {
  const send = (change = {}, who) => run({ action: 'submit', draft, agreed, ...change }, who);
  await assert.rejects(send({}, { ...person, phone: false }), refused('requirements'));
  await assert.rejects(send({}, { ...person, email: false }), refused('requirements'));
  const { about, ...rest } = draft;
  await assert.rejects(send({ draft: { ...rest, languages: [] } }),
    refused('input', ['about', 'languages']));
  await assert.rejects(send({ draft: { ...draft, kind: 'business' } }),
    refused('input', ['businessName']));
  await assert.rejects(send({ agreed: ['adult', 'checks'] }), refused('input', ['agreed']));
  await assert.rejects(send({ agreed: ['adult', 'adult', 'adult'] }), refused('input', ['agreed']));
  await assert.rejects(send({ draft: { ...draft, area: 'madhapur' } }), refused('input', ['area']));
  await assert.rejects(send({ draft: { ...draft, style: 'wedding' } }), refused('input', ['style']));
  assert.equal((await run({ action: 'get' })).state, 'none');
});

test('a sent application is locked, unpublished and can be taken back', async () => {
  assert.equal((await run({ action: 'submit', draft, agreed })).state, 'submitted');
  const record = (await db.doc('applications/meera').get()).data();
  assert.equal(record.consent.version, 'pilot-draft-1');
  assert.ok(record.submittedAt && record.consent.at);
  assert.equal((await db.doc('providers/meera').get()).exists, false);
  await assert.rejects(run({ action: 'save', draft }), refused('conflict'));
  await assert.rejects(run({ action: 'submit', draft, agreed }), refused('conflict'));
  assert.deepEqual((await run({ action: 'withdraw' })).draft, draft);
  const reopened = (await db.doc('applications/meera').get()).data();
  assert.equal(reopened.consent, undefined);
  assert.equal(reopened.submittedAt, undefined);
  assert.equal((await run({ action: 'save', draft })).state, 'draft');
  await db.doc('applications/meera').update({ state: 'approved' });
  await assert.rejects(run({ action: 'withdraw' }), refused('conflict'));
  await assert.rejects(run({ action: 'save', draft }), refused('conflict'));
});

test('identity comes from a valid token and the current user record', async () => {
  const uid = 'token-owner';
  await auth.deleteUser(uid).catch(() => {});
  await auth.createUser({ uid, phoneNumber: '+919800000001' });
  const reply = await fetch('http://' + process.env.FIREBASE_AUTH_EMULATOR_HOST +
    '/identitytoolkit.googleapis.com/v1/accounts:signInWithCustomToken?key=local', {
    method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ token: await auth.createCustomToken(uid), returnSecureToken: true }),
  });
  const header = 'Bearer ' + (await reply.json()).idToken;
  assert.deepEqual(await identify(auth, header), { uid, phone: true, email: false });
  await auth.updateUser(uid, { email: 'meera@example.com' });
  assert.equal((await identify(auth, header)).email, false);
  await auth.updateUser(uid, { emailVerified: true });
  assert.equal((await identify(auth, header)).email, true);
  await auth.updateUser(uid, { disabled: true });
  await assert.rejects(identify(auth, header), refused('signedOut'));
  for (const bad of [undefined, '', 'Bearer', 'Bearer nonsense', 'Basic abc']) {
    await assert.rejects(identify(auth, bad), refused('signedOut'));
  }
});
