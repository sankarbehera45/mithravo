'use strict';
const { FieldValue } = require('firebase-admin/firestore');
const { id, check, text, offerRef, status } = require('./bookings');
const { daylight } = require('./schedule');
const { supports } = require('./search');
const { settle } = require('./payments');

async function operations(db, auth, who, input, now = Date.now()) {
  const uid = who.uid, {action} = input;
  if(['publishPhoto','rejectPhoto'].includes(action))return require('./portfolio').moderate(db,who,input);
  return db.runTransaction(async tx => {
    const [role, actor, category] = await tx.getAll(db.doc('operators/'+uid),
      db.doc('accounts/'+uid),db.doc('categories/photography'));
    check(role.get('active') === true && !actor.get('suspended'),'denied');
    if (action === 'queue') {
      const rows = async collection => (await tx.get(collection)).docs;
      const albums = await rows(db.collection('portfolios'));
      const applications = await rows(db.collection('applications').where('state','==','submitted'));
      const cases = await rows(db.collection('cases').where('state','==','open'));
      const bookings = await rows(db.collection('bookings'));
      const providers = await rows(db.collection('providers'));
      const reviews = await rows(db.collection('reviews').where('visible','==',true));
      const suspended = await rows(db.collection('accounts').where('suspended','==',true));
      const names = new Map([...applications.map(d=>[d.id,d.get('draft.performerName')]),
        ...providers.map(d=>[d.id,d.get('displayName')])]);
      return {
        photos:albums.flatMap(d=>d.get('photos').map(p=>({...p,owner:d.id,
          name:names.get(d.id) ?? null}))),
        active:category.get('active') === true,
        applications:applications.map(d=>({id:d.id, ...d.get('draft'),version:d.get('submittedAt').toMillis(),
          live:providers.some(p=>p.id===d.id && p.get('active'))})),
        cases:cases.map(d=>({id:d.id,...d.data()})),
        bookings:bookings.map(d=>({id:d.id,name:d.get('terms.name'),state:status(d.data(),now),source:d.get('source'),
          payment:d.get('payment') ?? null,
          customer:d.get('customer'), provider:d.get('provider'), start:d.get('start'),
          followUp:d.get('state') === 'delivered' && d.get('followUp') <= now})),
        providers:providers.map(d=>({id:d.id,name:d.get('displayName'),active:d.get('active')})),
        reviews:reviews.map(d=>({id:d.id,body:d.get('body'),rating:d.get('rating')})),
        suspended:suspended.map(d=>d.id),
      };
    }
    const target = id(input.target);
    check(uid !== target,'denied');
    const reason = text(input.reason);
    if (action === 'category') {
      check(target === 'photography' && typeof input.active === 'boolean','input');
      tx.update(category.ref,{active:input.active});
    } else if (action === 'approve' || action === 'return') {
      const [app,account,existing] = await tx.getAll(db.doc('applications/'+target),
        db.doc('accounts/'+target),db.doc('providers/'+target));
      check(app.get('state') === 'submitted' && app.get('submittedAt').toMillis() === input.version);
      if (action === 'return') {
        tx.update(app.ref,{state:'draft',feedback:reason});
        tx.create(db.collection('cases').doc(),{actor:target,action:'application',
          at:now,state:'closed',reason:'Application returned',decision:reason});
      } else {
        const user = await auth.getUser(target);
        const d = app.get('draft');
        check(user.phoneNumber && (user.emailVerified || user.providerData.some(p=>p.providerId==='google.com' && p.email)) &&
          !user.disabled && !account.get('suspended') && input.identity === true && input.skills === true &&
          app.get('consent.version') === 'pilot-draft-1' && supports(category.data(),d.area) &&
          category.get('styles').includes(d.style),'denied');
        check(Number.isInteger(input.distanceM) && input.distanceM >= 0 &&
          input.distanceM <= d.travelLimitKm * 1000,'input');
        const listing = { category:'photography',area:d.area,
          offerId:existing.get('listing.offerId') ?? db.collection('providers').doc().id };
        const album=await tx.get(db.doc('portfolios/'+target));
        // Approving changed terms must keep the opening times that still fit.
        const previous = existing.get('listing');
        const old = previous ? await tx.get(offerRef(db,previous)) : null;
        const starts = (old?.get('starts') ?? []).filter(t => t > now && daylight(t,d.durationMinutes));
        if (old?.exists && previous.area !== d.area) tx.update(old.ref,{active:false,starts:[]});
        const portfolio=(album.get('photos')??[]).filter(p=>p.state==='published').map(p=>p.photo);
        tx.set(existing.ref,{ portfolio, displayName:d.performerName, active:true, identityChecked:true,
          emailVerified:true, approvedCategories:['photography'], about:d.about, languages:d.languages,
          experienceYears:d.experienceYears, listing, bufferMinutes:30 },{merge:true});
        tx.set(offerRef(db,listing),{ providerId:target, active:true, starts, distanceM:input.distanceM,
          travelLimitM:d.travelLimitKm*1000, style:d.style, totalPaise:d.totalPaise,
          inclusions:d.inclusions, exclusions:d.exclusions, deliveryDays:d.deliveryDays,
          durationMinutes:d.durationMinutes });
        tx.update(app.ref,{state:'approved',feedback:FieldValue.delete()});
      }
    } else if (action === 'suspend' || action === 'restore') {
      const profile = await tx.get(db.doc('providers/'+target));
      tx.set(db.doc('accounts/'+target),{ suspended:action === 'suspend' },{merge:true});
      if (profile.exists) tx.update(profile.ref,{active:action === 'restore'});
      tx.create(db.collection('cases').doc(),{actor:target,state:'closed',action,at:now,
        reason:action === 'suspend'?'Account suspended':'Account restored',decision:reason});
    } else if (action === 'resolve') {
      const item = await tx.get(db.doc('cases/'+target));
      check(item.get('state') === 'open' && item.get('actor') !== uid);
      tx.update(item.ref,{state:'closed',decision:reason});
    } else if (action === 'release' || action === 'refund') {
      const booking = await tx.get(db.doc('bookings/'+target));
      const b = booking.data();
      check(b?.payment?.state === 'held');
      check(![b.customer,b.provider].includes(uid),'denied');
      const profile = await tx.get(db.doc('providers/'+b.provider));
      // Paying out needs a session the photographer says was delivered.
      check(action === 'refund' || b.state === 'delivered');
      const done = action === 'release';
      tx.update(booking.ref,{state:done?'completed':'refunded',updated:now,
        ...settle(db,tx,target,b,done?'released':'refunded',now)});
      tx.create(booking.ref.collection('events').doc(),{action,actor:uid,at:now});
      if (!done && b.start > now && profile.exists) {
        tx.update(profile.ref,{reservations:(profile.get('reservations')??[]).filter(r=>r.id!==target)});
      }
    } else if (action === 'hide') {
      const review = await tx.get(db.doc('reviews/'+target));
      check(review.get('visible') === true);
      const provider = await tx.get(db.doc('providers/'+review.get('provider')));
      tx.update(provider.ref,{count:provider.get('count')-1,stars:provider.get('stars')-review.get('rating')});
      tx.update(review.ref,{visible:false});
    } else check(false,'input');
    tx.create(db.collection('audit').doc(),{actor:uid,target,action,reason,at:now,
      active:input.active ?? null,identity:input.identity === true,skills:input.skills === true});
    return {ok:true};
  });
}
module.exports = {operations};
