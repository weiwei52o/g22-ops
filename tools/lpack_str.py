import re
p=r'D:\g22\server_yd\server\GameServer64_ch1\GameServer(x64).exe'
d=open(p,'rb').read()
def strings(data, minlen=4):
    out=[]
    for enc,pat in (('a', rb'[\x20-\x7e]{%d,}'), ('w', None)):
        pass
    for m in re.finditer(rb'[\x20-\x7e]{%d,}'%minlen, data):
        out.append(('A', m.start(), m.group().decode('latin-1')))
    for m in re.finditer((rb'([\x20-\x7e]\x00){%d,}'%minlen), data):
        out.append(('W', m.start(), m.group().decode('utf-16-le', 'ignore')))
    return out
ss=strings(d)
kw=[s for s in ss if re.search(r'LPack|lpack|LPACK|Packer|packer|\.aes|serial|zip|Checksum|checksum', s[2])]
for enc,off,s in kw[:60]:
    print(enc, hex(off), s[:110])
print('total kw', len(kw))
