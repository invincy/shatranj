(() => {
 // A lost GPU context needs an explicit recovery action, never a reload loop.
 const canvas=document.getElementById('canvas');if(!canvas)return;
 let panel;
 canvas.addEventListener('webglcontextlost',event=>{
  event.preventDefault();
  if(panel)return;
  panel=document.createElement('section');panel.id='graphics-recovery';panel.setAttribute('role','alertdialog');panel.setAttribute('aria-label','Graphics interrupted');
  panel.style.cssText='position:fixed;inset:0;z-index:1400;display:grid;place-items:center;background:#071712ed;color:#f5e9cb;padding:24px;font:16px/1.5 system-ui';
  panel.innerHTML='<div style="max-width:420px"><h2 style="color:#edcb82">The 3D view was interrupted</h2><p id="graphics-recovery-message"></p><button style="min-height:48px;padding:12px 24px;background:#765520;color:white;border:1px solid #d2b26e;border-radius:6px;font:600 16px system-ui">Reload and resume</button><p style="font-size:13px">If graphics still cannot start, close floating videos and other 3D apps, then reopen Shatranj. Reinstalling is not required.</p></div>';
  let match=false;try{match=!!sessionStorage.getItem('shatranj-active-room');}catch{}
  panel.querySelector('#graphics-recovery-message').textContent=match?'Your accepted moves and room seat are saved. Reload to reconnect to this match.':'Reload the battlefield when you are ready. Your Academy progress stays saved.';
  panel.querySelector('button').addEventListener('click',()=>location.reload());
  document.body.append(panel);
 });
})();
