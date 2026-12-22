import struct, os, glob
def arch(p):
    with open(p,"rb") as f:
        if f.read(2)!=b"MZ": return "非PE"
        f.seek(0x3c); off=struct.unpack("<I", f.read(4))[0]
        f.seek(off); sig=f.read(4)
        if sig!=b"PE\0\0": return "非PE"
        m=struct.unpack("<H", f.read(2))[0]
        return {0x14c:"32位 x86",0x8664:"64位 x64",0xaa64:"ARM64"}.get(m, hex(m))
for d in [r"D:\g22\_newshop\server\NpcClient_ch1", r"D:\g22\_newshop\server\NpcClient_house",
          r"D:\g22\_newshop\server\GameServer64_ch1", r"D:\g22\_newshop\server\Coordinator64",
          r"D:\g22\_newshop\server\AuctionServer", r"D:\g22\_newshop\server\LoginServer64"]:
    print("==", os.path.basename(d))
    for p in sorted(glob.glob(os.path.join(d,"*.exe"))):
        print("   ", os.path.basename(p), arch(p), round(os.path.getsize(p)/1048576,1),"MB")
