const {onRequest}=require('firebase-functions/v2/https');
const {onSchedule}=require('firebase-functions/v2/scheduler');
const {initializeApp}=require('firebase-admin/app');
const {getFirestore}=require('firebase-admin/firestore');
const {apply,view,hash,fail}=require('./rooms.cjs');
initializeApp();const db=getFirestore();
exports.shatranjRooms=onRequest({region:'asia-south1',cors:['https://invincy.github.io','http://localhost:8768'],maxInstances:2,minInstances:0,memory:'256MiB',timeoutSeconds:60},async(req,res)=>{
 res.set('Cache-Control','no-store');
 try{
  if(req.method!=='POST')fail(405,'Use POST.');
  if(!req.is('application/json')||JSON.stringify(req.body).length>4096)fail(400,'Invalid request.');
  const {action,room:id}=req.body;
  if(typeof id!=='string'||!/^[a-f0-9]{32}$/.test(id))fail(400,'Invalid room.');
  if(action==='create'){
   const ref=db.collection('shatranjRoomLimits').doc(hash(req.ip||'unknown'));
   await db.runTransaction(async tx=>{const snap=await tx.get(ref);const old=snap.data();const now=Date.now();const data=old&&old.expiresAt>now?old:{count:0,expiresAt:now+3600000};if(data.count>=12)fail(429,'Please wait before creating another room.');tx.set(ref,{...data,count:data.count+1});});
  }
  const ref=db.collection('shatranjRoomsV1').doc(id);
  if(action==='state'){const snap=await ref.get();const old=snap.exists?snap.data():null;const next=apply(action,req.body,old);if(next!==old){const field=next.seenWhite!==old.seenWhite?'seenWhite':'seenBlack';await ref.update({[field]:next[field]});}res.json(view(next,req.body.token));return;}
  const result=await db.runTransaction(async tx=>{const snap=await tx.get(ref);const old=snap.exists?snap.data():null;try{const next=apply(action,req.body,old);tx.set(ref,next);return {room:next};}catch(e){if(Number.isInteger(e.code)&&e.code>=400&&e.code<500){if(old)tx.set(ref,old);return {error:{code:e.code,message:e.message}};}throw e;}});
  if(result.error)fail(result.error.code,result.error.message);
  res.json(view(result.room,req.body.token));
 }catch(e){const publicError=Number.isInteger(e.code)&&e.code>=400&&e.code<600;res.status(publicError?e.code:500).json({error:publicError?e.message:'Room service is temporarily unavailable. Please retry.'});}
});
exports.shatranjRoomCleanup=onSchedule({schedule:'every 60 minutes',region:'asia-south1',maxInstances:1,memory:'256MiB'},async()=>{
 for(const collection of ['shatranjRoomsV1','shatranjRoomLimits']){
  const docs=await db.collection(collection).where('expiresAt','<=',Date.now()).limit(500).get();
  if(docs.empty)continue;const batch=db.batch();docs.forEach(doc=>batch.delete(doc.ref));await batch.commit();
 }
});
