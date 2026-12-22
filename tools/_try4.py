import struct
pack=r"D:\g22\_extract_client\Mabinogi\package\470_SQ.pack"
blob=open(pack,"rb").read()
lsum,lh,blank,dsize=struct.unpack("<IIII",blob[512:528]); d=blob[512:512+lh]
for off in range(153300,153640,16):
    c=d[off:off+16]
    print("%7d  %s  %s"%(off,c.hex(" "),"".join(chr(x) if 32<=x<127 else "." for x in c)))