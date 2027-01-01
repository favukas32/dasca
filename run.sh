exec 2>&1
echo "=== ID"; id
echo "=== UNAME"; uname -a; cat /proc/version
echo "=== STATUS"
grep -E '^(Uid|Gid|Cap|Seccomp|NoNewPrivs|NSpid)' /proc/self/status
echo "=== CAPSH"; capsh --print 2>&1 | head -25
echo "=== USERNS"
cat /proc/sys/kernel/unprivileged_userns_clone 2>&1
cat /proc/sys/user/max_user_namespaces 2>&1
unshare -Ur id 2>&1 | head -2
echo "=== CGROUP"
cat /proc/self/cgroup; echo "--p1"; cat /proc/1/cgroup
mount | grep -i cgroup
ls -la /sys/fs/cgroup 2>&1 | head -18
echo "=== MOUNTINFO"; cat /proc/self/mountinfo
echo "=== NS"; ls -la /proc/1/ns /proc/self/ns 2>&1 | head -20
echo "=== PROC"
ls /proc | grep -E '^[0-9]+$' | tr '\n' ' '; echo
ps aux 2>&1 | head -25
echo "=== PROC1"
tr '\0' ' ' < /proc/1/cmdline; echo
ls /proc/1/root 2>&1 | head -20
echo "=== DEV"; ls -la /dev | head -30
ls -la /dev/sd* /dev/nvme* /dev/kvm /dev/mem /dev/vda* /dev/xvd* 2>&1 | head -6
echo "=== CAPTESTS"
mkdir -p /tmp/m1
mount -t tmpfs tmpfs /tmp/m1 2>&1 && echo MOUNT_TMPFS_OK || echo MOUNT_TMPFS_FAIL
mount -o bind / /tmp/m1 2>&1 && echo BIND_OK || echo BIND_FAIL
umount /tmp/m1 2>&1
echo "=== CORE"
cat /proc/sys/kernel/core_pattern
test -w /proc/sys/kernel/core_pattern && echo CORE_WRITABLE || echo CORE_NOT_WRITABLE
cat /proc/sys/kernel/modprobe 2>&1
cat /proc/sys/kernel/io_uring_disabled 2>&1
echo "=== APPARMOR"; cat /proc/self/attr/current 2>&1
cat /sys/module/apparmor/parameters/enabled 2>&1
echo "=== SOCK"
ls -la /run /var/run 2>&1 | head -30
find /run /var/run -maxdepth 2 -type s 2>/dev/null | head -20
ss -lntup 2>&1 | head -18
echo "=== NET"; cat /proc/net/route; cat /etc/hosts
hostname -I 2>&1
echo "=== BINS"
for b in capsh unshare nsenter mount gcc cc python3 perl node busybox curl wget docker runc socat nc; do command -v $b 2>/dev/null; done
echo "=== FS"; cat /proc/filesystems | head -30
echo "=== HOSTPATHS"
ls -la /host /mnt /media /var/lib/docker /var/run/docker.sock /run/containerd /run/docker.sock 2>&1 | head -20
echo "=== DAYTONA"
ls -la /usr/local/bin/daytona /usr/local/lib/daytona* /root/.daytona 2>&1 | head -20
ls -la /root 2>&1 | head -20
echo "=== DONE"
