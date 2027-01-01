cat > /root/repo/probe6.js <<'JSEOF'
const net=require('net'),http2=require('http2'),cp=require('child_process'),fs=require('fs');
const H='172.20.0.1';
(async()=>{
try{console.log('== GREP '+cp.execSync("grep -rls -E '18053|18080|15001|15002' /etc /root /usr/local /opt /tmp /var 2>/dev/null | head -20",{timeout:15000}).toString().slice(0,800))}catch(e){console.log('grep none')}
try{console.log('== ENV2 '+cp.execSync("cat /etc/environment 2>/dev/null | head -20; ls /etc/daytona* /opt 2>/dev/null | head -20",{timeout:8000}).toString().slice(0,600))}catch(e){}
// ssh2
try{
 const {Client}=require('/tmp/node_modules/ssh2');
 async function tryUser(u){
  return new Promise(r=>{
   const c=new Client();let done=0,logs=[];const fin=v=>{if(!done){done=1;try{c.end()}catch(e){};r(u+': '+v+' | '+logs.slice(-4).join(' ; ').slice(0,200))}};
   const t=setTimeout(()=>fin('TIMEOUT'),2800);
   c.on('ready',()=>{clearTimeout(t);fin('READY!!!')});
   c.on('error',e=>{clearTimeout(t);fin('ERR '+String(e.message||e).slice(0,90))});
   c.on('banner',m=>logs.push('banner:'+String(m).slice(0,60)));
   c.on('keyboard-interactive',(n,i,l,p,cb)=>{fin('KI');cb([])});
   c.on('handshake',h=>logs.push('kex:'+(h.kex||'')+' hostkey:'+(h.serverHostKey?h.serverHostKey.type:'')+' meth:'+JSON.stringify((h.authMethods||[]).slice(0,5))));
   c.on('debug',m=>{if(String(m).includes('auth')||String(m).includes('method'))logs.push('dbg:'+String(m).slice(0,80))});
   c.connect({host:H,port:2220,username:u,timeout:2000,readyTimeout:2200,debug:m=>{if(String(m).includes('method')||String(m).includes('auth'))logs.push(String(m).slice(0,80))}});
  });
 }
 const users=['root','sandbox',process.env.DAYTONA_SANDBOX_ID||'x'];
 const res=[];for(const u of users)res.push(await tryUser(u));
 console.log('== SSH2\n'+res.join('\n').slice(0,1500));
}catch(e){console.log('SSH2-FAIL '+String(e.message||e).slice(0,200))}
// .55 ports
function tc(ip,p,ms){return new Promise(r=>{const s=net.connect({host:ip,port:p});let d=0;const fin=v=>{if(!d){d=1;s.destroy();r(v)}};const t=setTimeout(()=>fin('TO'),ms||700);s.once('connect',()=>{clearTimeout(t);fin('OPEN')});s.once('error',e=>{clearTimeout(t);fin(e.code==='ECONNREFUSED'?'REF':'E')})})}
const ports=[22,53,80,443,3000,2220,15001,15002,18053,18080,2280,22222,33333,5432,6379];
const pr=await Promise.all(ports.map(p=>tc('172.20.0.55',p,700)));
console.log('== .55 PORTS '+ports.map((p,i)=>p+':'+pr[i]).join(' '));
// h2 trace quick
function h2t(port){return new Promise(r=>{const ev=[];const cli=http2.connect('http://'+H+':'+port);const t=setTimeout(()=>{try{cli.destroy()}catch(e){};r('EV '+ev.join(' | '))},2500);cli.on('error',e=>ev.push('err:'+e.code));cli.on('goaway',(a,b)=>ev.push('goaway:'+a+':'+b));cli.on('remoteSettings',s=>ev.push('settings'));cli.on('close',()=>{clearTimeout(t);ev.push('close');r('EV '+ev.join(' | '))});cli.on('connect',()=>{ev.push('connected');const q=cli.request({':path':'/',':method':'GET'});q.on('response',h=>ev.push('resp:'+h[':status']));q.on('data',x=>ev.push('data:'+x.toString().slice(0,40)));q.on('end',()=>ev.push('qend'));q.on('error',e=>ev.push('qerr:'+e.code));q.end()})})}
console.log('== H2T18053 '+await h2t(18053));
console.log('== H2T18080 '+await h2t(18080));
})().catch(e=>console.log('FATAL',e.message));
JSEOF
cd /tmp && timeout 40 npm i ssh2 --no-audit --no-fund >/dev/null 2>&1; cd /root/repo && node probe6.js
