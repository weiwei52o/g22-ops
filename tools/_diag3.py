import struct
def load(pack):
    f=open(pack,"rb"); head=f.read(512); lst=f.read(32)
    d1,sum_=struct.unpack("<II",head[8:16]); lsum,lh,blank,dsize=struct.unpack("<IIII",lst[:16])
    f.seek(512); d=f.read(lh); f.close()
    return sum_,lh,d
def parse(d,sum_,start):
    pos=start; ok=0; ents=[]
    for i in range(sum_):
        if pos+65>len(d): break
        code=d[pos]
        if code==0x05:
            ln=struct.unpack("<I",d[pos+1:pos+5])[0]; name=d[pos+5:pos+5+ln]; nblock=((5+ln+31)//32)*32
        else:
            end=d.find(b"\x00",pos+1,pos+260)
            if end<0: break
            name=d[pos+1:end]; ln=end-pos-1; nblock=((1+ln+31)//32)*32
        ipos=pos+nblock
        if ipos+64>len(d): break
        seed,zero,off,cs,us,isc=struct.unpack("<IIIIII",d[ipos:ipos+24])
        good = (iseed_ok(seed) and zero==0 and isc in (0,1) and 0<cs<=max(us,1)+64 and us<200000000)
        if good: ok+=1
        ents.append((pos,code,name,seed,off,cs,us,isc,good))
        pos=ipos+64
    return ok,ents,pos
def iseed_ok(seed): return seed in (240822,)
for pack in [r"D:\g22\_extract_client\Mabinogi\package\470_SQ.pack"]:
    sum_,lh,d=load(pack)
    for start in (0,32):
        ok,ents,pos=parse(d,sum_,start)
        print(pack,"sum=%d start=%d ok=%d parsed=%d endpos=%d dirlen=%d"%(sum_,start,ok,len(ents),pos,len(d)))
        bad=[e for e in ents if not e[8]]
        print("  bad=%d 前3个:"%len(bad), [(hex(e[1]),e[2][:30]) for e in bad[:3]])