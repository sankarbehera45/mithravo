'use strict';
const { test, beforeEach, after } = require('node:test');
const assert = require('node:assert/strict');
const { initializeApp, deleteApp } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { details, search } = require('../search');
const { populate, offerPath, category, area } = require('./inventory');
const { request, change } = require('../bookings');
const { deadline, hour, day } = require('../schedule');

assert.match(process.env.FIRESTORE_EMULATOR_HOST, /^127\.0\.0\.1:/);
const app = initializeApp({ projectId: 'demo-mithravo-bookings' });
const db = getFirestore(app);
const now = Date.parse('2027-01-01T12:00Z');
const person = uid => ({ uid, phone: true, email: true });
let args;
const ask = (uid = 'customer', overrides = {}) => db.runTransaction(tx =>
  request(db, tx, person(uid), { ...args, ...overrides }, now));
const run = (booking, action, uid = 'anu', extra = {}, at = now) => db.runTransaction(tx =>
  change(db, tx, person(uid), { booking, action, ...extra }, at));

const pay = (id, uid = 'customer', at = now) => run(id,'pay',uid,{amount:args.terms.totalPaise},at);

beforeEach(async () => {
  for (const name of ['requests','pending','blocks','bookings','reviews','accounts','ledger']) {
    await db.recursiveDelete(db.collection(name));
  }
  await populate(db, now);
  const terms = await details(db, { category, area, id: 'anu' }, now);
  args = { category, area, offerId: 'anu', terms, start: terms.nextStart, adult: true, retry: 'request1' };
});
after(() => deleteApp(app));

test('deadline spends only staffed time including overnight and weekends', () => {
  assert.equal(deadline(now), now + 17 * hour);
  assert.equal(deadline(now - 10 * hour), now - 6.5 * hour);
  assert.equal(deadline(now - 2 * hour), now);
});

test('pending requests are idempotent, concurrent conflicting accepts serialize', async () => {
  const [a,b,c] = await Promise.all([ask(),ask(),ask('other')]);
  assert.equal(a.id,b.id);
  assert.equal((await ask('customer', {retry:'other'})).id,a.id);
  const results = await Promise.allSettled([run(a.id,'accept'),run(c.id,'accept')]);
  assert.equal(results.filter(r => r.status === 'fulfilled').length,1);
  const found = await search(db,{category,area,radiusKm:5},now);
  assert.equal(found.items.find(i => i.id === 'anu').nextStart,args.start + day);
  const winner = results[0].status === 'fulfilled' ? a : c;
  await run(winner.id,'cancel','anu',{reason:'Change of plans'});
  await assert.rejects(run(winner.id,'review','customer',{rating:5,body:'No'}));
  assert.equal((await details(db,{category,area,id:'anu'},now)).nextStart,args.start);
});

test('self booking, price changes, stale starts, blocked and suspended accounts fail', async () => {
  await assert.rejects(ask('anu'));
  await assert.rejects(ask('customer',{ start: now }));
  const {id} = await ask();
  await assert.rejects(run(id,'accept','customer'));
  await assert.rejects(run(id,'accept','anu',{},deadline(now)));
  await db.doc(offerPath+'anu').update({totalPaise:120000});
  await assert.rejects(run(id,'accept'));
  await populate(db,now);
  await db.doc('accounts/anu').set({suspended:true});
  await assert.rejects(run(id,'accept'));
  await db.doc('accounts/anu').update({suspended:false});
  await run(id,'block','customer',{reason:'Report issue'});
  await assert.rejects(run(id,'accept'));
});

test('attendance and delivery alone cannot unlock a review, receipt permits one', async () => {
  const { id } = await ask();
  await run(id,'accept');
  await assert.rejects(run(id,'message','customer',{body:'Early',retry:'early'}));
  await pay(id);
  const msg = {body:'Meet near the public entrance',retry:'msg'};
  await assert.rejects(run(id,'message','stranger',msg));
  await run(id,'message','customer',msg);
  await run(id,'message','customer',msg);
  assert.equal((await db.collection('bookings/'+id+'/messages').get()).size,1);
  await assert.rejects(run(id,'attend'));
  await run(id,'attend','anu',{},args.start);
  const review = () => run(id,'review','customer',{rating:5,body:'Wonderful'},args.start + day);
  await assert.rejects(review());
  await run(id,'deliver','anu',{body:'Sent privately'},args.start + hour);
  await assert.rejects(review());
  await run(id,'receive','customer',{},args.start + day);
  await review();
  await assert.rejects(review());
  assert.equal((await db.doc('providers/anu').get()).get('count'),1);
});

test('rescheduling keeps original until both agree', async () => {
  const first = await ask();
  await run(first.id,'accept');
  await pay(first.id);
  const next = await ask('customer',{retry:'move',replaces:first.id,start:args.start+day});
  const original = db.doc('bookings/'+first.id);
  assert.equal((await original.get()).get('state'),'confirmed');
  await run(next.id,'accept');
  assert.equal((await original.get()).get('state'),'rescheduled');
  // The money follows the session, and is held once.
  assert.equal((await original.get()).get('payment.state'),'moved');
  const moved = (await db.doc('bookings/'+next.id).get()).data();
  assert.deepEqual([moved.state,moved.payment.state],['confirmed','held']);
});

const { operations } = require('../operations');
const { market } = require('../market');
const { application } = require('../applications');
const { getAuth } = require('firebase-admin/auth');
test('review is role restricted, creates a real listing and supports time off, cases and suspension', async () => {
  const auth = getAuth(app);
  const owner = person('owner'), reviewer = person('reviewer');
  const ops = input => operations(db,auth,reviewer,input,now);
  const call = input => market(db,owner,input,now);
  await assert.rejects(ops({action:'queue'}));
  await db.doc('operators/reviewer').set({active:true});
  await auth.createUser({uid:owner.uid,email:'owner@example.test',emailVerified:true,phoneNumber:'+919811112233'});
  const draft = {kind:'individual',performerName:'Lal',about:'Daytime portraiture',languages:['English'],
    experienceYears:1,area,travelLimitKm:5,style:'solo',totalPaise:100000,durationMinutes:30,
    deliveryDays:2,inclusions:'6 edits',exclusions:'Printing'};
  await application(db,owner,{action:'submit',draft,agreed:['adult','rights','checks']});
  const queue = await ops({action:'queue'});
  const approval = {action:'approve', target:owner.uid, version:queue.applications[0].version,
    reason:'Checked in person',distanceM:500,identity:true,skills:true};
  await assert.rejects(ops({...approval,identity:false}));
  await ops(approval);
  const {listing} = await call({action:'dashboard'});
  const profile = () => details(db,{category,area,id:listing.offerId},now);
  assert.equal(await profile(),null);
  await call({action:'schedule',start:args.start});
  assert.equal((await profile()).name,'Lal');
  await call({action:'schedule',start:args.start,remove:true});
  assert.equal(await profile(),null);
  const ticket = await call({action:'support',reason:'Question about hours'});
  await ops({action:'resolve',target:ticket.id,reason:'9 am to 6 pm'});
  await call({action:'appeal',caseId:ticket.id,reason:'What about weekends?'});
  await ops({action:'suspend',target:owner.uid,reason:'Under review'});
  await assert.rejects(call({action:'schedule',start:args.start}));
  await ops({action:'restore',target:owner.uid,reason:'Cleared'});
  assert.equal((await db.collection('audit').get()).size,4);
});

test('portfolio photos require consent and review, are stripped of metadata and removable',async()=>{
  assert.match(process.env.FIREBASE_STORAGE_EMULATOR_HOST ?? process.env.STORAGE_EMULATOR_HOST,/127\.0\.0\.1/);
  const {upload,image,moderate}=require('../portfolio');
  const sharp=require('sharp');
  const photo=(await sharp({create:{width:25,height:25,channels:3,background:'#ffffff'}}).withMetadata().jpeg().toBuffer()).toString('base64');
  const who=person('anu');
  await db.doc('applications/anu').set({state:'approved'});
  await db.doc('operators/reviewer').set({active:true});
  await assert.rejects(upload(db,who,{photo}));
  const saved=await upload(db,who,{photo,rights:true});
  const input={...saved,owner:'anu',area,category,offerId:'anu',action:'publishPhoto',reason:'Checked'};
  await assert.rejects(image(db,null,input));
  await assert.rejects(image(db,person('stranger'),input));
  await assert.rejects(moderate(db,who,input));
  await moderate(db,person('reviewer'),input);
  const result=await image(db,null,input);
  assert.equal((await sharp(Buffer.from(result.photo,'base64')).metadata()).exif,undefined);
  await moderate(db,who,{...input,action:'removePhoto'});
  await assert.rejects(image(db,null,input));
});

const ready = {kind:'individual',performerName:'Lal',about:'Daytime portraiture',languages:['English'],
  experienceYears:1,area,travelLimitKm:5,style:'solo',totalPaise:100000,durationMinutes:30,
  deliveryDays:2,inclusions:'6 edits',exclusions:'Printing'};

async function approved(uid, phoneNumber) {
  const auth = getAuth(app);
  for (const name of ['applications','providers','portfolios']) await db.doc(name+'/'+uid).delete();
  await auth.deleteUser(uid).catch(()=>{});
  await auth.createUser({uid,email:uid+'@example.test',emailVerified:true,phoneNumber});
  await db.doc('operators/reviewer').set({active:true});
  const ops = input => operations(db,auth,person('reviewer'),input,now);
  const publish = async draft => {
    await application(db,person(uid),{action:'submit',draft,agreed:['adult','rights','checks']});
    const {applications} = await ops({action:'queue'});
    await ops({action:'approve',target:uid,version:applications.find(a=>a.id===uid).version,
      reason:'Checked',distanceM:500,identity:true,skills:true});
  };
  await publish(ready);
  return { auth, ops, publish };
}
const board = uid => market(db,person(uid),{action:'dashboard'},now);

test('approved terms change only after another review, which keeps open times', async () => {
  const { ops, publish } = await approved('lal','+919811112244');
  await market(db,person('lal'),{action:'schedule',start:args.start},now);
  const {offerId} = (await board('lal')).listing;
  const live = where => details(db,{category,area:where,id:offerId},now);
  await assert.rejects(application(db,person('lal'),{action:'save',draft:ready}));
  await application(db,person('lal'),{action:'revise'});
  const dearer = {...ready,totalPaise:150000};
  await application(db,person('lal'),{action:'submit',draft:dearer,agreed:['adult','rights','checks']});
  assert.equal((await live(area)).totalPaise,100000);
  const [sent] = (await ops({action:'queue'})).applications.filter(a=>a.id==='lal');
  await ops({action:'return',target:'lal',version:sent.version,reason:'Explain the new price'});
  assert.equal((await application(db,person('lal'),{action:'get'})).feedback,'Explain the new price');
  assert.equal((await application(db,person('lal'),{action:'save',draft:dearer})).feedback,'Explain the new price');
  await publish(dearer);
  assert.equal((await live(area)).totalPaise,150000);
  assert.equal((await live(area)).openings.length,1);
  await application(db,person('lal'),{action:'revise'});
  await publish({...dearer,area:'madhapur'});
  assert.equal(await live(area),null);
  assert.equal((await live('madhapur')).totalPaise,150000);
});

const { erase } = require('../privacy');
test('deleting an account waits for open bookings, then removes the person', async () => {
  const { auth } = await approved('leaver','+919811112255');
  await market(db,person('leaver'),{action:'schedule',start:args.start},now);
  const {listing} = await board('leaver');
  const terms = await details(db,{category,area,id:listing.offerId},now);
  const {id} = await ask('customer',{offerId:listing.offerId,terms,retry:'leaver1'});
  await assert.rejects(erase(db,auth,person('leaver'),now),{code:'activeBookings'});
  await run(id,'accept','leaver');
  await run(id,'pay','customer',{amount:100000});
  await run(id,'message','leaver',{body:'My private number',retry:'m1'});
  await run(id,'message','customer',{body:'Thank you',retry:'m2'});
  await run(id,'cancel','leaver',{reason:'Moving away'});
  await erase(db,auth,person('leaver'),now);
  await assert.rejects(auth.getUser('leaver'));
  for (const name of ['applications','providers','portfolios']) {
    assert.equal((await db.doc(name+'/leaver').get()).exists,false);
  }
  assert.equal(await details(db,{category,area,id:listing.offerId},now),null);
  const thread = await market(db,person('customer'),{action:'thread',booking:id},now);
  assert.deepEqual(new Set(thread.messages.map(m=>m.body)),
    new Set(['Removed with this person’s account.','Thank you']));
  await erase(db,auth,person('leaver'),now);
  await db.doc('operators/reviewer').set({active:true});
  await assert.rejects(erase(db,auth,person('reviewer'),now),{code:'denied'});
});

const paid = async id => (await db.doc('bookings/'+id).get()).get('payment');
const ledger = async id => (await db.collection('ledger').where('booking','==',id).get())
  .docs.map(d=>d.get('kind')).sort();

test('payment is held after acceptance and released less 5% only on receipt', async () => {
  const {id} = await ask();
  await assert.rejects(pay(id));
  assert.equal((await run(id,'accept')).state,'accepted');
  await assert.rejects(pay(id,'anu'));
  await assert.rejects(run(id,'pay','customer',{amount:1}));
  await assert.rejects(run(id,'attend','anu',{},args.start));
  const results = await Promise.allSettled([pay(id),pay(id)]);
  assert.equal(results.filter(r=>r.status==='fulfilled').length,1);
  assert.deepEqual(await ledger(id),['hold']);
  await run(id,'attend','anu',{},args.start);
  await run(id,'deliver','anu',{body:'Gallery'},args.start+hour);
  assert.equal((await paid(id)).state,'held');
  await assert.rejects(run(id,'receive','anu',{},args.start+day));
  await run(id,'receive','customer',{},args.start+day);
  const {state,amount,fee,payout} = await paid(id);
  assert.deepEqual({state,amount,fee,payout},{state:'released',amount:180000,fee:9000,payout:171000});
  assert.deepEqual(await ledger(id),['hold','released']);
  const seen = async uid => (await market(db,person(uid),{action:'thread',booking:id},now));
  assert.equal((await seen('customer')).earning,undefined);
  assert.equal((await seen('anu')).earning.payout,171000);
});

test('an unpaid time is free again after a day', async () => {
  const {id} = await ask();
  await run(id,'accept');
  const next = async at => (await details(db,{category,area,id:'anu'},at)).nextStart;
  assert.equal(await next(now),args.start+day);
  await assert.rejects(pay(id,'customer',now+day));
  assert.equal((await market(db,person('customer'),{action:'thread',booking:id},now+day)).state,'unpaid');
  // Search needs a day's notice, so look at the slot itself.
  const {available} = require('../schedule');
  const profile = (await db.doc('providers/anu').get()).data();
  assert.equal(available(profile,{durationMinutes:45},args.start,null,now+day-1),false);
  assert.equal(available(profile,{durationMinutes:45},args.start,null,now+day),true);
});

test('cancelling refunds in full, and a missed delivery can be claimed back', async () => {
  const first = await ask();
  await run(first.id,'accept');
  await pay(first.id);
  await run(first.id,'cancel','anu',{reason:'Unwell'});
  assert.deepEqual([(await paid(first.id)).state,(await paid(first.id)).amount,(await paid(first.id)).fee],
    ['refunded',180000,0]);
  const {id} = await ask('customer',{retry:'again'});
  await run(id,'accept');
  await pay(id);
  const due = (await db.doc('bookings/'+id).get()).get('due');
  await assert.rejects(run(id,'refund','customer',{},due));
  await assert.rejects(run(id,'refund','anu',{},due+1));
  assert.equal((await run(id,'refund','customer',{},due+1)).state,'refunded');
  await assert.rejects(run(id,'refund','customer',{},due+2));
  assert.deepEqual(await ledger(id),['hold','refunded']);
});

test('staff settle a stuck payment once, and never their own', async () => {
  await db.doc('operators/reviewer').set({active:true});
  const ops = input => operations(db,getAuth(app),person('reviewer'),input,now);
  const {id} = await ask();
  await run(id,'accept');
  await pay(id);
  const decide = action => ops({action,target:id,reason:'Checked with both'});
  await assert.rejects(decide('release'));
  await run(id,'attend','anu',{},args.start);
  await run(id,'deliver','anu',{body:'Gallery'},args.start+hour);
  await decide('release');
  assert.equal((await paid(id)).state,'released');
  await assert.rejects(decide('refund'));
  const own = await ask('reviewer',{retry:'own',start:args.start+day});
  await run(own.id,'accept');
  await pay(own.id,'reviewer');
  await assert.rejects(ops({action:'refund',target:own.id,reason:'Mine'}));
});

test('without the emulator nobody can pretend to pay', () => {
  const {hold} = require('../payments');
  const saved = process.env.FIRESTORE_EMULATOR_HOST;
  delete process.env.FIRESTORE_EMULATOR_HOST;
  try {
    assert.throws(()=>hold(db,null,'x',{terms:{totalPaise:1}},now),{code:'paymentsClosed'});
  } finally { process.env.FIRESTORE_EMULATOR_HOST = saved; }
});
