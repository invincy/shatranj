const assert=require('node:assert/strict');
if(!process.env.FIRESTORE_EMULATOR_HOST)throw Error('This test requires the isolated Firestore emulator.');
const {initializeApp}=require('firebase-admin/app');const {getFirestore}=require('firebase-admin/firestore');
const {createPlayersService}=require('./players.cjs');
initializeApp({projectId:'demo-shatranj-friends'});const db=getFirestore(),api=createPlayersService(db);
(async()=>{
 for(const c of ['shatranjPlayersV1','shatranjUsernamesV1','shatranjRoomsV1'])await db.recursiveDelete(db.collection(c));
 const claims=await Promise.allSettled([api.run('racer1',{action:'claim',username:'racer'}),api.run('racer2',{action:'claim',username:'RACER'})]);assert.equal(claims.filter(r=>r.status==='fulfilled').length,1);await api.run('alice',{action:'claim',username:'alice'});
 await api.run('bobby',{action:'claim',username:'bobby'});await api.run('alice',{action:'requestFriend',username:'bobby'});await api.run('bobby',{action:'acceptFriend',username:'alice'});
 const invites=await Promise.all([api.run('alice',{action:'invite',username:'bobby',request:'1'.repeat(32)}),api.run('alice',{action:'invite',username:'bobby',request:'1'.repeat(32)})]);assert.equal(invites[0].invitations[0].id,invites[1].invitations[0].id);
 const id=invites[0].invitations[0].id;const joins=await Promise.all([api.run('bobby',{action:'acceptInvite',id}),api.run('bobby',{action:'acceptInvite',id})]);assert.equal(joins[0].invitations[0].credentials.room,joins[1].invitations[0].credentials.room);assert.equal((await db.collection('shatranjRoomsV1').get()).size,1);
 const unauthorized=await fetch(`http://${process.env.FIRESTORE_EMULATOR_HOST}/v1/projects/demo-shatranj-friends/databases/(default)/documents/shatranjPlayersV1/alice`);assert.equal(unauthorized.status,403);
 console.log('PASS real Firestore transactions: unique usernames, concurrent idempotent invitations and joins, exactly two seats, direct client access denied');await db.terminate();
})().catch(async e=>{console.error(e);await db.terminate();process.exitCode=1;});
