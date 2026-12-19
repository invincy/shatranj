const assert=require('node:assert/strict');
class MemoryDB{
 constructor(){this.docs=new Map();this.tail=Promise.resolve();}
 collection(name){return {doc:id=>this.ref(name+'/'+id)};}
 ref(key){return {key,get:async()=>this.snap(key)};}
 snap(key){const d=this.docs.get(key);return {exists:!!d,data:()=>d&&structuredClone(d)};}
 async runTransaction(work){const prev=this.tail;let release;this.tail=new Promise(r=>release=r);await prev;try{const pending=[];const result=await work({get:async ref=>{assert.equal(pending.length,0,'Firestore reads precede writes');return this.snap(ref.key);},set:(ref,value)=>pending.push([ref.key,structuredClone(value)])});for(const [key,value] of pending)this.docs.set(key,value);return result;}finally{release();}}
}
module.exports={MemoryDB};
