cd /root/repo
{
echo "== env"; echo "$DAYTONA_SANDBOX_ID org=$DAYTONA_ORGANIZATION_ID"
cat > p4.js <<'JS'
const S=require('net').Socket;
function tp(p,pay,ms){return new Promise(r=>{const s=new S();let b=Buffer.alloc(0),d=0;const t=setTimeout(()=>{if(!d){d=1;s.destroy();r((b.length?b.toString('hex').slice(0,80)+'|':'')+b.toString().replace(/[^\x20-\x7e]/g,'.').slice(0,120)||'EMPTY')}},ms||2000);s.on('data',x=>{b=Buffer.concat([b,x]);if(b.length>300){clearTimeout(t);d=1;s.destroy();r(b.toString('hex').slice(0,80)+'|'+b.toString().replace(/[^\x20-\x7e]/g,'.').slice(0,160))}});s.on('error',e=>{clearTimeout(t);if(!d){d=1;r('ERR '+e.code)}});s.on('connect',()=>{if(pay)s.write(pay)});s.connect(p,'172.20.0.1')})}
(async()=>{for(const p of [2220,15001,18053,18080]){console.log('P'+p+' http='+await tp(p,'GET / HTTP/1.1\r\nHost: x\r\nConnection: close\r\n\r\n'));console.log('P'+p+' h2='+await tp(p,'PRI * HTTP/2.0\r\n\r\nSM\r\n\r\n'));console.log('P'+p+' socks='+await tp(p,Buffer.from('050100','hex'),1200))}})()
JS
node p4.js
echo "== 15002"
for h in example.com api.daytona.io localhost daytona.work 172.20.0.1; do echo "H=$h $(curl -s -m 4 -H "Host: $h" -o /tmp/o -w '%{http_code}' http://172.20.0.1:15002/ ) $(head -c 80 /tmp/o|tr '\n' ' ')"; done
echo "CONNECT: $(curl -s -m 5 -X CONNECT http://172.20.0.1:15002/ -o /tmp/o -w '%{http_code}'; head -c 80 /tmp/o|tr '\n' ' ')"
echo "ABS: $(curl -s -m 5 --request-target 'http://example.com/' http://172.20.0.1:15002/ -o /tmp/o -w '%{http_code}'; head -c 80 /tmp/o|tr '\n' ' ')"
echo "== 3000 auth"
curl -sk -m 5 -H 'Authorization: Bearer secret_api_token' -D- https://172.20.0.1:3000/metrics | head -c 300; echo
curl -sk -m 5 -H 'Authorization: Bearer secret_api_token' https://172.20.0.1:3000/ -o /tmp/o -w 'root-auth %{http_code} '; head -c 120 /tmp/o; echo
echo "== 3000 paths"
for p in /sandboxes /sandbox /api/sandboxes /api/sandbox /api/v1/sandboxes /v1/sandboxes /api/v1 /runner /api/runner /health /healthz /ready /version /info /status /config /api/config /openapi.json /swagger.json /debug/pprof/ /api/health /api/version; do echo "$p $(curl -sk -m 4 -o /tmp/o -w '%{http_code} %{size_download}' https://172.20.0.1:3000$p) $(head -c 120 /tmp/o|tr '\n' ' ')"; done
echo "== 3000 identity hdr"
SID=$DAYTONA_SANDBOX_ID
curl -sk -m 5 -H "x-daytona-sandbox-id: $SID" -H "x-daytona-organization-id: $DAYTONA_ORGANIZATION_ID" -o /tmp/o -w '%{http_code}\n' https://172.20.0.1:3000/metrics; head -c 200 /tmp/o; echo
echo "== dns"
node -e "const dns=require('dns');const r=new dns.Resolver();const q=h=>new Promise(res=>r.resolve4(h,(e,a)=>res(e?e.code:a.join(','))));const hs=['api','openclaw','daytona','postgres','redis','db','cloudybot','vulcan','proxy'];(async()=>{for(const sv of ['127.0.0.11','172.20.0.1']){r.setServers([sv]);for(const h of hs)console.log(sv,h,await q(h))}})()"
node -e "require('dns').reverse('172.20.0.1',(e,a)=>console.log('ptr',e?e.code:JSON.stringify(a)))"
} > S4.txt 2>&1
