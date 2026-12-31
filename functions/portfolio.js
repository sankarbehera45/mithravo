'use strict';

const { getStorage } = require('firebase-admin/storage');
const { check,id,text } = require('./bookings');
const { approvedFor,supports } = require('./search');

function file(db,photo) {
  const local = process.env.STORAGE_EMULATOR_HOST || process.env.FIREBASE_STORAGE_EMULATOR_HOST;
  const bucket = local ? 'demo-mithravo.appspot.com' : undefined;
  return getStorage().bucket(bucket).file('portfolio/' + id(photo) + '.jpg');
}

async function upload(db,who,input,now=Date.now()) {
  check(who.phone && who.email && input.rights===true,'denied');
  check(typeof input.photo==='string' && input.photo.length<3000000,'input');
  const ref=db.doc('portfolios/'+who.uid);
  const first=await db.doc('applications/'+who.uid).get();
  check(['submitted','approved'].includes(first.get('state')),'denied');
  let jpeg;
  try {
    const sharp=require('sharp');
    const image=sharp(Buffer.from(input.photo,'base64'),{limitInputPixels:16000000,failOn:'error'});
    check(['jpeg','png','webp'].includes((await image.metadata()).format),'input');
    jpeg=await image.rotate().resize(960,960,{fit:'inside',withoutEnlargement:true}).jpeg({quality:83}).toBuffer();
    check(jpeg.length<700000,'input');
  } catch {check(false,'input');}
  const photo=db.collection('photos').doc().id;
  const object=file(db,photo);
  await object.save(jpeg,{contentType:'image/jpeg',resumable:false});
  try {
    await db.runTransaction(async tx=>{
      const [album,account,app]=await tx.getAll(ref,db.doc('accounts/'+who.uid),first.ref);
      check(!account.get('suspended') && ['submitted','approved'].includes(app.get('state')),'denied');
      const photos=album.get('photos')??[];
      check(photos.length<6);
      tx.set(ref,{photos:[...photos,{photo,state:'pending',rightsAt:now}]});
    });
  } catch(e) {
    await object.delete({ignoreNotFound:true});
    throw e;
  }
  return {photo};
}

async function moderate(db,who,input,now=Date.now()) {
  const own=input.action==='removePhoto';
  const owner=own?who.uid:id(input.owner);
  const photo=id(input.photo);
  const publish=input.action==='publishPhoto';
  await db.runTransaction(async tx=>{
    const [album,profile,role,user]=await tx.getAll(db.doc('portfolios/'+owner),
      db.doc('providers/'+owner),db.doc('operators/'+who.uid),db.doc('accounts/'+who.uid));
    check(own || (role.get('active')===true && !user.get('suspended') && owner!==who.uid),'denied');
    const photos=album.get('photos')??[];
    const item=photos.find(p=>p.photo===photo);
    check(item && (!publish || item.state==='pending'));
    const next=photos.filter(p=>p.photo!==photo);
    if(publish)next.push({...item,state:'published'});
    tx.set(album.ref,{photos:next});
    if(profile.exists)tx.update(profile.ref,{portfolio:next.filter(p=>p.state==='published').map(p=>p.photo)});
    tx.create(db.collection('audit').doc(),{action:input.action,actor:who.uid,target:owner,
      at:now,photo,reason:own?'Owner removed':text(input.reason)});
  });
  if(!publish)await file(db,photo).delete({ignoreNotFound:true});
  return {ok:true};
}

async function image(db,who,input) {
  const photo=id(input.photo);
  if(who){
    const [role,account,album]=await db.getAll(db.doc('operators/'+who.uid),db.doc('accounts/'+who.uid),
      db.doc('portfolios/'+id(input.owner)));
    check((input.owner===who.uid || (role.get('active')===true && !account.get('suspended'))) &&
      album.get('photos')?.some(p=>p.photo===photo),'denied');
  }else{
    const {offerRef}=require('./bookings');
    const [category,listing]=await db.getAll(db.doc('categories/'+id(input.category)),offerRef(db,input));
    check(supports(category.data(),input.area)&&listing.get('active'),'denied');
    const p=(await db.doc('providers/'+listing.get('providerId')).get()).data();
    check(approvedFor(p,input.category)&&p.portfolio?.includes(photo),'denied');
  }
  const [bytes]=await file(db,photo).download();
  return {photo:bytes.toString('base64')};
}
module.exports={upload,moderate,image};
