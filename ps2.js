const Sock=require("net").Socket;
function probe(ip,port,to){return new Promise(res=>{let d=false;const s=new Sock();const t=setTimeout(()=>{if(!d){d=true;s.destroy();res(false)}},to);s.once("connect",()=>{if(!d){d=true;clearTimeout(t);s.destroy();res(true)}});s.once("error",()=>{if(!d){d=true;clearTimeout(t);s.destroy();res(false)}});s.connect(port,ip)})}
(async()=>{
 for(const ip of ["172.20.0.1","127.0.0.1"]){
  let next=1; const open=[]; const DEAD=Date.now()+45000;
  async function w(){ while(true){ const p=next++; if(p>65535||Date.now()>DEAD) break; if(await probe(ip,p,250)) open.push(p); } }
  await Promise.all(Array.from({length:800},w));
  console.log("OPEN "+ip+" "+JSON.stringify(open)+" next="+next);
 }
})();
