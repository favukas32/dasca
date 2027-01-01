exec 2>&1
echo "=PERMS"
ls -la /dev/sda /dev/sda1 /dev/md0 /dev/md1 /dev/mem /dev/port /dev/snapshot /dev/kvm /dev/tpm0 /dev/fuse /dev/net/tun /dev/uinput /dev/userfaultfd /dev/hwrng /dev/dri/card0 2>&1
echo "=BLK"
timeout 5 head -c 512 /dev/sda 2>&1 | od -An -tx1 | head -3; echo "sda_rc=$?"
timeout 5 head -c 512 /dev/md1 2>&1 | od -An -tx1 | head -3; echo "md1_rc=$?"
timeout 5 head -c 64 /dev/mem 2>&1 | od -An -tx1 | head -2; echo "mem_rc=$?"
perl -e 'open(F,"<","/dev/port") or die "PORT_OPENFAIL $!\n"; my $b; sysread(F,$b,4); print "PORT ", unpack("H*",$b), "\n"' 2>&1
echo "=OPEN"
for D in /dev/kvm /dev/snapshot /dev/tpm0 /dev/fuse /dev/net/tun /dev/uinput /dev/userfaultfd /dev/hwrng /dev/dri/card0; do perl -e '$f=shift; if(sysopen(F,$f,2)){print "$f OK\n"; close F}else{print "$f FAIL $!\n"}' $D; done
echo "=MOUNTBLK"
mkdir -p /tmp/m2 /tmp/m3 /tmp/m4
mount -o ro /dev/sda1 /tmp/m2 2>&1; echo "sda1_rc=$?"; ls /tmp/m2 2>&1 | head -4
mount -o ro /dev/md1 /tmp/m3 2>&1; echo "md1_rc=$?"; ls /tmp/m3 2>&1 | head -6
mount -o ro /dev/sda /itmp/m4 2>&1; echo "sda_rc=$?"
echo "=FRESHMERS"
mkdir -p /tmp/p2
mount -t 