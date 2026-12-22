import struct
pack=r"D:\g22\_extract_client\Mabinogi\package\470_SQ.pack"
f=open(pack,"rb"); f.read(512); lst=f.read(32); lsum,lh,blank,dsize=struct.unpack("<IIII",lst[:16]); f.seek(512); d=f.read(400)
for i in range(0,200,16):
    chunk=d[i:i+16]
    print("%4d  %s  %s"%(i,chunk.hex(" "), "".join(chr(c) if 32<=c<127 else "." for c in chunk)))