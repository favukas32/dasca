cd /root/repo
{
for p in 2220 15001 15002 18053 18080; do
 echo "=== $p HTTP"; curl -s -m 4 -D- "http://172.20.0.1:$p/" | head -c 300; echo
 echo "=== $p HTTPS"; curl -sk -m 5 -D- "https://172.20.0.1:$p/" | head -c 300; echo
 echo "-- cert $p"; timeout 5 openssl s_client -connect 172.20.0.1:$p </dev/null 2>/dev/null | openssl x509 -noout -subject -ext subjectAltName 2>&1 | head -3
done
echo "=== SNI"
curl -sk -m 5 --resolve daytona.work:3000:172.20.0.1 -D- "https://daytona.work:3000/" | head -c 300; echo
curl -sk -m 5 --resolve app.daytona.io:3000:172.20.0.1 -D- "https://app.daytona.io:3000/" | head -c 300; echo
echo "=== API3000"
for p in /api/health /api/sandbox /api/sandboxes /api/workspaces /api/regions /api/snapshots /api/templates /api/providers /api/runners /api/runner /api/users /api/organizations /api/api-keys /api/webhooks /api/config /api/version /api/docs /api/swagger /api/openapi.json /api/audit /api/auth /api/volumes /api/usage /api/billing /api/object-storage /swagger /api/v1 /healthz; do
 echo "$p $(curl -sk -m 4 -o /tmp/o -w '%{http_code} %{size_download}' https://172.20.0.1:3000$p) $(head -c 140 /tmp/o|tr '\n' ' ')"
done
} > S3.txt 2>&1
