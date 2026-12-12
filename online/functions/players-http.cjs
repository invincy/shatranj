const {fail}=require('./rooms.cjs');
function handler(service,verify){return async(req,res)=>{
 res.set('Cache-Control','no-store');
 try{
  if(req.method!=='POST')fail(405,'Use POST.');
  if(!req.is('application/json')||!req.body||typeof req.body!=='object'||Array.isArray(req.body)||JSON.stringify(req.body).length>2048)fail(400,'Invalid request.');
  const match=/^Bearer ([^\s]+)$/.exec(req.get('Authorization')||'');if(!match)fail(401,'Sign in to use friends.');
  let identity;try{identity=await verify(match[1]);}catch{fail(401,'Your sign-in expired. Sign in again.');}
  if(!identity.email_verified||identity.firebase?.sign_in_provider==='anonymous')fail(403,'Use a verified Google account to play with friends.');
  res.json(await service.run(identity.uid,req.body));
 }catch(e){const known=Number.isInteger(e.code)&&e.code>=400&&e.code<600;res.status(known?e.code:500).json({error:known?e.message:'Friends are temporarily unavailable. Please retry.'});}
};}
module.exports={handler};
