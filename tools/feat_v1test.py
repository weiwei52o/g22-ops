import sys
sys.path.insert(0,r'D:\g22\_tools')
import importlib.util
spec=importlib.util.spec_from_file_location('fc', r'D:\g22\_tools\feat_codec.py')
# 直接内联一个 version=1 的解析
def read_lp(data,o,enc=0x80):
    ln=data[o]|(data[o+1]<<8); o+=2
    s=bytes(((b^enc)&0xFF) for b in data[o:o+ln]).decode('utf-8','ignore')
    return s,o+ln
p=r'D:\g22\server_yd\server\LoginServer64\data\features.xml.compiled'
d=open(p,'rb').read()
o=0
sc=d[o]|(d[o+1]<<8); o+=2
for _ in range(sc):
    a,o=read_lp(d,o); b,o=read_lp(d,o); o+=3
fc=d[o]|(d[o+1]<<8); o+=2
n=0
while o < len(d) and n < fc:
    h=int.from_bytes(d[o:o+4],'little'); o+=4
    de,o=read_lp(d,o); en,o=read_lp(d,o); dis,o=read_lp(d,o)
    st,o=read_lp(d,o); et,o=read_lp(d,o)
    n+=1
print('version=1 假定: features=%d/%d consumed=%d total=%d' % (n,fc,o,len(d)))
