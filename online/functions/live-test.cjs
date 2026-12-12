const assert=require('node:assert/strict'),{randomBytes}=require('node:crypto');
const url='https://asia-south1-life-by-adichimp.cloudfunctions.net/shatranjRooms';
const room=randomBytes(16).toString('hex'),invite=randomBytes(32).toString('hex'),w=randomBytes(32).toString('hex'),b=randomBytes(32).toString('hex');
async function call(action,token,extra={},expected=200){const r=await fetch(url,{method:'POST',headers:{'Content-Type':'application/json','Origin':'https://invincy.github.io'},body:JSON.stringify({action,room,invite,token,...extra})});const raw=await r.text();let v;try{v=JSON.parse(raw);}catch{throw Error(action+": HTTP "+r.status+" "+raw.slice(0,180));}assert.equal(r.status,expected,JSON.stringify(v));assert.equal(r.headers.get('access-control-allow-origin'),'https://invincy.github.io');return v;}
(async()=>{
 await call('create',w);const joins=await Promise.allSettled([call('join',b),call('join',b)]);assert(joins.every(r=>r.status==='fulfilled'));
 await call('join',randomBytes(32).toString('hex'),{},409);
 await call('move',b,{move:'e7e5',revision:0,request:randomBytes(16).toString('hex')},409);
 const seq=['f2f3','e7e5','g2g4','d8h4'];for(let i=0;i<seq.length;i++){const token=i%2?b:w;const body={move:seq[i],revision:i,request:randomBytes(16).toString('hex')};await Promise.all([call('move',token,body),call('move',token,body)]);}
 const state=await call('join',w);assert.deepEqual(state.moves,seq);assert.equal(state.status,'black_wins');assert.deepEqual((await call('state',b)).moves,seq);
 const direct=await fetch('https://firestore.googleapis.com/v1/projects/life-by-adichimp/databases/(default)/documents/shatranjRoomsV1/'+room);assert.equal(direct.status,403);
 console.log('PASS live two seats, concurrent joins, third-player rejection, turn enforcement, concurrent duplicate moves, checkmate, reconnect, CORS, private database access');
})().catch(e=>{console.error(e.message);process.exitCode=1;});
