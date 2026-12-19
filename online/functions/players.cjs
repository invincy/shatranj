const {randomBytes}=require('node:crypto');
const {apply,hash,fail}=require('./rooms.cjs');
const HOUR=3600000,DAY=24*HOUR;
function username(value){const name=typeof value==='string'?value.trim().toLowerCase():'';if(!/^[a-z][a-z0-9_]{2,19}$/.test(name))fail(400,'Use 3–20 letters, numbers or underscores, starting with a letter.');return name;}
const clone=v=>structuredClone(v);
function trim(profile,now){const p=clone(profile);p.friends||={};p.requests=Object.fromEntries(Object.entries(p.requests||{}).filter(([,v])=>v.expiresAt>now));p.invites=Object.fromEntries(Object.entries(p.invites||{}).filter(([,v])=>v.expiresAt>now));return p;}
function publicState(profile,now){
 if(!profile)return {profile:null,friends:[],requests:[],invitations:[]};
 const p=trim(profile,now);
 return {profile:{username:p.username},friends:Object.values(p.friends).sort(),requests:Object.values(p.requests).map(v=>({username:v.username,direction:v.direction})),invitations:Object.entries(p.invites).map(([id,v])=>({id,username:v.username,direction:v.direction,status:v.status,expiresAt:v.expiresAt,...(v.status==='accepted'?{credentials:v.credentials}:{})}))};
}
function quota(p,kind,limit,now){const bucket=p.budget?.[kind];const next=bucket&&bucket.expiresAt>now?bucket:{count:0,expiresAt:now+HOUR};if(next.count>=limit)fail(429,'Please wait before sending more requests.');p.budget={...p.budget,[kind]:{...next,count:next.count+1}};}
function createPlayersService(db,{now=Date.now,random=n=>randomBytes(n).toString('hex')}={}){
 const player=uid=>db.collection('shatranjPlayersV1').doc(uid),claim=name=>db.collection('shatranjUsernamesV1').doc(name),room=id=>db.collection('shatranjRoomsV1').doc(id);
 async function run(uid,body){
  if(typeof uid!=='string'||!uid||uid.length>128||uid.includes('/'))fail(401,'Sign in to use friends.');
  const action=body?.action,time=now();
  if(action==='state')return publicState((await player(uid).get()).data(),time);
  const generated={room:random(16),invite:random(32),white:random(32),black:random(32)};
  const result=await db.runTransaction(async tx=>{
   try{
    const ownRef=player(uid),snap=await tx.get(ownRef);let own=snap.exists?trim(snap.data(),time):null;const writes=[];
    const finish=()=>{for(const [ref,data] of writes)tx.set(ref,data);return {state:publicState(own,time)};};
    if(action==='claim'){
     const name=username(body.username),nameRef=claim(name),existing=await tx.get(nameRef);
     if(own){if(own.username!==name)fail(409,'This account already has a chess username.');return {state:publicState(own,time)};}
     if(existing.exists&&existing.data().uid!==uid)fail(409,'That username is taken. Choose another.');
     own={username:name,createdAt:time,friends:{},requests:{},invites:{}};writes.push([nameRef,{uid}],[ownRef,own]);return finish();
    }
    if(!own)fail(409,'Choose your chess username first.');
    let otherUid,entry;
    if(['acceptInvite','declineInvite','dismissInvite'].includes(action)){
     if(typeof body.id!=='string'||!/^[a-f0-9]{32}$/.test(body.id))fail(400,'Invalid invitation.');
     entry=own.invites[body.id];if(!entry)fail(410,'That invitation has expired or was cancelled.');otherUid=entry.peer;
    }else{
     const name=username(body.username),lookup=await tx.get(claim(name));if(!lookup.exists)fail(404,'No player has that username.');otherUid=lookup.data().uid;
    }
    if(otherUid===uid)fail(400,'Choose another player.');
    const otherRef=player(otherUid),otherSnap=await tx.get(otherRef);if(!otherSnap.exists)fail(404,'Player unavailable.');const other=trim(otherSnap.data(),time);
    const friends=own.friends[otherUid]&&other.friends[uid];
    if(action==='requestFriend'){
     if(friends||own.requests[otherUid]?.direction==='sent')return {state:publicState(own,time)};
     if(own.requests[otherUid])fail(409,'This player already sent you a request. Accept it below.');
     if(Object.keys(own.requests).length>=40||Object.keys(other.requests).length>=40)fail(409,'Friend request list is full.');
     if(Object.keys(own.friends).length>=100||Object.keys(other.friends).length>=100)fail(409,'Friend list is full.');
     quota(own,'friends',30,time);
     own.requests[otherUid]={username:other.username,direction:'sent',expiresAt:time+7*DAY};other.requests[uid]={username:own.username,direction:'received',expiresAt:time+7*DAY};
    }else if(action==='acceptFriend'){
     if(!friends){
      if(own.requests[otherUid]?.direction!=='received'||other.requests[uid]?.direction!=='sent')fail(409,'This friend request is no longer available.');
      if(Object.keys(own.friends).length>=100||Object.keys(other.friends).length>=100)fail(409,'Friend list is full.');
      own.friends[otherUid]=other.username;other.friends[uid]=own.username;delete own.requests[otherUid];delete other.requests[uid];
     }
    }else if(action==='declineFriend'){
     delete own.requests[otherUid];delete other.requests[uid];
    }else if(action==='removeFriend'){
     delete own.friends[otherUid];delete other.friends[uid];delete own.requests[otherUid];delete other.requests[uid];
     for(const [id,v] of Object.entries(own.invites)){if(v.peer===otherUid&&v.status==='pending'){delete own.invites[id];delete other.invites[id];}}
    }else if(action==='invite'){
     if(!friends)fail(403,'Accept the friend request before inviting this player.');
     if(typeof body.request!=='string'||!/^[a-f0-9]{32}$/.test(body.request))fail(400,'Invalid invitation request.');
     const id=hash(uid+':'+body.request).slice(0,32);
     if(own.invites[id]||Object.values(own.invites).some(v=>v.peer===otherUid&&v.status==='pending'))return {state:publicState(own,time)};
     if(Object.keys(own.invites).length>=20||Object.keys(other.invites).length>=20)fail(409,'Invitation list is full. Dismiss old invitations first.');
     quota(own,'invites',12,time);
     const common={status:'pending',expiresAt:time+10*60000,request:body.request};
     own.invites[id]={...common,peer:otherUid,username:other.username,direction:'sent',credentials:{room:generated.room,invite:generated.invite,token:generated.white}};
     other.invites[id]={...common,peer:uid,username:own.username,direction:'received',credentials:{room:generated.room,invite:generated.invite,token:generated.black}};
    }else if(action==='acceptInvite'){
     if(entry.status==='accepted')return {state:publicState(own,time)};
     if(entry.direction!=='received'||!friends)fail(403,'Only the invited friend can accept this match.');
     const paired=other.invites[body.id];if(!paired||paired.status!=='pending'||paired.peer!==uid)fail(410,'That invitation is no longer available.');
     // All reads precede writes. The room and both private seat records commit
     // together; retries can never allocate a third seat or duplicate a game.
     for(const p of [own,other]){
      if(p.activeRoom){const active=await tx.get(room(p.activeRoom));const r=active.data();if(r&&r.expiresAt>time&&['waiting','playing'].includes(r.status))fail(409,'Finish your current match before accepting another.');}
     }
     const roomRef=room(entry.credentials.room),old=await tx.get(roomRef);
     let next=apply('create',paired.credentials,old.data()||null,time);next=apply('join',entry.credentials,next,time);
     writes.push([roomRef,next]);entry.status=paired.status='accepted';entry.expiresAt=paired.expiresAt=next.expiresAt;own.activeRoom=other.activeRoom=entry.credentials.room;
    }else if(action==='declineInvite'||action==='dismissInvite'){
     if(action==='declineInvite'&&entry.status!=='pending')fail(409,'This match has already started. Open the match to resign.');
     if(action==='dismissInvite'&&entry.status!=='accepted')fail(409,'This invitation is still pending.');
     if(entry.status==='accepted'){
      const active=await tx.get(room(entry.credentials.room)),r=active.data();if(r&&r.expiresAt>time&&['waiting','playing'].includes(r.status))fail(409,'Finish the match before dismissing it.');
      if(own.activeRoom===entry.credentials.room)delete own.activeRoom;
     }
     delete own.invites[body.id];if(entry.status==='pending')delete other.invites[body.id];
    }else fail(400,'Unknown player action.');
    writes.push([ownRef,own],[otherRef,other]);return finish();
   }catch(error){if(Number.isInteger(error.code)&&error.code>=400&&error.code<500)return {error:{code:error.code,message:error.message}};throw error;}
  });
  if(result.error)fail(result.error.code,result.error.message);return result.state;
 }
 return {run};
}
module.exports={createPlayersService,publicState,username};
