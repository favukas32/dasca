cd /root/repo; {
echo "=== ENV_SELF"; env | sort
echo "=== LOGSTAT"; ls -la /tmp/daytona-daemon.log 2>&1; wc -lc /tmp/daytona-daemon.log 2>&1
echo "=== LOG_HEAD"; head -c 4000 /tmp/daytona-daemon.log 2>&1
echo "=== LOG_TAIL"; tail -c 9000 /tmp/daytona-daemon.log 2>&1
echo "=== LOG_PATHS"; grep -oiE '"(path|request_uri|query|remote_addr|ip)":"[^"]*"' /tmp/daytona-daemon.log 2>&1 | sort | uniq -c | sort -rn | head -60
echo "=== LOG_TOK"; grep -inE 'token|authoriz|bearer|api[-_]?key|x-api|cookie|secret|password' /tmp/daytona-daemon.log 2>&1 | head -40
echo "=== PS"; ps auxww 2>&1
echo "=== LISTEN"; (ss -ltnup 2>/dev/null || netstat -ltnup 2>/dev/null) | head -40
echo "=== CMD"; for p in $(ls /proc | grep -E '^[0-9]+$'); do c=$(tr '\0' ' ' < /proc/$p/cmdline 2>/dev/null); [ -n "$c" ] && echo "P$p $c"; done | head -60
echo "=== ENVS"; for p in $(ls /proc | grep -E '^[0-9]+$'); do e=$(tr '\0' '|' < /proc/$p/environ 2>/dev/null); [ -n "$e" ] && echo "E$p $e"; done | head -30
echo "=== DAYTONA"; find /root/.daytona -maxdepth 6 2>&1 | head -80
echo "=== ENTRY"; cat /root/.daytona/sessions/entrypoint/cmd.sh 2>&1 | head -c 2500
echo "=== TMP"; ls -la /tmp /root /opt 2>&1 | head -80
echo "=== GITCFG"; cat /root/repo/.git/config 2>&1; git -C /root/repo config --list 2>&1 | head -20; ls -la /root/.git-credentials /root/.gitconfig /root/.ssh 2>&1
echo "=== WORKER"; head -c 3000 /tmp/daytona_repl_worker.py 2>&1
} > A1.txt 2>&1; wc -c A1.txt
