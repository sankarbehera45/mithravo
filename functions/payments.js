'use strict';

const { Refused } = require('./applications');

// 5%. Each booking keeps the rate it was made with, so a later change
// never alters an agreed booking.
const commissionBps = 500;

function quote(total, bps = commissionBps) {
  const fee = Math.round(total * bps / 10000);
  return { fee, payout: total - fee };
}

/// Only the local emulator may pretend that money moved. A connected project
/// refuses until a licensed payment partner confirms real payments here.
function testMode() {
  if (!process.env.FIRESTORE_EMULATOR_HOST) throw new Refused(409, 'paymentsClosed');
  return 'test';
}

// The entry's name makes each movement possible only once per booking.
function record(db, tx, booking, kind, entry) {
  tx.create(db.doc('ledger/' + booking + '-' + kind), { booking, kind, ...entry });
}

/// The customer's full payment, held until the photos are received.
function hold(db, tx, id, b, now, movedFrom = null) {
  const total = b.terms.totalPaise;
  const method = testMode();
  record(db, tx, id, 'hold', { amount: total, movedFrom, method, at: now });
  return { state: 'held', amount: total, ...quote(total, b.commissionBps), method, paidAt: now };
}

/// Ends a held payment: 'released' to the photographer, 'refunded' in full to
/// the customer, or 'moved' to a new time. Anything not held is left alone.
function settle(db, tx, id, b, state, now) {
  const paid = b.payment;
  if (paid?.state !== 'held') return {};
  testMode();
  const split = state === 'released' ? { fee: paid.fee, payout: paid.payout } : { fee: 0, payout: 0 };
  record(db, tx, id, state, { amount: paid.amount, ...split, method: paid.method, at: now });
  return { payment: { ...paid, ...split, state, closedAt: now } };
}

/// What each side may see. The fee is part of the photographer's agreement.
function shown(b, provider) {
  const bps = b.commissionBps ?? commissionBps;
  const paid = b.payment;
  return {
    payment: paid ? { state: paid.state, amount: paid.amount, at: paid.closedAt ?? paid.paidAt } : null,
    ...(provider ? { earning: { ...quote(b.terms.totalPaise, bps), percent: bps / 100 } } : {}),
  };
}

module.exports = { commissionBps, quote, hold, settle, shown };
