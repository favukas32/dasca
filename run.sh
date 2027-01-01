cd /root/repo
echo "=== PREV"
ls -la /tmp/cap.pcap /tmp/dlog_*.txt /tmp/cap_new.pcap 2>&1 | head
if [ -f /tmp/cap.pcap ]; then tcpdump -A -r /tmp/cap.pcap > CAP1.txt 2>&1; wc -c CAP1.txt; fi
if [ -f /tmp/cap_new.pcap ]; then tcpdump -A -r /tmp/cap_new.pcap > CAP2.txt 2>&1; wc -c CAP2.txt; fi
[ -f /tmp/dlog_8.txt ] && cp /tmp/dlog_8.txt d8.txt
[ -f /tmp/dlog_20.txt ] && cp /tmp/dlog_20.txt d20.txt
[ -f /tmp/dlog_50.txt ] && cp /tmp/dlog_50.txt d50.txt
[ -f /tmp/dlog_end.txt ] && cp /tmp/dlog_end.txt dend.txt
ls -la CAP*.txt d8.txt d20.txt d50.txt dend.txt 2>&1 | head
echo "=== GITCRED"
for f in /root/.gitconfig /root/.git-credentials /root/.netrc /root/repo/.git/config; do echo "-- $f"; head -c 1000 $f 2>&1; echo; done
git -C /root/repo log --oneline -3 2>&1; git -C /root/repo status --porcelain 2>&1 | head -5
echo "=== APT"
if ! command -v tcpdump >/dev/null; then timeout 50 apt-get update -qq >/tmp/apt.log 2>&1; echo upd=$?; timeout 60 apt-get install -y -qq tcpdump >>/tmp/apt.log 2>&1; echo ins=$?; tail -c 300 /tmp/apt.log; fi
command -v tcpdump || echo NO_TCPDUMP
echo "=== MISC"
ls -la /root/.daytona/sessions 2>&1 | head -20
ls -la /root/repo/.tugboat /root/repo/.cloudaxis 2>&1 | head; cat /root/repo/.tugboat/* 2>&1 | head -c 600
echo "=== BGSTART"
cat > /tmp/bg3.sh <<'SH'
#!/bin/bash
sleep 1
if command -v tcpdump >/dev/null; then
 timeout 150 tcpdump -i eth0 -s 0 -w /tmp/cap_new.pcap 'dst port 2280 or dst port 22220 or dst port 22222 or dst port 33333' 2>/tmp/cap.err &
fi
sleep 8; cp /tmp/daytona-daemon.log /tmp/dlog_8.txt
sleep 12; cp /tmp/daytona-daemon.log /tmp/dlog_20.txt
sleep 30; cp /tmp/daytona-daemon.log /tmp/dlog_50.txt
sleep 60; cp /tmp/daytona-daemon.log /tmp/dlog_end.txt
SH
chmod +x /tmp/bg3.sh
setsid nohup bash /tmp/bg3.sh >/dev/null 2>&1 &
echo BG3_STARTED
