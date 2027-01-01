const net=require('net'); const fs=require('fs');
function probe(ip,port,to){return new Promise(res=>{let d=false;const s=new net.Socket();const t=setTimeout(()=>{if(!d){d=true;s.destroy();res(false)}},to);s.once('connect',()=>{if(!d){d=true;clearTimeout(t);s.destroy();res(true)}});s.once('error',()=>{if(!d){d=true;clearTimeout(t);s.destroy();res(false)}});s.connect(port,ip)})}
function ipOf(i){return '172.20.'+((i>>8)&255)+'.'+(i&255)}
const PORTS=[2280,22222,22220,33333,22,80,443,3000,8080,5000,18789,2375,2376,9000,9229,8022];
(async()=>{
 const log=[];
 const foundA=[]; let next=0;
 async function wA(){ while(true){ const i=next++; if(i>=256) break; const ip=ipOf(i); const hits=[]; await Promise.all(PORTS.map(async p=>{ if(await probe(ip,p,300)) hits.push(p)})); if(hits.length) foundA.push(ip+':'+hits.join(',')); } }
 await Promise.all(Array.from({length:32},wA));
 log.push('PHASE_A_24: '+JSON.stringify(foundA));
 const foundB=[]; let j=0; const DEAD=Date.now()+80000;
 async function wB(){ while(true){ const i=j++; if(i>=65536) break; if(Date.now()>DEAD) break; const ip=ipOf(i); const r=await Promise.all([probe(ip,2280,350),probe(ip,22222,350)]); if(r[0]||r[1]) foundB.push(ip+(r[0]?'+2280':'')+(r[1]?'+22222':'')); } }
 await Promise.all(Array.from({length:600},wB));
 log.push('PHASE_B_16: '+JSON.stringify(foundB));
 log.push('DONE_AT '+new Date().toISOString()+' scanned_upto '+j);
 fs.writeFileSync('SCAN1.txt', log.join('\n')+'\n');
 console.log(log.join('\n'));
})();
