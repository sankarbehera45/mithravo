'use strict';

// Fictional emulator-only inventory. No claims of real-world verification.
const area = 'gachibowli';
const category = 'photography';
const path = 'categories/' + category;
const offerPath = path + '/areas/' + area + '/offers/';

function populate(db, now = Date.now()) {
  const batch = db.batch();
  const date = new Date(now + 2 * 86400000);
  date.setUTCHours(10, 30, 0, 0);
  batch.set(db.doc(path), {
    active: true, areas: [area, 'madhapur'], model: 'scheduled', styles: ['solo', 'couple'],
  });
  for (const [name, distanceM, travelLimitM, rupees, style, profile] of [
    ['Anu', 1200, 3000, 1800, 'solo', {
      about: 'Unhurried portraits in natural light, with simple direction if you feel camera-shy.',
      languages: ['Telugu', 'English'], experienceYears: 4,
    }],
    ['Kiran', 5000, 5000, 2000, 'couple', {
      about: 'Relaxed couple sessions around walks and conversation.',
      languages: ['Hindi', 'English'], experienceYears: 6,
    }],
    ['Ravi', 3000, 2000, 1500, 'solo'],
    ['Maya', 2000, 4000, 2001, 'solo'],
  ]) {
    const id = name.toLowerCase();
    batch.set(db.doc('providers/' + id), {
      displayName: name, active: true, emailVerified: true,
      identityChecked: true, approvedCategories: [category], privateNote: 'restricted', ...profile,
    });
    batch.set(db.doc(offerPath + id), {
      providerId: id, active: true, style, distanceM, travelLimitM,
      totalPaise: rupees * 100, durationMinutes: 45, deliveryDays: 3,
      inclusions: '12 edited portraits in a private digital gallery',
      exclusions: 'Prints and venue entry fees', starts: [date.getTime(), date.getTime() + 86400000],
    });
  }
  return batch.commit();
}

module.exports = { area, category, path, offerPath, populate };
