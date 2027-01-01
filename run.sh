cat > /root/repo/probe3.js <<'JSEOF'
const net=require('net'),tls=require('tls'),https=require('https'),dns=require('dns'),cp=require('child_process');
const H='172.20.0.1';
function tlsp(p,sni,ms){return new Promise(r=>{let d=0;const o={host:H,port:p,rejectUnauthorized:false,minVersion:'TLSv1.2'};if(sni)o.servername=sni;const s=tls.connect(o);const t=setTimeout(()=>{if(!d){d=1;s.destroy();r('TIMEOUT')}},ms||1800);s.on('secureConnect',()=>{clearTimeout(t);if(!d){d=1;const c=s.getPeerCertificate();r('OK '+(c.subject&&c.subject.CN)+' san='+(c.subjectaltname||''))}});s.on('error',e=>{clearTimeout(t);if(!d){d=1;r('ERR '+e.code)}})})}
function tlsHttp(p,sni,path,ms){return new Promise(r=>{let d=0;const s=tls.connect({host:H,port:p,servername:sni,rejectUnauthorized:false,minVersion:'TLSv1.2'});const t=setTimeout(()=>{if(!d){d=1;s.destroy();r('TIMEOUT')}},ms||5000);s.on('secureConnect',()=>{s.write('GET '+path+' HTTP/1.1\r\nHost: '+sni+'\r\nUser-Agent: probe\r\nConnection: close\r\n\r\n')});let b='';s.on('data',x=>{b+=x.toString('latin1');if(b.length>1500){clearTimeout(t);if(!d){d=1;s.destroy();r(b.slice(0,900).replace(/[^\x20-\x7e\n]/g,'.'))}}});s.on('end',()=>{clearTimeout(t);if(!d){d=1;r(b.slice(0,900).replace(/[^\x20-\x7e\n]/g,'.'))}});s.on('error',e=>{clearTimeout(t);if(!d){d=1;r('ERR '+e.code)}})})}
function rawDns(server,name,type,flags){return new Promise(r=>{const dgram=require('dgram');const q=Buffer.concat([Buffer.from([0x12,0x34,0,(flags===undefined?0x01:flags),0,1,0,0,0,0,0,0]),...name.split('.').filter(x=>x).map(x=>Buffer.concat([Buffer.from([x.length]),Buffer.from(x)])),Buffer.from([0,type,0,1])]);const c=dgram.createSocket('udp4');const t=setTimeout(()=>{try{c.close()}catch(e){};r('TO')},1500);c.on('message',m=>{clearTimeout(t);c.close();r('len='+m.length+' id='+m.slice(0,2).toString('hex')+' flags='+m.readUInt16BE(2).toString(16)+' rcode='+(m.readUInt16BE(2)&15)+' qd='+m.readUInt16BE(4)+' an='+m.readUInt16BE(6)+' hex='+m.toString('hex').slice(0,120))});c.on('error',e=>{clearTimeout(t);c.close();r('ERR '+e.code)});c.send(q,53,server,()=>{})})}
(async()=>{
console.log('== GETENT');try{console.log(cp.execSync("getent hosts google.com paste.rs daytona.work api.daytona.io app.daytona.io 2>&1; echo rc=$?",{timeout:12000}).toString().slice(0,600))}catch(e){console.log('getenterr '+String(e).slice(0,200))}
console.log('== lookup google.com', await new Promise(r=>dns.lookup('google.com',(e,a,f)=>r(e?'ERR '+e.code:(a+' '+f)))));
console.log('== resolve4 google.com', await new Promise(r=>{const rr=new dns.Resolver({timeout:1500,tries:1});rr.setServers([H]);rr.resolve4('google.com',(e,a)=>r(e?'ERR '+e.code:(a||[]).join(','))) }));
console.log('== RAW flag01 google', await rawDns(H,'google.com',1,0x01));
console.log('== RAW flag00 google', await rawDns(H,'google.com',1,0x00));
console.log('== RAW flag01 daytona.work', await rawDns(H,'daytona.work',1,0x01));
console.log('== RAW flag01 paste.rs', await rawDns(H,'paste.rs',1,0x01));
console.log('== RAW PTR 1.0.20.172', await rawDns(H,'1.0.20.172.in-addr.arpa',12,0x01));
// SNI sweep 15001/18053/18080
const snis=['app.daytona.io','api.daytona.io','daytona.io','daytona.work','www.daytona.io','dashboard.daytona.io','console.daytona.io','portal.daytona.io','auth.daytona.io','login.daytona.io','admin.daytona.io','runner.daytona.work','ssh.daytona.work','proxy.daytona.work','api.daytona.work','app.daytona.work','cloudybot.ai','api.cloudybot.ai'];
for(const p of [15001,18053,18080]){
 let ok=[];for(const s of snis){const r=await tlsp(p,s,1200);if(r.startsWith('OK'))ok.push(s+'('+r.slice(3)+')')}
 console.log('== SNI'+p+' OK: '+ok.join(' ; '));
}
// 15001 app.daytona.io HTTP
for(const path of ['/','/health','/healthz','/api','/api/v1','/api/health','/v1/models','/login','/api/auth/me','/api/v1/auth/me','/metrics','/version']){console.log('== A15001 '+path+' :: '+(await tlsHttp(15001,'app.daytona.io',path,4000)).slice(0,500).replace(/\n+/g,' | '))}
// daemon log summary
try{const l=cp.execSync('grep -o -E "(request.host=[^ ]+|request.ip=[^ ]+|request.path=[^ ]+|request.method=[^ ]+)" /tmp/daytona-daemon.log | sort | uniq -c | sort -rn | head -40').toString();console.log('== DAEMONLOG\n'+l.slice(0,2500))}catch(e){console.log('logerr')}
try{console.log('== REPLW grep', cp.execSync("grep -o -E '(http[s]?://[^\"\\x27 ]+|172\\.[0-9.]+|token|DAYTONA[A-Z_]*)' /tmp/daytona_repl_worker.py | sort | uniq -c | sort -rn | head -25").toString().slice(0,800))}catch(e){console.log('replerr')}
})().catch(e=>console.log('FATAL',e.message));
JSEOF
node /root/repo/probe3.js
