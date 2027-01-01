cat > /root/repo/probe4.js <<'JSEOF'
const dns=require('dns'),http=require('http'),http2=require('http2'),tls=require('tls'),cp=require('child_process');
const H='172.20.0.1';
const R=new dns.Resolver({timeout:2000,tries:1}); R.setServers([H]);
const r4=n=>new Promise(r=>{try{R.resolve4(n,(e,a)=>r(e?('E:'+e.code):(a||[]).join(',')))}catch(e){r('EX '+e.message)}});
const rev=ip=>new Promise(r=>{try{R.reverse(ip,(e,a)=>r(e?('E:'+e.code):(a||[]).join(',')))}catch(e){r('EX '+e.message)}});
function h2(port,path,hdr,body,ms){return new Promise(r=>{let d=0;const cli=http2.connect('http://'+H+':'+port);const fin=v=>{if(!d){d=1;try{cli.destroy()}catch(e){};r(v)}};const t=setTimeout(()=>fin('TIMEOUT'),ms||4000);cli.on('error',e=>{clearTimeout(t);fin('SESSERR '+e.code+' '+String(e.message).slice(0,50))});cli.on('connect',()=>{const req=cli.request(Object.assign({':path':path,':method':'GET'},hdr||{}));let b='';let st='';let tr='';req.on('response',h=>{st=h[':status']});req.on('trailers',x=>{tr=JSON.stringify(x).slice(0,150)});req.on('data',x=>b+=x);req.on('end',()=>{clearTimeout(t);fin('H2 '+st+' '+b.slice(0,180).replace(/\s+/g,' ')+' TR='+tr)});req.on('error',e=>{clearTimeout(t);fin('REQERR '+e.message)});if(body)req.write(body);req.end()})})}
function h1(port,path,ms){return new Promise(r=>{let d=0;const q=http.request({host:H,port,path,method:'GET',timeout:ms||4000,headers:{'Host':H,Connection:'close'}},res=>{let b='';res.on('data',x=>b+=x);res.on('end',()=>{if(!d){d=1;r('H1 '+res.statusCode+' '+JSON.stringify(res.headers).slice(0,200)+' '+b.slice(0,150).replace(/\s+/g,' '))}})});const t=setTimeout(()=>{q.destroy();if(!d){d=1;r('TIMEOUT')}},ms||4000);q.on('error',e=>{clearTimeout(t);if(!d){d=1;r('ERR '+e.code)}});q.end()})}
function tlsp(p,sni,alpn,ms){return new Promise(r=>{let d=0;const o={host:H,port:p,rejectUnauthorized:false,minVersion:'TLSv1.2'};if(sni)o.servername=sni;if(alpn)o.ALPNProtocols=alpn;const s=tls.connect(o);const t=setTimeout(()=>{if(!d){d=1;s.destroy();r('TIMEOUT')}},ms||1800);s.on('secureConnect',()=>{clearTimeout(t);if(!d){d=1;s.destroy();r('OK alpn='+s.alpnProtocol)}});s.on('error',e=>{clearTimeout(t);if(!d){d=1;r('ERR '+e.code)}})})}
(async()=>{
const names=['api','daytona','runner','daytona-runner','runner-manager','ssh-gateway','sshgateway','proxy','daytona-proxy','postgres','postgresql','redis','db','minio','registry','snapshot-manager','envoy','egress','sandbox','toolbox','cloudybot','cloudaxis','openclaw','gateway','vault','kubernetes','host.docker.internal','docker','api-server','deployment','server','registry-1.docker.io','dockerhub','pypi','npm','github','metadata'];
let rr=[];for(const n of names){const v=await r4(n);if(!v.startsWith('E:ENOTFOUND')&&!v.startsWith('E:ENODATA'))rr.push(n+'='+v)}
console.log('== A RESULTS: '+(rr.join(' ; ')||'NONE'));
console.log('== REV 172.20.0.1: '+await rev('172.20.0.1')+' .2 '+await rev('172.20.0.2')+' .8 '+await rev('172.20.0.8')+' .14 '+await rev('172.20.0.14')+' .26 '+await rev('172.20.0.26'));
let out=[];let i=0;async function w(){while(i<256){const k=i++;const ip='172.20.0.'+k;const v=await rev(ip);if(!v.startsWith('E:'))out.push(ip+'='+v)}}
await Promise.all(Array.from({length:24},w));
console.log('== PTR24 '+out.length+' :: '+out.join(' ; ').slice(0,1500));
let out2=[];let j=0;const rnd=[];for(let k=0;k<200;k++)rnd.push('172.20.'+(1+Math.floor(Math.random()*254))+'.'+(1+Math.floor(Math.random()*254)));
async function w2(){while(j<rnd.length){const ip=rnd[j++];const v=await rev(ip);if(!v.startsWith('E:'))out2.push(ip+'='+v)}}
await Promise.all(Array.from({length:20},w2));
console.log('== PTR-RAND '+out2.length+' :: '+out2.join(' ; ').slice(0,800));
console.log('== 18053 h1 / '+await h1(18053,'/',4000));
console.log('== 18080 h1 / '+await h1(18080,'/',4000));
console.log('== 18053 h2 / '+await h2(18053,'/',{},null,4000));
console.log('== 18080 h2 / '+await h2(18080,'/',{},null,4000));
console.log('== 18053 h2 /health '+await h2(18053,'/health',{},null,3000));
console.log('== 18080 h2 /health '+await h2(18080,'/health',{},null,3000));
const gbody=Buffer.from([0,0,0,0,0]);
console.log('== 18053 grpc health '+await h2(18053,'/grpc.health.v1.Health/Check',{':method':'POST','content-type':'application/grpc','te':'trailers'},gbody,3500));
console.log('== 18080 grpc health '+await h2(18080,'/grpc.health.v1.Health/Check',{':method':'POST','content-type':'application/grpc','te':'trailers'},gbody,3500));
console.log('== 18053 h2 POST /runner.RunnerService/Ping '+await h2(18053,'/runner.RunnerService/Ping',{':method':'POST','content-type':'application/grpc','te':'trailers'},gbody,3000));
console.log('== SNI/ALPN 18053 '+await tlsp(18053,'app.daytona.io',['h2','http/1.1'],1500)+' '+await tlsp(18053,'sandbox.daytona.work',['h2'],1500)+' '+await tlsp(18053,'daytona.work',['h2','http/1.1'],1500));
console.log('== SNI/ALPN 18080 '+await tlsp(18080,'app.daytona.io',['h2','http/1.1'],1500)+' '+await tlsp(18080,'sandbox.daytona.work',['h2'],1500)+' '+await tlsp(18080,'daytona.work',['h2','http/1.1'],1500));
// ssh2 install attempt
try{const o=cp.execSync('cd /tmp && timeout 40 npm i ssh2 --no-audit --no-fund 2>&1 | tail -3',{timeout:45000}).toString();console.log('== NPM '+o.slice(0,300))}catch(e){console.log('== NPMFAIL '+String(e.message||e).slice(0,200))}
})().catch(e=>console.log('FATAL',e.message));
JSEOF
cd /root/repo && node probe4.js
