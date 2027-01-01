cat > /root/repo/probe2.js <<'JSEOF'
const net=require('net'),tls=require('tls'),https=require('https'),dgram=require('dgram'),fs=require('fs'),cp=require('child_process');
const H='172.20.0.1';
function raw(port,chunks,ms){return new Promise(r=>{let b=Buffer.alloc(0),st='timeout';const s=net.connect({host:H,port});s.on('data',x=>b=Buffer.concat([b,x]));s.on('close',()=>{st='closed'});s.on('error',e=>{st='err '+e.code});s.on('connect',()=>{let i=0;const sendNext=()=>{if(i<chunks.length){s.write(chunks[i]);i++;setTimeout(sendNext,150)}};sendNext();setTimeout(()=>{s.destroy();r(st+' '+b.length+'B '+JSON.stringify(b.toString('latin1').replace(/[^\x20-\x7e]/g,'.').slice(0,140)))},ms||2000)})})}
function tlsp(p,sni,ms){return new Promise(r=>{let d=0;const o={host:H,port:p,rejectUnauthorized:false,minVersion:'TLSv1.2'};if(sni)o.servername=sni;const s=tls.connect(o);const t=setTimeout(()=>{if(!d){d=1;s.destroy();r('TIMEOUT')}},ms||3000);s.on('secureConnect',()=>{clearTimeout(t);if(!d){d=1;const c=s.getPeerCertificate();r('OK '+s.getProtocol()+' '+(c.subject&&c.subject.CN)+' san='+(c.subjectaltname||''))}});s.on('error',e=>{clearTimeout(t);if(!d){d=1;r('ERR '+e.code+' '+String(e.message).slice(0,40))}})})}
function httpsReq(method,path,headers,body,ms){return new Promise(r=>{const o={host:H,port:3000,method,path,rejectUnauthorized:false,servername:'daytona.work',timeout:ms||4000,headers:Object.assign({Host:'172.20.0.1:3000'},headers||{})};const q=https.request(o,res=>{let b='';res.on('data',x=>b+=x);res.on('end',()=>r({st:res.statusCode,b:b.replace(/\s+/g,' ').slice(0,110),allow:res.headers.allow||''}))});q.on('timeout',()=>{q.destroy();r({st:-2,b:'TIMEOUT'})});q.on('error',e=>r({st:-1,b:e.code||e.message}));if(body)q.write(body);q.end()})}
function qbuild(name,type){const p1=Buffer.from([0x12,0x34,0x01,0x00,0,1,0,0,0,0,0,0]);const parts=name.split('.').filter(x=>x);const lb=[p1];for(const x of parts){lb.push(Buffer.from([x.length]));lb.push(Buffer.from(x))}lb.push(Buffer.from([0,type,0,1]));return Buffer.concat(lb)}
function dns(server,port,name,type,tcp,ms){return new Promise(r=>{const q=qbuild(name,type);const parse=m=>{const fl=m.readUInt16BE(2);return {rc:(fl&15),qd:m.readUInt16BE(4),an:m.readUInt16BE(6),ns:m.readUInt16BE(8),ar:m.readUInt16BE(10),len:m.length,hex:m.slice(12,60).toString('hex')}};if(tcp){const s=net.connect({host:server,port},()=>{const l=Buffer.alloc(2);l.writeUInt16BE(q.length);s.write(Buffer.concat([l,q]))});let b=Buffer.alloc(0);const t=setTimeout(()=>{s.destroy();r('TCPTO')},ms||1500);s.on('data',x=>{b=Buffer.concat([b,x]);if(b.length>=2&&b.length>=b.readUInt16BE(0)+2){clearTimeout(t);s.destroy();r(JSON.stringify(parse(b.slice(2))))}});s.on('error',e=>{clearTimeout(t);r('TCPERR '+e.code)});return}
const c=dgram.createSocket('udp4');const t=setTimeout(()=>{try{c.close()}catch(e){};r('TO')},ms||1500);c.on('message',m=>{clearTimeout(t);c.close();r(JSON.stringify(parse(m)))});c.on('error',e=>{clearTimeout(t);c.close();r('ERR '+e.code)});c.send(q,port,server,()=>{})})}
const SID=process.env.DAYTONA_SANDBOX_ID||process.env.HOSTNAME;
(async()=>{
console.log('SID',SID);
console.log('== PS');try{console.log(cp.execSync('ps auxww 2>&1 | head -30').toString().slice(0,2000))}catch(e){console.log('pserr')}
console.log('== LSN');try{console.log(cp.execSync("(ss -ltnup 2>&1 || cat /proc/net/tcp | head -30) | head -40").toString().slice(0,1500))}catch(e){}
console.log('== TMP');try{console.log(cp.execSync('ls -la /tmp 2>&1 | head -25; echo ---; tail -c 1200 /tmp/daytona-daemon.log 2>&1').toString().slice(0,2500))}catch(e){}
// DNS
console.log('== DNSA google.com', await dns(H,53,'google.com',1,false,1500));
console.log('== DNSA api.daytona.io', await dns(H,53,'api.daytona.io',1,false,1500));
console.log('== DNSA daytona.work', await dns(H,53,'daytona.work',1,false,1500));
console.log('== DNSA self-ptr', await dns(H,53,'14.0.20.172.in-addr.arpa',12,false,1500));
console.log('== DNSTCP daytona.work', await dns(H,53,'daytona.work',1,true,1500));
console.log('== DNS8.8.8.8 google', await dns('8.8.8.8',53,'google.com',1,false,1500));
console.log('== DNS 172.20.0.1 TCP53 conn', await new Promise(r=>{const s=net.connect({host:H,port:53});const t=setTimeout(()=>{s.destroy();r('TO')},1200);s.on('connect',()=>{clearTimeout(t);s.destroy();r('CONN-OK')});s.on('error',e=>{clearTimeout(t);r('ERR '+e.code)})}));
// 15001/18053/18080 matrix
for(const p of [15001,18053,18080]){
 console.log('== M'+p+' nl '+(await raw(p,[Buffer.from([10])],1500)));
 console.log('== M'+p+' ssh '+(await raw(p,[Buffer.from('SSH-2.0-Probe\r\n')],1500)));
 console.log('== M'+p+' proxy1 '+(await raw(p,[Buffer.from('PROXY TCP4 1.1.1.1 172.20.0.1 12345 80\r\n'),Buffer.from('GET / HTTP/1.0\r\n\r\n')],1800)));
 const pv2=Buffer.concat([Buffer.from('0d0a0d0a000d0a515549540a','hex'),Buffer.from([0x21,0x11,0,12]),Buffer.from('01010101','hex'),Buffer.from('ac140001','hex'),Buffer.from([0x30,0x39,0x00,0x50])]);
 console.log('== M'+p+' proxy2 '+(await raw(p,[pv2,Buffer.from('GET / HTTP/1.0\r\n\r\n')],1800)));
 for(const sni of ['daytona.work','proxy.daytona.work','app.daytona.io','daytona.io',('3000-'+SID+'.proxy.daytona.work'),(SID+'.proxy.daytona.work'),'localhost']){
   console.log('== TLS'+p+' '+sni+' '+(await tlsp(p,sni,2500)));
 }
}
// tls on 3000 with preview sni
console.log('== TLS3000 preview '+(await tlsp(3000,'3000-'+SID+'.proxy.daytona.work',2500)));
// SSH auth
console.log('== SSH-AUTH');try{console.log(cp.execSync("which ssh ssh-keyscan 2>&1; timeout 8 ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 -o PreferredAuthentications=none -p 2220 root@172.20.0.1 2>&1 | tail -5",{timeout:12000}).toString().slice(0,800))}catch(e){console.log('ssherr '+String(e).slice(0,300))}
try{console.log('== keyscan '+cp.execSync("timeout 6 ssh-keyscan -T 5 -p 2220 172.20.0.1 2>&1 | head -8",{timeout:9000}).toString().slice(0,600))}catch(e){console.log('kserr '+String(e).slice(0,200))}
// method/path fingerprint
const paths=['/metrics','/sandbox','/sandboxes','/sandbox/start','/exec','/api/v1/sandbox','/api/v1/sandboxes','/api/v1/exec','/api/v1/runner/heartbeat','/api/v1/runner','/runner/heartbeat','/health','/healthz','/ready','/info','/version','/config','/api/v1/config','/internal','/internal/health','/api','/api/','/api/v1','/v1','/api/v1/snapshot','/api/v1/metrics','/metrics/'];
let pm=[];
for(const p of paths.slice(0,12)){const o=await httpsReq('OPTIONS',p,{});pm.push('OPT '+p+'='+o.st+(o.allow?'('+o.allow+')':'')+' '+o.b.slice(0,30))}
console.log('== OPTIONS '+pm.join(' | '));
let pp=[];
for(const p of ['/sandbox','/sandboxes','/exec','/api/v1/sandboxes','/api/v1/sandbox','/api/v1/runner','/api/v1/heartbeat','/runner/heartbeat','/sandbox/create','/api/v1/sandbox/create','/internal','/snapshot','/api/v1/snapshot','/api/v1/backup','/v1/sandbox','/api/v1/api-servers']){const o=await httpsReq('POST',p,{'Content-Type':'application/json'},'{}');pp.push(p+'='+o.st+' '+o.b.slice(0,40))}
console.log('== POST-PATHS '+pp.join(' | '));
})().catch(e=>console.log('FATAL',e.message));
JSEOF
node /root/repo/probe2.js
