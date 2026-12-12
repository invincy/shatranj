const {Chess}=require('chess.js');
const {createHash,timingSafeEqual}=require('node:crypto');
const hash=v=>createHash('sha256').update(v).digest('hex');
const equal=(a,b)=>typeof a==='string'&&typeof b==='string'&&a.length===b.length&&timingSafeEqual(Buffer.from(a),Buffer.from(b));
function fail(code,message){throw Object.assign(new Error(message),{code});}
function valid(value,pattern){if(typeof value!=='string'||!pattern.test(value))fail(400,'Invalid request.');return value;}
function replay(moves){const chess=new Chess();const positions=new Map();const count=()=>{const key=chess.fen().split(' ').slice(0,4).join(' ');positions.set(key,(positions.get(key)||0)+1);return positions.get(key);};let repetition=count();for(const u of moves){chess.move({from:u.slice(0,2),to:u.slice(2,4),promotion:u[4]});repetition=count();}return {chess,repetition};}
function result(chess,repetition){if(chess.isCheckmate())return chess.turn()==='w'?'black_wins':'white_wins';if(chess.isStalemate())return 'stalemate';if(chess.isInsufficientMaterial())return 'insufficient';if(repetition>=5)return 'fivefold';if(Number(chess.fen().split(' ')[4])>=150)return 'seventyfive';return '';}
function apply(action,body,room,now=Date.now()){
 const token=valid(body.token,/^[a-f0-9]{64}$/);const key=hash(token);
 if(action==='create'){
  valid(body.invite,/^[a-f0-9]{64}$/);
  if(room){if(equal(room.white,key))return room;fail(409,'Room already exists.');}
  return {white:key,black:'',invite:hash(body.invite),moves:[],status:'waiting',createdAt:now,expiresAt:now+12*3600000,seenWhite:now,seenBlack:0,lastRequest:''};
 }
 if(!room||room.expiresAt<=now)fail(410,'This room has expired. Create a new one.');
 if(action==='join'){
  if(equal(room.white,key)||equal(room.black,key))return room;
  if(!equal(room.invite,hash(valid(body.invite,/^[a-f0-9]{64}$/))))fail(403,'This invite is not valid.');
  if(room.black)fail(409,'This room already has two players.');
  return {...room,black:key,status:'playing',seenBlack:now};
 }
 const side=equal(room.white,key)?'w':equal(room.black,key)?'b':'';
 if(!side)fail(403,'This device does not have a seat in this room.');
 const seen=side==='w'?'seenWhite':'seenBlack';
 if(action==='state')return now-room[seen]>20000?{...room,[seen]:now}:room;
 if(action==='move'&&room.lastRequest===body.request&&room.lastPlayer===side)return room;
 if(room.status!=='playing')fail(409,room.status==='waiting'?'Wait for your friend to join.':'This match has ended.');
 const {chess,repetition}=replay(room.moves);
 if(action==='resign')return {...room,status:side==='w'?'black_wins':'white_wins',reason:'resignation'};
 if(action==='claim'){
  if(chess.turn()!==side)fail(409,'Wait for your turn.');
  if(repetition>=3||Number(chess.fen().split(' ')[4])>=100)return {...room,status:'draw_claimed'};
  fail(409,'A draw cannot be claimed in this position.');
 }
 if(action!=='move')fail(400,'Unknown action.');
 const request=valid(body.request,/^[a-f0-9]{32}$/);
 if(room.lastRequest===request&&room.lastPlayer===side)return room;
 if(!Number.isInteger(body.revision)||body.revision!==room.moves.length)fail(409,'Board changed. Reconnecting to the current position.');
 if(chess.turn()!==side)fail(409,'It is your friend’s turn.');
 if(room.moves.length>=600)fail(409,'Room move limit reached.');
 const uci=valid(body.move,/^[a-h][1-8][a-h][1-8][qrbn]?$/);
 try{chess.move({from:uci.slice(0,2),to:uci.slice(2,4),promotion:uci[4]});}catch{fail(409,'That move is not legal.');}
 const moves=[...room.moves,uci];const next=replay(moves);
 return {...room,moves,status:result(next.chess,next.repetition)||'playing',lastRequest:request,lastPlayer:side,[seen]:now};
}
function view(room,token,now=Date.now()){
 const side=equal(room.white,hash(token))?'w':'b';
 return {code:room.code||'',side,moves:room.moves,revision:room.moves.length,status:room.status,expiresAt:room.expiresAt,joined:!!room.black,friendOnline:now-room[side==='w'?'seenBlack':'seenWhite']<45000,reason:room.reason||''};
}
module.exports={apply,view,hash,fail};
