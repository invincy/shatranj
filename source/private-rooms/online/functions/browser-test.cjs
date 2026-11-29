const {test}=require('node:test'),assert=require('node:assert/strict'),vm=require('node:vm'),fs=require('node:fs');
const {apply,view}=require('./rooms.cjs');
function harness(server,storage=new Map(),hash=''){
 const els={};const el=id=>els[id]??=( {hidden:false,textContent:'',value:'',disabled:false,focus(){},select(){}} );
 const panel=el('panel');panel.setAttribute=()=>{};panel.querySelector=el;panel.querySelectorAll=()=>Object.values(els).filter(x=>x!==panel);
 const session=new Map();const tasks=new Map();let n=0,drop=false;
 const ctx={sessionStorage:{getItem:k=>session.get(k),setItem:(k,v)=>session.set(k,v),removeItem:k=>session.delete(k)},crypto:require('node:crypto').webcrypto,URL,URLSearchParams,AbortController,JSON,console,confirm:()=>true,location:{href:'https://invincy.github.io/shatranj/'+hash,hash},navigator:{clipboard:{writeText:async()=>{}}},localStorage:{getItem:k=>storage.get(k),setItem:(k,v)=>storage.set(k,v)},document:{hidden:false,createElement:()=>panel,body:{append(){},classList:{add(){},remove(){}}},addEventListener(){}},setTimeout:(f)=>{tasks.set(++n,f);return n;},clearTimeout:i=>tasks.delete(i)};
 ctx.window={addEventListener(){}};
 ctx.fetch=async(_,opts)=>{const b=JSON.parse(opts.body);let status=200,data;try{if(b.action==='resolve'){const entry=[...server.entries()].find(([_,r])=>r.code===b.code);if(!entry)throw Object.assign(Error('Code not found'),{code:404});return {ok:true,status:200,json:async()=>({room:entry[0],invite:entry[1].rawInvite})};}const r=apply(b.action,b,server.get(b.room));if(b.action==='create'){r.code='ABC234';r.rawInvite=b.invite;}server.set(b.room,r);data=view(r,b.token);}catch(e){status=e.code;data={error:e.message};}if(drop&&b.action==='move'){drop=false;throw Error('lost response');}return {ok:status===200,status,json:async()=>data};};
 vm.runInNewContext(fs.readFileSync('../../webapp/online.js','utf8'),ctx);
 return {bridge:ctx.window.shatranjOnline,els,storage,session,tasks,drop:()=>{drop=true;},tick:async()=>{const work=[...tasks.values()];tasks.clear();for(const f of work)f();await new Promise(r=>setImmediate(r));}};
}
test('two independent browser clients, invite, accepted move retry, refresh, cancel',async()=>{
 const server=new Map(),a=harness(server);a.bridge.open();await a.els['#room-create'].onclick();let start=JSON.parse(a.bridge.poll());assert.equal(start.type,'start');assert.equal(a.els.panel.hidden,false);
 const share=a.els['#room-link'].value,hash=new URL(share).hash,b=harness(server,new Map(),hash);b.bridge.open();b.els['#room-join'].onclick();await new Promise(r=>setImmediate(r));assert.equal(JSON.parse(b.bridge.poll()).state.side,'b');
 await a.tick();while(a.bridge.poll()!=='null'){}a.drop();assert(a.bridge.submit('e2e4',0));await new Promise(r=>setImmediate(r));await a.tick();await b.tick();
 const room=[...server.values()][0];assert.deepEqual(room.moves,['e2e4']);
 const refreshed=harness(server,a.storage,hash);refreshed.bridge.open();refreshed.els['#room-join'].onclick();await new Promise(r=>setImmediate(r));assert.equal(JSON.parse(refreshed.bridge.poll()).state.side,'w');
 refreshed.bridge.stop();assert.equal(refreshed.bridge.poll(),'null');assert.equal(refreshed.bridge.submit('e7e5',1),false);
});

test('short code joins the right room, rejects invalid code and recovers saved seat',async()=>{
 const server=new Map(),a=harness(server);await a.els['#room-create'].onclick();assert.equal(a.els['#room-code-value'].textContent,'ABC234');
 const b=harness(server);b.bridge.open();b.els['#room-code-input']={value:'BAD'};await b.els['#room-code-join'].onclick();assert.match(b.els['#room-message'].textContent,/six-character/);
 b.els['#room-code-input'].value='abc 234';await b.els['#room-code-join'].onclick();assert.equal(JSON.parse(b.bridge.poll()).state.side,'b');
 const restored=harness(server,b.storage);restored.session.set('shatranj-active-room',[...server.keys()][0]);assert(restored.bridge.hasInvite());restored.bridge.open();await new Promise(r=>setImmediate(r));assert.equal(JSON.parse(restored.bridge.poll()).state.side,'b');
 restored.bridge.stop();assert.equal(restored.session.size,0);
});
