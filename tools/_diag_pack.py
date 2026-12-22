import struct, sys
sys.path.insert(0,r"D:\Tools")
import importlib.util
spec=importlib.util.spec_from_file_location("mp", r"D:\Tools\mabi_pack.py")
mp=importlib.util.module_from_spec(spec); spec.loader.exec_module(mp)
pack=r"D:\g22\_extract_client\Mabinogi\package\470_SQ.pack"
f=open(pack,"rb"); head=f.read(512); lst=f.read(32)
d1,sum_=struct.unpack("<II", head[8:16]); lsum,lh,blank,dsize=struct.unpack("<IIII", lst[:16])
f.seek(512); dirbuf=f.read(lh)
print("entries(sum)=%d list_header=%d dirbuf=%d"%(sum_,lh,len(dirbuf)))
pos=0; bad=0
for i in range(sum_):
    code=dirbuf[pos]
    if code==0x05:
        ln=struct.unpack("<I",dirbuf[pos+1:pos+5])[0]; name=dirbuf[pos+5:pos+5+ln]; nblock=((5+ln+31)//32)*32
    else:
        end=dirbuf.find(b"\x00",pos+1,pos+260)
        if end<0: print("no NUL at",pos); break
        name=dirbuf[pos+1:end]; ln=end-pos-1; nblock=((1+ln+31)//32)*32
    ipos=pos+nblock
    seed,zero,off,cs,us,isc=struct.unpack("<IIIIII",dirbuf[ipos:ipos+24])
    if i<6 or 15<=i<26:
        print("%3d pos=%8d code=0x%02X ln=%3d nblock=%3d ipos=%8d seed=%7d off=%10d cs=%7d us=%7d isc=%d %s"%(
            i,pos,code,ln,nblock,ipos,seed,off,cs,us,isc,name[:60].decode("latin1","replace")))
    pos=ipos+64
print("end pos",pos,"dirbuf",len(dirbuf))