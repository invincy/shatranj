(() => {
 const ENDPOINT='https://asia-south1-life-by-adichimp.cloudfunctions.net/shatranjRooms';
 const key='shatranj-private-room-v1';let active=null,events=[],timer=null,working=false,generation=0,pending=null,lastState=null,connected=false;
 const random=n=>Array.from(crypto.getRandomValues(new Uint8Array(n)),b=>b.toString(16).padStart(2,'0')).join('');
 const pack=()=>{try{const p=JSON.parse(localStorage.getItem(key)||'{}');return p?.rooms?p:{last:p?.room,rooms:p?.room?{[p.room]:p}:{}};}catch{return {rooms:{}};}};
 const read=id=>{const p=pack();return p.rooms[id||p.last]||null;};
 const save=v=>{try{const p=pack();p.rooms[v.room]=v;p.last=v.room;localStorage.setItem(key,JSON.stringify(p));}catch{throw Error('Browser storage is unavailable. Enable it to keep your room seat when reconnecting.');}};
 const invite=()=>{const p=new URLSearchParams(location.hash.slice(1));return /^[a-f0-9]{32}$/.test(p.get('room')||'')&&/^[a-f0-9]{64}$/.test(p.get('invite')||'')?{room:p.get('room'),invite:p.get('invite')}:null;};
 const emit=value=>events.push(value);
 async function request(action,room,extra={}){
  const controller=new AbortController();const timeout=setTimeout(()=>controller.abort(),30000);
  try{const response=await fetch(ENDPOINT,{method:'POST',headers:{'Content-Type':'application/json'},cache:'no-store',signal:controller.signal,body:JSON.stringify({...room,action,...extra})});const body=await response.json().catch(()=>({error:'Room service is reconnecting. Please try again.'}));if(!response.ok)throw Object.assign(Error(body.error||'Connection failed.'),{status:response.status});return body;}finally{clearTimeout(timeout);}
 }
 function schedule(){clearTimeout(timer);if(active)timer=setTimeout(sync,document.hidden?10000:3000);}
 function publish(state,type='state'){lastState=state;connected=true;emit({type,state});render();}
 async function sync(){
  if(!active||working){schedule();return;}working=true;const id=generation;const room=active;
  try{
   if(pending){await request(pending.action,room,pending.body);if(id!==generation)return;pending=null;}
   const state=await request('state',room);if(id===generation)publish(state);
  }catch(e){if(id!==generation)return;connected=false;if(e.status&&e.status<500){pending=null;emit({type:'error',message:e.message});}emit({type:'connection',message:e.status===410?e.message:'Reconnecting… moves are paused until both boards agree.'});message.textContent=e.message;}
  finally{if(id===generation){working=false;schedule();}}
 }
 function stop(){document.body.classList.remove("private-match");generation++;clearTimeout(timer);active=null;working=false;pending=null;connected=false;lastState=null;events=[];}
 async function enter(action,credentials){
  stop();const id=generation;message.textContent='Connecting…';setBusy(true);
  try{save(credentials);const state=await request(action,credentials);if(id!==generation)return;active=credentials;document.body.classList.add('private-match');publish(state,'start');schedule();panel.hidden=action!=='create';}
  catch(e){if(id===generation)message.textContent=e.message;}
  finally{setBusy(false);}
 }
 const panel=document.createElement('section');panel.id='online-room-panel';panel.hidden=true;panel.setAttribute('role','dialog');panel.setAttribute('aria-label','Private chess room');
 panel.innerHTML=`<div class="room-card"><button class="room-close" aria-label="Close">×</button><h2>Play with a friend</h2><p>No accounts. Just your private invite.</p><p id="room-message" role="status"></p><button id="room-create">Create private room</button><button id="room-join" hidden>Join your friend</button><button id="room-resume" hidden>Reconnect to your room</button><div id="room-share" hidden><label for="room-link">Send this link to your friend</label><input id="room-link" readonly><button id="room-copy">Copy invite link</button></div><button id="room-back" hidden>Return to battlefield</button><button id="room-resign" hidden>Resign match</button><small>Creator plays Saffron (White). Friend plays Emerald (Black). Rooms expire after 12 hours; no permanent match history. Keep this browser’s data to retain your seat.</small></div>`;
 document.body.append(panel);const $=s=>panel.querySelector(s);const message=$('#room-message');
 function setBusy(value){for(const b of panel.querySelectorAll('button:not(.room-close)'))b.disabled=value;}
 function link(){const u=new URL(location.href);u.hash=new URLSearchParams({room:active.room,invite:active.invite}).toString();return u.href;}
 function render(){
  const incoming=invite(),stored=read();
  $('#room-create').hidden=!!active;$('#room-join').hidden=!!active||!incoming;$('#room-resume').hidden=!!active||!stored;
  $('#room-share').hidden=!active;$('#room-back').hidden=!active;$('#room-resign').hidden=!active||!lastState||lastState.status!=='playing';
  if(active){$('#room-link').value=link();message.textContent=!connected?'Reconnecting…':lastState.status==='waiting'?'Your room is ready. Share the link to invite your friend.':lastState.status==='playing'?'Friend joined. Your seat: '+(lastState.side==='w'?'Saffron / White':'Emerald / Black'):lastState.status.replaceAll('_',' ');}
  else message.textContent=incoming?'An invitation is ready. Tap Join your friend.':'Create a room, then send the invite link.';
 }
 $('.room-close').onclick=()=>{if(!active)stop();panel.hidden=true;};$('#room-back').onclick=()=>{panel.hidden=true;};
 $('#room-create').onclick=()=>enter('create',{room:random(16),token:random(32),invite:random(32)});
 $('#room-join').onclick=()=>{const i=invite();if(!i)return;const saved=read(i.room);enter('join',saved?.room===i.room?saved:{...i,token:random(32)});};
 $('#room-resume').onclick=()=>{const saved=read();if(saved)enter('join',saved);};
 $('#room-copy').onclick=async()=>{try{await navigator.clipboard.writeText(link());message.textContent='Invite copied. Send it to your friend.';}catch{$('#room-link').focus();$('#room-link').select();message.textContent='Select and copy the invite link above.';}};
 $('#room-resign').onclick=()=>{if(confirm('Resign this match? Your friend will win.')){bridge.command('resign');panel.hidden=true;}};
 const bridge=window.shatranjOnline={
  open(){render();panel.hidden=false;},hasInvite(){return !!invite();},stop,
  poll(){return JSON.stringify(events.shift()||null);},
  submit(move,revision){if(!active||working||pending||!connected)return false;pending={action:'move',body:{move,revision,request:random(16)}};sync();return true;},
  command(action){if(!active||pending)return false;pending={action,body:{}};sync();return true;}
 };
 window.addEventListener('online',sync);document.addEventListener('visibilitychange',()=>{if(!document.hidden)sync();});
})();
