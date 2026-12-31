'use strict';

const { initializeApp } = require('firebase-admin/app');
const { onRequest } = require('firebase-functions/v2/https');

initializeApp();

// Both guest endpoints share the same limits, validation and redacted errors.
const guestRead = (name, respond) => onRequest({
  region: 'asia-south1', maxInstances: 2, timeoutSeconds: 10,
}, async (req, res) => {
  res.set('Cache-Control', 'no-store');
  if (req.method !== 'POST') return res.status(405).end();
  if (!req.is('application/json') || req.rawBody.length > 2048) return res.status(400).end();
  // Defer Firestore initialization until data is actually requested.
  const { getFirestore } = require('firebase-admin/firestore');
  const catalogue = require('./search');
  try {
    const result = await respond(catalogue, getFirestore(), req.body);
    // 410 separates a withdrawn package from a missing endpoint, which is a 404.
    if (result === null) return res.status(410).end();
    res.json(result);
  } catch (error) {
    if (error instanceof require('./applications').Refused) return res.status(404).end();
    if (error instanceof catalogue.InvalidSearch) return res.status(400).end();
    console.error(name + ' failed', error.code ?? 'unknown');
    res.status(503).end();
  }
});

exports.searchOffers = guestRead('Discovery', ({ search }, db, body) => search(db, body));
exports.offerDetails = guestRead('Details', ({ details }, db, body) => details(db, body));

// Acts only for the person proven by the Firebase ID token.
const authenticated = (respond,limit=16384) => onRequest({
  region: 'asia-south1', maxInstances: 2, timeoutSeconds: 10,
}, async (req, res) => {
  res.set('Cache-Control', 'no-store');
  if (req.method !== 'POST') return res.status(405).end();
  if (!req.is('application/json') || req.rawBody.length > limit) return res.status(400).end();
  const { getAuth } = require('firebase-admin/auth');
  const { getFirestore } = require('firebase-admin/firestore');
  const { identify, Refused } = require('./applications');
  try {
    const person = await identify(getAuth(), req.get('authorization'));
    res.json(await respond(getFirestore(), person, req.body, getAuth()));
  } catch (error) {
    if (error instanceof Refused) {
      return res.status(error.status).json({ code: error.code, fields: error.fields });
    }
    console.error('Application failed', error.code ?? 'unknown');
    res.status(503).end();
  }
});

exports.providerApplication = authenticated((db, person, input) =>
  require('./applications').application(db, person, input));
// Large enough for one portfolio photo.
exports.marketplace = authenticated((db, person, input, auth) =>
  input?.action === 'deleteAccount'
    ? require('./privacy').erase(db, auth, person)
    : require('./market').market(db, person, input), 3100000);
exports.operations = authenticated((db, person, input, auth) =>
  require('./operations').operations(db, auth, person, input));

exports.portfolioPhoto = guestRead('Portfolio', (_, db, input) =>
  require('./portfolio').image(db, null, input));
