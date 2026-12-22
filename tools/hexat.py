import struct, sys
exe = r"D:\g22\server_yd\server\GameServer64_ch1\GameServer(x64).exe"
data = open(exe, "rb").read()
e = struct.unpack_from("<I", data, 0x3C)[0]
nsec = struct.unpack_from("<H", data, e + 6)[0]
opt = e + 24
so = opt + struct.unpack_from("<H", data, e + 20)[0]
secs = []
for i in range(nsec):
    o = so + i * 40
    vsize, va, rawsize, rawptr = struct.unpack_from("<IIII", data, o + 8)
    secs.append((va, vsize, rawptr, rawsize))

def off(rva):
    for va, vsize, rawptr, rawsize in secs:
        if va <= rva < va + max(vsize, rawsize):
            return rawptr + (rva - va)
    return None

hits = [int(x, 16) for x in sys.argv[1:]]
for rva in hits:
    o = off(rva)
    b = data[o:o + 48]
    print("RVA 0x%X fileoff 0x%X" % (rva, o))
    print("  hex:", b.hex())
    print("  pre64:", data[max(0, o-32):o].hex())
