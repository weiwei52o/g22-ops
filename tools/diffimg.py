f=open(r'D:\g22\server_yd\server\GameServer64_ch1\GameServer(x64).exe','rb').read()
d=open(r'D:\g22\_tools\gs_dump.bin','rb').read()
# .cdata: VA 0x10000 raw 0x6400 size 0x18F600
raw_off=0x6400; va=0x10000; size=0x18F600
diff=0; first=[]
for i in range(0,size,0x1000):
    a=f[raw_off+i:raw_off+i+0x1000]
    b=d[va+i:va+i+0x1000]
    if a!=b:
        diff+=1
        if len(first)<8: first.append(hex(va+i))
print('cdata 4K 页总数', size//0x1000, '有差异页数', diff)
print('前几个差异页 VA:', first)
