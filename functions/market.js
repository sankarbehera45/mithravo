'use strict';
const { request, change, check, key, summary, text, id, offerRef, blockRef } = require('./bookings');
const { day, daylight } = require('./schedule');
const { approvedFor } = require('./search');

async function dashboard(db, who, now) {
  const uid = who.uid;
  const [customer, provider, saved, profile, grant, cases, account] = await Promise.all([
    db.collection('bookings').where('customer','==',uid).get(),
    db.collection('bookings').where('provider','==',uid).get(),
    db.collection('accounts/'+uid+'/saved').get(),
    db.doc('providers/'+uid).get(), db.doc('operators/'+uid).get(),
    db.collection('cases').where('actor','==',uid).get(),db.doc('accounts/'+uid).get(),
  ]);
  const p = profile.data();
  let listing;
  if (p?.listing) {
    const offer = (await offerRef(db,p.listing).get()).data();
    listing = { ...p.listing, active: p.active && offer.active, buffer: p.bufferMinutes ?? 30,
      duration: offer.durationMinutes, starts: offer.starts.filter(t => t > now).sort((a,b)=>a-b) };
  }
  return {
    operator: grant.get('active') === true && !account.get('suspended'), listing,
    suspended: !!account.get('suspended'),
    bookings: [...customer.docs,...provider.docs].map(d => summary(d,uid,now)).sort((a,b)=>b.updated-a.updated),
    saved: saved.docs.map(d => d.data()),
    cases: cases.docs.map(d => ({id:d.id, reason:d.get('reason'),state:d.get('state'),decision:d.get('decision')})),
  };
}

async function market(db, who, input, now = Date.now()) {
  check(input && typeof input.action === 'string','input');
  const { uid } = who;
  const { action } = input;
  if(action==='upload')return require('./portfolio').upload(db,who,input);
  if(action==='removePhoto')return require('./portfolio').moderate(db,who,input);
  if(action==='preview')return require('./portfolio').image(db,who,input);
  if(action==='album'){
    const [album,app]=await db.getAll(db.doc('portfolios/'+uid),db.doc('applications/'+uid));
    return {owner:uid,photos:album.get('photos')??[],canUpload:['approved','submitted'].includes(app.get('state'))};
  }
  if (action === 'dashboard') return dashboard(db,who,now);
  if (action === 'thread') {
    const doc = await db.doc('bookings/'+id(input.booking)).get();
    check(doc.exists && [doc.get('customer'),doc.get('provider')].includes(uid),'denied');
    const messages = await doc.ref.collection('messages').orderBy('at').get();
    const blocked = await blockRef(db,doc.get('customer'),doc.get('provider')).get();
    return { ...summary(doc,uid,now), blocked: blocked.exists, messages: messages.docs.map(d => d.data()) };
  }
  if (action === 'support' || action === 'appeal') {
    const record = { actor:uid, action, at:now, reason:text(input.reason), state:'open' };
    if (action === 'appeal') {
      const prior = await db.doc('cases/'+id(input.caseId)).get();
      check(prior.get('actor') === uid && prior.get('state') === 'closed','denied');
      record.prior = prior.id;
    }
    const ref = await db.collection('cases').add(record);
    return { id:ref.id };
  }
  return db.runTransaction(async tx => {
    if (action === 'request') return request(db,tx,who,input,now);
    if (action === 'save' || action === 'unsave') {
      const { category,area,offerId } = input;
      const listing = offerRef(db,input);
      const ref = db.doc('accounts/'+uid+'/saved/'+key(category,area,offerId));
      if (action === 'unsave') tx.delete(ref);
      else {
        const offer = (await tx.get(listing)).data();
        check(offer?.active && offer.providerId !== uid);
        const p = (await tx.get(db.doc('providers/'+offer.providerId))).data();
        check(approvedFor(p,category));
        tx.set(ref,{category,area,offerId,name:p.displayName});
      }
      return { saved:action === 'save' };
    }
    if (action === 'schedule') {
      const profile = await tx.get(db.doc('providers/'+uid));
      const p = profile.data();
      check(who.phone && who.email && p?.listing && approvedFor(p,p.listing.category),'denied');
      const listing = await tx.get(offerRef(db,p.listing));
      const offer = listing.data();
      check(offer.providerId === uid && offer.active,'denied');
      const {start,remove} = input;
      const starts = new Set(offer.starts.filter(t => t > now));
      if (remove === true) starts.delete(start);
      else {
        check(Number.isSafeInteger(start) && start >= now + day && start <= now + 366*day &&
          daylight(start,offer.durationMinutes) && starts.size < 30,'input');
        starts.add(start);
      }
      tx.update(listing.ref, { starts:[...starts] });
      return { ok:true };
    }
    return change(db,tx,who,input,now);
  });
}
module.exports = { market };
