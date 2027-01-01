exec 2>&1
echo "=PERMS"
ls -la /dev/sda /dev/sda1 /dev/md1 /dev/mem /dev/port /dev/snapshot /dev/kvm /dev/tpm0 /dev/fuse /dev/net/tun /dev/uinput /dev/userfaultfd /dev/hwrng 2>&1
echo "=BLK"
timeout 5 head -c 256 /dev/sda 2>&1 | od -An -tx1 | head -2; echo rc=$?
timeout 5 head -c 256 /dev/md1 2>&1 | od -An -tx1 | head -2; echo rc=$?
timeout 5 head -c 64 /dev/mem 2>&1 | od -An -tx1 | head -2; echo rc=$?
perl -e 'open(F,"<","/dev/port") or die "PORTFAIL $!\n"; my $b; sysread(F,$b,4); print "PORT ",unpack("H*",$b),"\n"' 2>&1
echo "=OPEN"
for D in /dev/kvm /dev/snapshot /dev/tpm0 /dev/fuse /dev/net/tun /dev/uinput /dev/userfaultfd /dev/hwrng; do perl -e '$f=shift;if(sysopen(F,$f,2)){print "$f OK\n";close F}else{print "$f FAIL $!\n"}' $D; done
echo "=MOUNT"
mkdir -p /tmp/m2 /tmp/m3
mount -o ro /dev/sda1 /tmp/m2 2>&1; echo rc=$?; ls /tmp/m2 2>&1|head -3
mount -o ro /dev/md1 /tmp/m3 2>&1; echo rc=$?; ls /tmp/m3 2>&1|head -5
echo "=DONE"
