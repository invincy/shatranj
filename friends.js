(() => {
 const endpoint='https://asia-south1-life-by-adichimp.cloudfunctions.net/shatranjPlayers';
 const root=document.querySelector('#room-friends');if(!root)return;
 root.innerHTML=`<div class="friend-heading"><h3>Friends (beta)</h3><span id="friend-account"></span></div><p id="friend-notice" role="status" aria-live="polite">Restoring sign-in…</p><div id="friend-signin"><p>Sign in once, choose a username, then invite friends directly.</p><button id="friend-login">Continue with Google</button></div><form id="friend-username" hidden><label for="friend-handle">Choose your chess username</label><div class="friend-input-row"><input id="friend-handle" minlength="3" maxlength="20" pattern="[A-Za-z][A-Za-z0-9_]{2,19}" placeholder="Your username" autocomplete="off" autocapitalize="none" autocorrect="off" spellcheck="false" required><button type="submit">Save</button></div><small>3–20 letters, numbers or underscores. This username stays with your account.</small></form><div id="friend-ready" hidden><form id="friend-add"><label for="friend-search">Add by username</label><div class="friend-input-row"><input id="friend-search" maxlength="20" placeholder="Friend’s username" autocomplete="off" autocapitalize="none" autocorrect="off" spellcheck="false" required><button type="submit">Add</button></div></form><div id="friend-requests"></div><div id="friend-invites"></div><div id="friend-list"></div></div><div class="friend-account-actions"><button id="friend-refresh" hidden>Refresh</button><button id="friend-logout" hidden>Sign out</button></div>`;
 const $=s=>root.querySelector(s);let auth,user=null,state=null,epoch=0,mutation=false,timer=null,loading=false,disposed=false,connected=false,operation=null,waitingFor="",joining=false,resumeRequested=false;
 const storageKey=uid=>'shatranj-account-room:'+uid;
 const resume=()=>{try{return user?sessionStorage.getItem(storageKey(user.uid)):null;}catch{return null;}};
 const notice=(text,error=false)=>{$('#friend-notice').textContent=text;$('#friend-notice').classList.toggle('friend-error',error);};
 function busy(value){mutation=value;for(const button of root.querySelectorAll('button'))button.disabled=value;}
 function row(name,description,actions){const item=document.createElement('div');item.className='friend-row';const icon=document.createElement('span');icon.className='friend-avatar';icon.textContent=name.slice(0,1).toUpperCase();icon.setAttribute('aria-hidden','true');const info=document.createElement('div');info.className='friend-person';const title=document.createElement('strong');title.textContent='@'+name;const status=document.createElement('small');status.textContent=description;info.append(title,status);const buttons=document.createElement('div');buttons.className='friend-row-actions';for(const [label,call] of actions){const button=document.createElement('button');button.textContent=label;button.setAttribute('aria-label',label+' '+name);button.onclick=call;button.disabled=mutation;buttons.append(button);}item.append(icon,info,buttons);return item;}
 function render(){
  $('#friend-signin').hidden=!!user;$('#friend-username').hidden=!user||!!state?.profile;$('#friend-ready').hidden=!user||!state?.profile;$('#friend-logout').hidden=!user;$('#friend-refresh').hidden=!user;
  $('#friend-account').textContent=state?.profile?'@'+state.profile.username:'';
  for(const id of ['#friend-list','#friend-requests','#friend-invites'])$(id).replaceChildren();
  if(!state?.profile)return;
  for(const request of state.requests){const actions=request.direction==='received'?[['Accept',()=>act('acceptFriend',{username:request.username})],['Decline',()=>act('declineFriend',{username:request.username})]]:[['Cancel',()=>act('declineFriend',{username:request.username})]];$('#friend-requests').append(row(request.username,request.direction==='received'?'Friend request':'Request sent',actions));}
  for(const invitation of state.invitations){let actions;
   if(invitation.status==='accepted')actions=[['Play',()=>join(invitation)],['Dismiss',()=>act('dismissInvite',{id:invitation.id})]];
   else if(invitation.direction==='received')actions=[['Join',()=>act('acceptInvite',{id:invitation.id},true)],['Decline',()=>act('declineInvite',{id:invitation.id})]];
   else actions=[['Cancel',()=>act('declineInvite',{id:invitation.id})]];
   $('#friend-invites').append(row(invitation.username,invitation.status==='accepted'?'Saved match':invitation.direction==='received'?'Invites you to play':'Waiting for acceptance',actions));
  }
  if(!state.friends.length){const empty=document.createElement('p');empty.className='friend-empty';empty.textContent='Add your first friend above.';$('#friend-list').append(empty);}
  for(const name of state.friends)$('#friend-list').append(row(name,'Friend',[['Invite',()=>act('invite',{username:name,request:random(16)})],['Remove',()=>act('removeFriend',{username:name})]]));
 }
 const random=n=>Array.from(crypto.getRandomValues(new Uint8Array(n)),b=>b.toString(16).padStart(2,'0')).join('');
 async function request(body,id=epoch){
  const current=user;if(!current)throw Error('Sign in to use friends.');const token=await auth.token(current);
  if(id!==epoch||current!==user)throw Error('Account changed.');
  const controller=new AbortController(),timeout=setTimeout(()=>controller.abort(),20000);
  try{const response=await fetch(endpoint,{method:'POST',headers:{'Content-Type':'application/json',Authorization:'Bearer '+token},cache:'no-store',signal:controller.signal,body:JSON.stringify(body)});const data=await response.json().catch(()=>({error:'Friends are temporarily unavailable.'}));if(!response.ok)throw Object.assign(Error(data.error||'Could not connect to friends.'),{status:response.status});if(id!==epoch||current!==user)throw Error('Account changed.');return data;}
  finally{clearTimeout(timeout);}
 }
 function schedule(){clearTimeout(timer);if(user&&!disposed&&!document.hidden)timer=setTimeout(refresh,document.querySelector('#online-room-panel').hidden?30000:10000);}
 async function refresh(){if(!user||loading||mutation){schedule();return;}const id=epoch;loading=true;try{const next=await request({action:'state'},id);if(id!==epoch)return;state=next;connected=true;notice(state.profile?'':'Choose a username to start.');render();if(resumeRequested&&resume()&&!window.shatranjOnline.activeRoom()){resumeRequested=false;const saved=state.invitations.find(v=>v.status==='accepted'&&v.credentials?.room===resume());if(saved)await join(saved);}if(waitingFor&&!document.querySelector('#online-room-panel').hidden){const accepted=state.invitations.find(v=>v.id===waitingFor&&v.status==='accepted');if(accepted){waitingFor='';await join(accepted);}}}catch(error){if(id===epoch){connected=false;notice(error.name==='AbortError'?'Connection timed out. Tap Refresh to retry.':error.message,true);}}finally{if(id===epoch){loading=false;schedule();}}}
 async function act(action,body={},start=false){
  if(mutation)return;if(action==='invite'&&window.shatranjOnline.isPlaying())return notice('Finish your current match before inviting another friend.',true);if(!user)return notice('Sign in to use friends.',true);
  const id=epoch;operation={action,...body};busy(true);notice(action==='invite'?'Sending invite…':'Saving…');
  try{state=await request(operation,id);if(id!==epoch)return;connected=true;operation=null;if(action==='invite')waitingFor=state.invitations.find(v=>v.username===body.username.trim().toLowerCase()&&v.direction==='sent'&&v.status==='pending')?.id||'';notice(action==='invite'?'Invitation sent. Your friend can join from their Friends list.':'');render();if(start){const invitation=state.invitations.find(v=>v.id===body.id);if(invitation)await join(invitation);} }
  catch(error){if(id===epoch)notice(error.name==='AbortError'?'Could not confirm the change. Tap Refresh to check before retrying.':error.message,true);}
  finally{if(id===epoch){busy(false);schedule();}}
 }
 async function join(invitation){if(joining||invitation.status!=='accepted'||!invitation.credentials||!user)return;const id=epoch;const current=user;if(window.shatranjOnline.isPlaying()&&window.shatranjOnline.activeRoom()!==invitation.credentials.room)return notice('Finish your current match before opening another.',true);joining=true;notice('Opening match…');const ok=await window.shatranjOnline.enterAccount(invitation.credentials,current.uid);if(id!==epoch)return;joining=false;if(ok){try{sessionStorage.setItem(storageKey(current.uid),invitation.credentials.room);}catch{}}else notice('Could not open the match. Tap Play to retry.',true);}
 function onOpen(){resumeRequested=!!resume()&&!window.shatranjOnline.activeRoom();refresh();}
 function attach(){if(auth||!window.shatranjAuth)return;auth=window.shatranjAuth;auth.observe(next=>{
  const old=user?.uid;epoch++;clearTimeout(timer);user=next;state=null;loading=false;mutation=false;operation=null;waitingFor="";joining=false;resumeRequested=false;connected=false;busy(false);
  if(old&&old!==next?.uid&&window.shatranjOnline.activeAccount()===old)window.shatranjOnline.stop();
  render();if(user){notice('Connecting to friends…');refresh();}else notice('Sign in to save friends across devices.');
 });}
 $('#friend-login').onclick=async()=>{if(!auth)return notice('Sign-in is loading. Please try again in a moment.',true);try{await auth.signIn();}catch(error){notice(error.code==='auth/popup-closed-by-user'?'Sign-in cancelled.':error.code==='auth/popup-blocked'?'Open Shatranj directly in Chrome and tap Continue with Google again.':'Could not sign in. Check your connection and try again.',true);}};
 $('#friend-logout').onclick=async()=>{if(!auth)return;try{await auth.signOut();}catch{notice('Could not sign out. Please retry.',true);}};
 $('#friend-refresh').onclick=refresh;
 $('#friend-username').onsubmit=event=>{event.preventDefault();act('claim',{username:$('#friend-handle').value});};
 $('#friend-add').onsubmit=event=>{event.preventDefault();act('requestFriend',{username:$('#friend-search').value});};
 window.addEventListener('shatranj-auth-ready',attach);document.addEventListener('visibilitychange',()=>{clearTimeout(timer);if(!document.hidden)refresh();});
 window.shatranjFriends={onOpen,hasResume:()=>!!resume()&&!window.shatranjOnline.activeRoom(),clearResume(uid){try{sessionStorage.removeItem(storageKey(uid));}catch{}},resume(){if(loading){resumeRequested=true;return;}const id=resume(),saved=state?.invitations.find(v=>v.status==='accepted'&&v.credentials?.room===id);if(saved)return join(saved);},getState:()=>({uid:user?.uid||'',connected,username:state?.profile?.username||''})};
 attach();setTimeout(()=>{if(!auth)notice('Sign-in could not load. Check your connection; private room codes are still available.',true);},12000);
})();
