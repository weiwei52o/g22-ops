import struct
pack=r"D:\g22\_extract_client\Mabinogi\package\470_SQ.pack"
f=open(pack,"rb"); f.read(512); lst=f.read(32); lsum,lh,blank,dsize=struct.unpack("<IIII",lst[:16]); f.seek(512); d=f.read(lh)
needle=b"colorbarframe.xml"
i=d.lower().find(needle)
print("hit at",i)
s=max(0,i-96); e=min(len(d),i+200)
for off in range(s,e,16):
    chunk=d[off:off+16]
    print("%7d  %s  %s"%(off,chunk.hex(" "),"".join(chr(c) if 32<=c<127 else "." for c in chunk)))