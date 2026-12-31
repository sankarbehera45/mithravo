'use strict';

const { FieldValue } = require('firebase-admin/firestore');
const { supports } = require('./search');

// Change this whenever the wording people agree to in the app changes.
const consentVersion = 'pilot-draft-1';
const category = 'photography';
const consents = ['adult', 'checks', 'rights'];

class Refused extends Error {
  constructor(status, code, fields = []) {
    super(code);
    this.status = status;
    this.code = code;
    this.fields = fields;
  }
}

const words = max => value => typeof value === 'string' && value.length <= max;
const whole = (min, max) => value => Number.isSafeInteger(value) && value >= min && value <= max;
const slug = value => typeof value === 'string' && /^[a-z][a-z0-9-]{0,39}$/.test(value);

// Each check accepts one saved value. Limits match what search will publish.
const fields = {
  kind: value => ['individual', 'business'].includes(value),
  businessName: words(80),
  performerName: words(80),
  about: words(400),
  languages: value => Array.isArray(value) && value.length <= 10 &&
    new Set(value).size === value.length && value.every(v => words(40)(v) && v.trim()),
  experienceYears: whole(0, 60),
  area: slug,
  travelLimitKm: whole(1, 50),
  style: slug,
  totalPaise: whole(100, 100000000),
  durationMinutes: whole(15, 480),
  deliveryDays: whole(1, 60),
  inclusions: words(400),
  exclusions: words(400),
};

/// Keeps only known, valid values. Blank text is the same as not answered.
function clean(input) {
  if (!input || typeof input !== 'object' || Array.isArray(input)) {
    throw new Refused(400, 'input');
  }
  const draft = {};
  const bad = [];
  for (const [key, raw] of Object.entries(input)) {
    const value = typeof raw === 'string' ? raw.trim() : raw;
    if (!Object.hasOwn(fields, key) || !fields[key](value)) bad.push(key);
    else if (value !== '') draft[key] = value;
  }
  if (bad.length) throw new Refused(400, 'input', bad);
  if (draft.kind !== 'business') delete draft.businessName;
  return draft;
}

function missing(draft) {
  return Object.keys(fields).filter(key => {
    if (key === 'businessName') return draft.kind === 'business' && !draft[key];
    return draft[key] === undefined || (key === 'languages' && !draft[key].length);
  });
}

// The user record is read again because a token can be an hour out of date.
async function identify(auth, header) {
  const token = /^Bearer (\S+)$/.exec(header ?? '')?.[1];
  if (!token) throw new Refused(401, 'signedOut');
  let uid;
  try {
    ({ uid } = await auth.verifyIdToken(token, true));
  } catch (error) {
    if (error.code?.startsWith('auth/') && error.code !== 'auth/internal-error') {
      throw new Refused(401, 'signedOut');
    }
    throw error;
  }
  const user = await auth.getUser(uid);
  return {
    uid,
    phone: Boolean(user.phoneNumber),
    email: Boolean(user.email && user.emailVerified) ||
      user.providerData.some(p => p.providerId === 'google.com' && p.email),
  };
}

const view = (person, record) => ({
  state: record?.state ?? 'none',
  draft: record?.draft ?? {},
  phoneVerified: person.phone,
  emailVerified: person.email,
  ...(record?.feedback ? { feedback: record.feedback } : {}),
});

/// Runs one command for the signed-in person. Nobody can name another account,
/// and nothing here can approve or publish a photographer.
async function application(db, person, input) {
  const { action, draft, agreed } = input ?? {};
  const allowed = { get: [], save: ['draft'], submit: ['draft', 'agreed'], withdraw: [], revise: [] };
  if (!Object.hasOwn(allowed, action ?? '') ||
      Object.keys(input).some(key => key !== 'action' && !allowed[action].includes(key))) {
    throw new Refused(400, 'input');
  }
  const ref = db.collection('applications').doc(person.uid);
  if (action === 'get') return view(person, (await ref.get()).data());

  const next = ['withdraw', 'revise'].includes(action) ? null : clean(draft);
  if (action === 'submit') {
    if (!person.phone || !person.email) throw new Refused(403, 'requirements');
    const gaps = missing(next);
    if (gaps.length) throw new Refused(400, 'input', gaps);
    if (!Array.isArray(agreed) || agreed.length !== consents.length ||
        !consents.every(name => agreed.includes(name))) {
      throw new Refused(400, 'input', ['agreed']);
    }
  }
  return db.runTransaction(async transaction => {
    const [current, config] = await transaction.getAll(
      ref, db.collection('categories').doc(category));
    const state = current.data()?.state ?? 'none';
    const editable = state === 'none' || state === 'draft';
    if (action === 'withdraw') {
      if (state === 'draft') return view(person, current.data());
      if (state !== 'submitted') throw new Refused(409, 'conflict');
      transaction.update(ref, {
        state: 'draft', submittedAt: FieldValue.delete(), consent: FieldValue.delete(),
        updatedAt: FieldValue.serverTimestamp(),
      });
      return view(person, { state: 'draft', draft: current.data().draft });
    }
    if (action === 'revise') {
      if (state === 'draft') return view(person, current.data());
      if (state !== 'approved') throw new Refused(409, 'conflict');
      // The live listing keeps its approved terms until staff approve new ones.
      transaction.update(ref, { state: 'draft', updatedAt: FieldValue.serverTimestamp() });
      return view(person, { state: 'draft', draft: current.data().draft });
    }
    if (!editable) throw new Refused(409, 'conflict');
    const record = {
      category, state: 'draft', draft: next, updatedAt: FieldValue.serverTimestamp(),
    };
    // Keep the reviewer's note in view until the person sends again.
    const feedback = current.data()?.feedback;
    if (feedback && action === 'save') record.feedback = feedback;
    if (action === 'submit') {
      const open = config.data();
      if (!supports(open, next.area)) throw new Refused(400, 'input', ['area']);
      if (!open.styles.includes(next.style)) throw new Refused(400, 'input', ['style']);
      record.state = 'submitted';
      record.submittedAt = FieldValue.serverTimestamp();
      record.consent = {
        version: consentVersion, agreed: consents, at: FieldValue.serverTimestamp(),
      };
    }
    transaction.set(ref, record);
    return view(person, record);
  });
}

module.exports = { application, identify, Refused };
