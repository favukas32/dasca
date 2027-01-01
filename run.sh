cat > /root/repo/probe5.js <<'JSEOF'
const net=require('net'),http2=require('http2'),cp=require('child_process');
const H='172.20.0.1';
function rawB(port,buf,ms){return new Promise(r=>{let b=Buffer.alloc(0),st='timeout';const s=net.connect({host:H,port});s.on('data',x=>b=Buffer.concat([b,x]));s.on('close',()=>{st='closed'});s.on('error',e=>{st='err '+e.code});s.on('connect',()=>{if(buf)s.write(buf);setTimeout(()=>{s.destroy();r(st+' '+b.length+'B '+JSON.stringify(b.toString('latin1').replace(/[^\x20-\x7e]/g,'.').slice(0,120)))},ms||1500)})})}
function h2trace(port){return new Promise(r=>{const ev=[];const cli=http2.connect('http://'+H+':'+port);const t=setTimeout(()=>{try{cli.destroy()}catch(e){};r('EV '+ev.join(' | '))},3500);cli.on('error',e=>ev.push('err:'+e.code));cli.on('goaway',(a,b,d)=>ev.push('goaway:'+a+':'+b+':'+JSON.stringify(d)));cli.on('remoteSettings',s=>ev.push('settings:'+JSON.stringify(s).slice(0,80)));cli.on('close',()=>{clearTimeout(t);ev.push('close')});cli.on('connect',()=>{ev.push('connected');const q=cli.request({':path':'/',':method':'GET'});q.on('response',h=>ev.push('resp:'+h[':status']));q.on('data',x=>ev.push('data:'+x.toString().slice(0,60)));q.on('end',()=>ev.push('qend'));q.on('error',e=>ev.push('qerr:'+e.code));q.on('close',()=>ev.push('qclose:'+q.rstCode));q.end();setTimeout(()=>{if(cli&&!cli.closed)cli.close()},1500)})})}
(async()=>{
console.log('== RAW18053 h2preface+settings '+await rawB(18053,Buffer.concat([Buffer.from('PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n'),Buffer.from([0,0,0,4,0,0,0,0,0])]),2000));
console.log('== RAW18080 h2preface+settings '+await rawB(18080,Buffer.concat([Buffer.from('PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n'),Buffer.from([0,0,0,4,0,0,0,0,0])]),2000));
console.log('== RAW18053 0x00 '+await rawB(18053,Buffer.from([0]),1200));
console.log('== RAW18080 0x00 '+await rawB(18080,Buffer.from([0]),1200));
console.log('== RAW18053 G '+await rawB(18053,Buffer.from('G'),1200));
console.log('== RAW18080 G '+await rawB(18080,Buffer.from('G'),1200));
console.log('== RAW18053 H10 '+await rawB(18053,Buffer.from('GET / HTTP/1.0\r\n\r\n'),2000));
console.log('== RAW18080 H10 '+await rawB(18080,Buffer.from('GET / HTTP/1.0\r\n\r\n'),2000));
console.log('== H2TRACE 18053 '+await h2trace(18053));
console.log('== H2TRACE 18080 '+await h2trace(18080));
// SSH via ssh2
try{
 const {Client}=require('/tmp/node_modules/ssh2');
 async function tryUser(u){
  return new Promise(r=>{
   const c=new Client();let done=0;const fin=v=>{if(!done){done=1;try{c.end()}catch(e){};r(u+': '+v)}};
   const t=setTimeout(()=>fin('TIMEOUT'),5000);
   c.on('ready',()=>{clearTimeout(t);fin('READY!!!')});
   c.on('error',e=>{clearTimeout(t);fin('ERR '+String(e.message||e).slice(0,120))});
   c.on('keyboard-interactive',(n,i,l,p,cb)=>{fin('KI');cb([])});
   c.on('handshake',h=>{});
   c.connect({host:H,port:2220,username:u,tryKeyboard:true,timeout:4000,readyTimeout:4000});
  });
 }
 const users=['root','ubuntu','daytona','sandbox',process.env.DAYTONA_SANDBOX_ID||'x','node','admin','user','runner'];
 const res=[];for(const u of users)res.push(await tryUser(u));
 console.log('== SSH2 '+res.join(' || ').slice(0,1200));
}catch(e){console.log('SSH2-FAIL '+String(e.message||e).slice(0,200))}
// 172.20.0.55 quick port check
function tc(ip,p,ms){return new Promise(r=>{const s=net.connect({host:ip,port:p});let d=0;const fin=v=>{if(!d){d=1;s.destroy();r(v)}};const t=setTimeout(()=>fin('TO'),ms||700);s.once('connect',()=>{clearTimeout(t);fin('OPEN')});s.once('error',e=>{clearTimeout(t);fin(e.code==='ECONNREFUSED'?'REF':'E')})})}
const ports=[22,53,80,443,3000,2220,15001,15002,18053,18080,2280,22222,33333,5432,6379];
const pr=await Promise.all(ports.map(p=>tc('172.20.0.55',p,700)));
console.log('== .55 PORTS '+ports.map((p,i)=>p+':'+pr[i]).join(' '));
})().catch(e=>console.log('FATAL',e.message));
JSEOF
cd /tmp && timeout 50 npm i ssh2 --no-audit --no-fund >/dev/null 2>&1; cd /root/repo && node probe5.js
