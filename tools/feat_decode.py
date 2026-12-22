import sys
p=r'D:\g22\server_yd\server\GameServer64_ch1\data\features.xml.compiled'
d=open(p,'rb').read()
print("size",len(d))
print("head bytes", d[:8])
# try decode: subtract 0x80 on bytes >=0x80
def dec(b): return bytes(((x-0x80)&0xFF) for x in b)
print("first 60 decoded:", dec(d[:60]))
