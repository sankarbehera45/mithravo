'use strict';

const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { populate } = require('./inventory');

process.env.FIRESTORE_EMULATOR_HOST = '127.0.0.1:8080';
const app = initializeApp({ projectId: 'demo-mithravo' });
populate(getFirestore(app)).then(() => console.log('Seeded local test inventory only.'))
  .finally(() => deleteApp(app));
