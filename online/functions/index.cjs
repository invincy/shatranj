const {onRequest}=require('firebase-functions/v2/https');
const {onSchedule}=require('firebase-functions/v2/scheduler');
const {initializeApp}=require('firebase-admin/app');
const {getFirestore}=require('firebase-admin/firestore');
const {randomInt}=require('node:crypto');
const alphabet='ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const roomCode=()=>Array.from({length:6},()=>alphabet[randomInt(alphabet.length)]).join('');
const {apply,view,hash,fail}=require('./rooms.cjs');
initializeApp();const db=getFirestore();
exports.shatranjRooms=onRequest({region:'asia-south1',cors:['https://invincy.github.io','http://localhost:8768'],maxInstances:2,minInstances:0,memory:'256MiB',timeoutSeconds:60},async(req,res)=>{
 res.set('Cache-Control','no-store');
 try{
  if(req.method!=='POST')fail(405,'Use POST.');
  if(!req.is('application/json')||JSON.stringify(req.body).length>4096)fail(400,'Invalid request.');
  const {action,room:id}=req.body;
  if(action==='resolve'){
   const code=String(req.body.code||'').toUpperCase().replace(/[\s-]/g,'');
   if(!/^[A-HJ-NP-Z2-9]{6}$/.test(code))fail(400,'Enter the six-character room code.');
   const limit=db.collection('shatranjRoomLimits').doc('lookup-'+hash(req.ip||'unknown'));
   const allowed=await db.runTransaction(async tx=>{const snap=await tx.get(limit);const now=Date.now();const old=snap.data();const data=old&&old.expiresAt>now?old:{count:0,expiresAt:now+600000};if(data.count>=30)return false;tx.set(limit,{...data,count:data.count+1});return true;});
   if(!allowed)fail(429,'Too many code attempts. Wait a few minutes before trying again.');
   const snap=await db.collection('shatranjRoomCodes').doc(code).get();const data=snap.data();
   if(!data||data.expiresAt<=Date.now())fail(404,'Code not found or expired. Check it with your friend.');
   res.json({room:data.room,invite:data.invite});return;
  }
  if(typeof id!=='string'||!/^[a-f0-9]{32}$/.test(id))fail(400,'Invalid room.');
  if(action==='create'){
   const ref=db.collection('shatranjRoomLimits').doc(hash(req.ip||'unknown'));
   await db.runTransaction(async tx=>{const snap=await tx.get(ref);const old=snap.data();const now=Date.now();const data=old&&old.expiresAt>now?old:{count:0,expiresAt:now+3600000};if(data.count>=12)fail(429,'Please wait before creating another room.');tx.set(ref,{...data,count:data.count+1});});
  }
  const ref=db.collection('shatranjRoomsV1').doc(id);
  if(action==='state'){const snap=await ref.get();const old=snap.exists?snap.data():null;const next=apply(action,req.body,old);if(next!==old){const field=next.seenWhite!==old.seenWhite?'seenWhite':'seenBlack';await ref.update({[field]:next[field]});}res.json(view(next,req.body.token));return;}
  const result=await db.runTransaction(async tx=>{const snap=await tx.get(ref);const old=snap.exists?snap.data():null;try{let next=apply(action==='code'?'state':action,req.body,old);
   if((action==='create'||action==='code')&&!next.code){
    if(hash(req.body.invite)!==next.invite)fail(400,'Invite does not match this room.');
    const code=roomCode(),codeRef=db.collection('shatranjRoomCodes').doc(code);const taken=await tx.get(codeRef);
    if(taken.exists&&taken.data().expiresAt>Date.now())fail(503,'Please try creating the room again.');
    tx.set(codeRef,{room:id,invite:req.body.invite,expiresAt:next.expiresAt});next={...next,code};
   }
   tx.set(ref,next);return {room:next};}catch(e){if(Number.isInteger(e.code)&&e.code>=400&&e.code<500){if(old)tx.set(ref,old);return {error:{code:e.code,message:e.message}};}throw e;}});
  if(result.error)fail(result.error.code,result.error.message);
  res.json(view(result.room,req.body.token));
 }catch(e){const publicError=Number.isInteger(e.code)&&e.code>=400&&e.code<600;res.status(publicError?e.code:500).json({error:publicError?e.message:'Room service is temporarily unavailable. Please retry.'});}
});
exports.shatranjRoomCleanup=onSchedule({schedule:'every 60 minutes',region:'asia-south1',maxInstances:1,memory:'256MiB'},async()=>{
 for(const collection of ['shatranjRoomsV1','shatranjRoomLimits','shatranjRoomCodes']){
  const docs=await db.collection(collection).where('expiresAt','<=',Date.now()).limit(500).get();
  if(docs.empty)continue;const batch=db.batch();docs.forEach(doc=>batch.delete(doc.ref));await batch.commit();
 }
});

// Account profiles and private friend invitations share the existing room
// codebase, while keeping their data inaccessible to direct browser queries.
const {getAuth}=require('firebase-admin/auth');
const {createPlayersService}=require('./players.cjs');
const {handler:playersHandler}=require('./players-http.cjs');
exports.shatranjPlayers=onRequest({region:'asia-south1',cors:['https://invincy.github.io','http://localhost:8768'],maxInstances:2,minInstances:0,memory:'256MiB',timeoutSeconds:60},playersHandler(createPlayersService(db),token=>getAuth().verifyIdToken(token,true)));
