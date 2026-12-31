'use strict';

const assert = require('node:assert/strict');
const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');
const { area, category, offerPath, populate } = require('./inventory');

// Fixed to this computer, so it can never reach a real project.
process.env.FIRESTORE_EMULATOR_HOST ??= '127.0.0.1:8080';
process.env.FIREBASE_AUTH_EMULATOR_HOST ??= '127.0.0.1:9099';
assert.match(process.env.FIRESTORE_EMULATOR_HOST, /^127\.0\.0\.1:/);
assert.match(process.env.FIREBASE_AUTH_EMULATOR_HOST, /^127\.0\.0\.1:/);
const app = initializeApp({ projectId: 'demo-mithravo' });
const db = getFirestore(app);

// Fictional people who can sign in locally, to try the other side of a booking.
const people = [
  { uid: 'anu', displayName: 'Anu', phoneNumber: '+919000000001' },
  { uid: 'staff', displayName: 'Local Staff', phoneNumber: '+919000000009' },
];

async function seed() {
  // Seeding again must not erase bookings made since the services started.
  const starts = (await db.doc(offerPath + 'anu').get()).get('starts') ?? [];
  if (!starts.some(start => start > Date.now() + 86400000)) await populate(db);
  await db.doc('providers/anu').set({ listing: { category, area, offerId: 'anu' } }, { merge: true });
  await db.doc('operators/staff').set({ active: true });
  const auth = getAuth(app);
  for (const { uid, ...person } of people) {
    const user = { ...person, email: uid + '@example.test', emailVerified: true };
    await auth.updateUser(uid, user).catch(error => {
      if (error.code !== 'auth/user-not-found') throw error;
      return auth.createUser({ uid, ...user });
    });
  }
  console.log('Seeded local test inventory only.');
  console.log('Photographer: +91 90000 00001 · Staff: +91 90000 00009');
}

seed().finally(() => deleteApp(app));
