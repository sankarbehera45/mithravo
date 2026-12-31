'use strict';

const { after, test } = require('node:test');
const { initializeTestEnvironment, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc } = require('firebase/firestore');
const { ref, getMetadata, uploadBytes } = require('firebase/storage');

let env;
after(async () => env?.cleanup());

test('guest, user and claimed operator cannot read or change private records directly', async () => {
  env = await initializeTestEnvironment({ projectId: 'demo-mithravo' });
  for (const actor of [env.unauthenticatedContext(), env.authenticatedContext('anu'),
    env.authenticatedContext('other', { operator: true })]) {
    const db = actor.firestore();
    for (const path of ['providers/anu', 'bookings/job', 'categories/photography', 'applications/anu']) {
      await assertFails(getDoc(doc(db, path)));
      await assertFails(setDoc(doc(db, path), { active: true }));
    }
    const evidence = ref(actor.storage(), 'evidence/anu/identity');
    await assertFails(getMetadata(evidence));
    await assertFails(uploadBytes(evidence, new Uint8Array([1])));
  }
});
