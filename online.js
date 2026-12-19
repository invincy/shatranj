(() => {
 const ENDPOINT='https://asia-south1-life-by-adichimp.cloudfunctions.net/shatranjRooms';
 const resumeKey='shatranj-active-room';
 const resume=()=>{try{return sessionStorage.getItem(resumeKey);}catch{return null;}};
 const remember=id=>{try{if(id)sessionStorage.setItem(resumeKey,id);else sessionStorage.removeItem(resumeKey);}catch{}};
 const key='shatranj-private-room-v1';let active=null,events=[],timer=null,working=false,generation=0,pending=null,lastState=null,connected=false,joiningAccount="";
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
 function stop(){joiningAccount="";if(active?.accountUid)window.shatranjFriends?.clearResume(active.accountUid);remember(null);document.body.classList.remove("private-match");generation++;clearTimeout(timer);active=null;working=false;pending=null;connected=false;lastState=null;events=[];}
 async function enter(action,credentials,accountUid=""){
  stop();joiningAccount=accountUid;const id=generation;message.textContent='Connecting…';setBusy(true);
  try{if(!accountUid)save(credentials);let state=await request(action,credentials);if(id!==generation)return;if(!state.code){state=await request('code',credentials);if(id!==generation)return;}active={...credentials,accountUid};joiningAccount="";if(!accountUid)remember(credentials.room);document.body.classList.add('private-match');publish(state,'start');schedule();panel.hidden=action!=='create';return true;}
  catch(e){if(id===generation)message.textContent=e.message;return false;}
  finally{if(id===generation)joiningAccount="";setBusy(false);}
 }
 const panel=document.createElement('section');panel.id='online-room-panel';panel.hidden=true;panel.setAttribute('role','dialog');panel.setAttribute('aria-label','Private chess room');
 panel.innerHTML=`<div class="room-card"><button class="room-close" aria-label="Close">×</button><h2>Play with friends</h2><section id="room-friends" aria-label="Saved friends"></section><details id="room-code-options"><summary>Or use a private room code</summary><p>Create a room or enter your friend’s code.</p><p id="room-message" role="status"></p><button id="room-create">Create private room</button><button id="room-join" hidden>Join your friend</button><div id="room-code-entry"><label for="room-code-input">Have a room code?</label><input id="room-code-input" placeholder="ABC234" maxlength="8" autocomplete="off" autocapitalize="characters" spellcheck="false"><button id="room-code-join">Join with code</button></div><button id="room-resume" hidden>Reconnect to your room</button><div id="room-share" hidden><div id="room-code-share"><span>Your room code</span><strong id="room-code-value"></strong><button id="room-code-copy">Copy code</button><small>Your friend opens Shatranj → Play → Play with a friend and enters this code.</small></div><details><summary>Or share an invite link</summary><label for="room-link">Send this link to your friend</label><input id="room-link" readonly><button id="room-copy">Copy invite link</button></details></div><small>Creator plays Saffron (White). Friend plays Royal Blue (Black). Rooms expire after 12 hours; no permanent match history. Keep this browser’s data to retain your seat.</small></details><button id="room-back" hidden>Return to battlefield</button><button id="room-resign" hidden>Resign match</button><small>Your username and friends stay saved with your account. Matches expire after 12 hours.</small></div>`;
 document.body.append(panel);const $=s=>panel.querySelector(s);const message=$('#room-message');
 function setBusy(value){for(const b of panel.querySelectorAll('button:not(.room-close)'))b.disabled=value;}
 function link(){const u=new URL(location.href);u.hash=new URLSearchParams({room:active.room,invite:active.invite}).toString();return u.href;}
 function render(){
  const incoming=invite(),stored=read();if(incoming)$('#room-code-options').open=true;
  $('#room-create').hidden=!!active;$('#room-join').hidden=!!active||!incoming;$('#room-resume').hidden=!!active||!stored;
  $('#room-code-entry').hidden=!!active;$('#room-share').hidden=!active||!!active.accountUid;$('#room-code-share').hidden=!lastState?.code;$('#room-code-value').textContent=lastState?.code||'';$('#room-back').hidden=!active;$('#room-resign').hidden=!active||!lastState||lastState.status!=='playing';
  if(active){$('#room-code-options').open=!active.accountUid;$('#room-link').value=link();message.textContent=!connected?'Reconnecting…':lastState.status==='waiting'?'Your room is ready. Tell your friend the code below.':lastState.status==='playing'?'Friend joined. Your seat: '+(lastState.side==='w'?'Saffron / White':'Royal Blue / Black'):lastState.status.replaceAll('_',' ');}
  else message.textContent=incoming?'An invitation is ready. Tap Join your friend.':'Create a room or enter your friend’s code.';
 }
 $('.room-close').onclick=()=>{if(!active)stop();panel.hidden=true;};$('#room-back').onclick=()=>{panel.hidden=true;};
 $('#room-create').onclick=()=>enter('create',{room:random(16),token:random(32),invite:random(32)});
 $('#room-join').onclick=()=>{const i=invite();if(!i)return;const saved=read(i.room);enter('join',saved?.room===i.room?saved:{...i,token:random(32)});};
 $('#room-resume').onclick=()=>{const saved=read();if(saved)enter('join',saved);};
 $('#room-code-join').onclick=async()=>{
  const code=$('#room-code-input').value.toUpperCase().replace(/[\s-]/g,'');
  if(!/^[A-HJ-NP-Z2-9]{6}$/.test(code)){message.textContent='Enter the six-character code shown on your friend’s screen.';return;}
  const id=generation;setBusy(true);message.textContent='Finding room…';
  try{const i=await request('resolve',{}, {code});if(id!==generation)return;const saved=read(i.room);await enter('join',saved||{...i,token:random(32)});}catch(e){if(id===generation)message.textContent=e.message;}finally{setBusy(false);}
 };
 $('#room-code-copy').onclick=async()=>{try{await navigator.clipboard.writeText(lastState.code);message.textContent='Code copied. You can also simply read it to your friend.';}catch{message.textContent='Room code: '+lastState.code;}};
 $('#room-copy').onclick=async()=>{try{await navigator.clipboard.writeText(link());message.textContent='Invite copied. Send it to your friend.';}catch{$('#room-link').focus();$('#room-link').select();message.textContent='Select and copy the invite link above.';}};
 $('#room-resign').onclick=()=>{if(confirm('Resign this match? Your friend will win.')){bridge.command('resign');panel.hidden=true;}};
 const bridge=window.shatranjOnline={
  open(){render();panel.hidden=false;window.shatranjFriends?.onOpen();if(window.shatranjFriends?.hasResume())window.shatranjFriends.resume();else{const saved=read(resume());if(resume()&&saved&&!active)enter('join',saved);}},hasInvite(){return !!invite()||!!resume()||!!window.shatranjFriends?.hasResume();},enterAccount:(credentials,uid)=>enter("join",credentials,uid),activeAccount:()=>active?.accountUid||joiningAccount||"",activeRoom:()=>active?.room||"",isPlaying:()=>!!active&&lastState?.status==="playing",stop,
  poll(){return JSON.stringify(events.shift()||null);},
  submit(move,revision){if(!active||working||pending||!connected)return false;pending={action:'move',body:{move,revision,request:random(16)}};sync();return true;},
  command(action){if(!active||pending)return false;pending={action,body:{}};sync();return true;}
 };
 window.addEventListener('online',sync);document.addEventListener('visibilitychange',()=>{if(!document.hidden)sync();});
})();
