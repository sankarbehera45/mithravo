'use strict';

const { initializeApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { onRequest } = require('firebase-functions/v2/https');
const { search, InvalidSearch } = require('./search');

initializeApp();
exports.searchOffers = onRequest({
  region: 'asia-south1', maxInstances: 2, timeoutSeconds: 10,
}, async (req, res) => {
  res.set('Cache-Control', 'no-store');
  if (req.method !== 'POST') return res.status(405).end();
  if (!req.is('application/json') || req.rawBody.length > 2048) return res.status(400).end();
  try {
    res.json(await search(getFirestore(), req.body));
  } catch (error) {
    if (error instanceof InvalidSearch) return res.status(400).end();
    console.error('Discovery failed', error.code ?? 'unknown');
    res.status(503).end();
  }
});
