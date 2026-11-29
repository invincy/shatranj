const assert=require('node:assert/strict'),{randomBytes}=require('node:crypto');
const endpoint='https://asia-south1-life-by-adichimp.cloudfunctions.net/shatranjRooms';
const host={room:randomBytes(16).toString('hex'),token:randomBytes(32).toString('hex'),invite:randomBytes(32).toString('hex')};
async function api(body,status=200){const r=await fetch(endpoint,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});const v=await r.json();assert.equal(r.status,status,JSON.stringify(v));return v;}
(async()=>{const created=await api({...host,action:'create'});assert.match(created.code,/^[A-HJ-NP-Z2-9]{6}$/);assert.equal((await api({...host,action:'create'})).code,created.code);
await api({action:'resolve',code:'1'},400);const lookup=await api({action:'resolve',code:created.code.toLowerCase()});assert.equal(lookup.room,host.room);assert.equal(lookup.invite,host.invite);
const guest={...lookup,token:randomBytes(32).toString('hex')};assert.equal((await api({...guest,action:'join'})).side,'b');
await api({...host,action:'move',move:'e2e4',revision:0,request:randomBytes(16).toString('hex')});assert.deepEqual((await api({...guest,action:'state'})).moves,['e2e4']);
const direct=await fetch('https://firestore.googleapis.com/v1/projects/life-by-adichimp/databases/(default)/documents/shatranjRoomCodes/'+created.code);assert.equal(direct.status,403);
console.log('PASS live six-character code, stable creation retry, lowercase lookup, invalid input, guest joins, move sync, private code mapping');})().catch(e=>{console.error(e.message);process.exitCode=1;});
