import socket,struct,time
PORTS={2280,22220,22222,33333}
out=open('/root/repo/sniff.log','ab',buffering=0)
s=socket.socket(socket.AF_PACKET,socket.SOCK_RAW,3)
s.bind(('eth0',0)); s.settimeout(2)
t0=time.time()
def asci(b):
    return ''.join(chr(c) if 32<=c<127 or c==10 else '.' for c in b)
while time.time()-t0<240:
    try: pkt=s.recvfrom(65535)[0]
    except socket.timeout: continue
    try:
        ip=pkt[14:]; ihl=(ip[0]&15)*4
        if ip[9]!=6: continue
        src=socket.inet_ntoa(ip[12:16]); dst=socket.inet_ntoa(ip[16:20])
        tcp=ip[ihl:]; sp,dp=struct.unpack('!HH',tcp[:4]); off=(tcp[12]>>4)*4
        pl=tcp[off:]
        if (sp in PORTS or dp in PORTS) and pl:
            out.write(('%s:%d>%s:%d ' % (src,sp,dst,dp)+asci(pl[:3000])+'\n').encode())
    except Exception: pass
out.write(b'=== SNIFF DONE\n')
