'use strict';

const { getStorage } = require('firebase-admin/storage');
const { check, status, offerRef } = require('./bookings');

const open = ['pending', 'accepted', 'confirmed', 'attended', 'delivered'];

/// Removes a person and everything only they need. Finished bookings stay for
/// the other participant, without the words this person wrote.
/// Every step can be repeated, so a failed attempt can simply be tried again.
async function erase(db, auth, who, now = Date.now()) {
  const { uid } = who;
  const account = db.doc('accounts/' + uid);
  const theirs = ['customer', 'provider'].map(role =>
    db.collection('bookings').where(role, '==', uid));

  const { photos, bookings } = await db.runTransaction(async tx => {
    const [role, profile, album] = await tx.getAll(db.doc('operators/' + uid),
      db.doc('providers/' + uid), db.doc('portfolios/' + uid));
    const found = (await Promise.all(theirs.map(query => tx.get(query)))).flatMap(s => s.docs);
    // Staff access is removed by another person first, so it is never lost silently.
    check(role.get('active') !== true, 'denied');
    check(!found.some(doc => open.includes(status(doc.data(), now))), 'activeBookings');
    const listing = profile.get('listing');
    const offer = listing ? await tx.get(offerRef(db, listing)) : null;
    // Closing first stops new requests while the rest is removed.
    tx.set(account, { suspended: true, closedAt: now }, { merge: true });
    if (offer?.exists) tx.delete(offer.ref);
    if (profile.exists) tx.delete(profile.ref);
    tx.delete(db.doc('applications/' + uid));
    return { photos: album.get('photos') ?? [], bookings: found };
  });

  const local = process.env.STORAGE_EMULATOR_HOST || process.env.FIREBASE_STORAGE_EMULATOR_HOST;
  const bucket = getStorage().bucket(local ? 'demo-mithravo.appspot.com' : undefined);
  await Promise.all(photos.map(item =>
    bucket.file('portfolio/' + item.photo + '.jpg').delete({ ignoreNotFound: true })));
  await db.doc('portfolios/' + uid).delete();
  await db.recursiveDelete(account.collection('saved'));

  const writer = db.bulkWriter();
  for (const booking of bookings) {
    const author = booking.get('customer') === uid ? 'customer' : 'provider';
    const messages = await booking.ref.collection('messages').where('author', '==', author).get();
    messages.docs.forEach(doc => writer.update(doc.ref, { body: 'Removed with this person’s account.' }));
  }
  const reviews = await db.collection('reviews').where('provider', '==', uid).get();
  reviews.docs.forEach(doc => writer.update(doc.ref, { visible: false }));
  await writer.close();

  await auth.deleteUser(uid).catch(error => {
    if (error.code !== 'auth/user-not-found') throw error;
  });
  return { ok: true };
}

module.exports = { erase };
