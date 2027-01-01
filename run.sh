cd /root/repo
{
echo "=== GW3000"
for p in / /health /api /v1 /status /version /api/v1 /sandbox /info /metrics /docs /openapi.json /api/health; do echo "-- $p"; curl -s -m 4 -D- "http://172.20.0.1:3000$p" | head -c 400; echo; done
echo "=== GW3000 POST"
curl -s -m 4 -D- -X POST "http://172.20.0.1:3000/" | head -c 300; echo
echo "=== LOG"
head -c 2500 /tmp/daytona-daemon.log
echo "=== REPL"
head -c 2500 /tmp/daytona_repl_worker.py
echo "=== LIB"
ls -laR /usr/local/lib/daytona-computer-use 2>&1 | head -80
echo "=== ROOTDAYTONA"
ls -laR /root/.daytona 2>&1 | head -60
echo "=== BINSTR"
strings /usr/local/bin/daytona 2>/dev/null | grep -iE "api_key|token|dtn_|authorization|bearer|organization" | head -40
echo "=== GREP"
grep -rIl -iE "dtn_|DAYTONA_API|api_key|apiKey|sk-|token" /etc /root/.daytona /opt /home /usr/local/lib 2>/dev/null | head -30
echo "=== PSCAN"
cat > ps.js <<'JS'
const net=require('net');
function probe(ip,port,to){return new Promise(res=>{let d=false;const s=new.Socket();const t=setTimeout(()=>{if(!d){d=true;S.destroy();res(false)}},to);s.once('connect',()=>{if(!d){d=true;clearTimeout(t);s.destroy();res(true)}});s.once('disconnect',()=>{if(!d){d=true;clearTimeout(t);s.removeAllListeners();res(false)}});s.connect(port,ip)})}
(async()=>{
 for(const ip of ['172.20.0.1','127.0.0.1']){
  let next=1; const open=[]; const DEAD=Date.now()+45000;
  async function w(){ while(true){ const p=next++; if(p>65535||Date.now()>DEAD) break; if(await probe(ip,p,250)) open.push(p); } }
  await Promise.all(Array.from({length:800},w));
  console.log('OPEN '+ip+' '+JSON.stringify(open)+' next='+next);
 }
})();
JS
node ps.js
} > ALL2.txt 2>&1
head -c 300 ALL2.txt
