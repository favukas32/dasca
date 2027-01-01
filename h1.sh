cd /root/repo
{ echo TLS; echo|timeout 6 openssl s_client -connect 172.20.0.1:3000 2>/dev/null|openssl x509 -noout -subject -issuer -dates -ext subjectAltName 2>&1|head -12
echo DNS; cat /etc/resolv.conf; echo ROUTE; ip route 2>&1|head; cat /proc/net/route
echo IPT; (iptables -S 2>&1; iptables -t nat -S 2>&1)|head -30
echo ENV; env|grep -i -E 'proxy|daytona|http'|head
for p in / /health /healthz /api /api/v1 /v1 /version /status /metrics /docs /openapi.json /containers/json /servers; do echo "--$p"; curl -sk -m 5 -D- "https://172.20.0.1:3000$p"|head -c 500; echo ; done
} > H1.txt 2>&1
