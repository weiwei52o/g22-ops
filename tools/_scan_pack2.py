p = r"D:\MabinogiPotato\package\470_SQ.pack"
data = open(p,'rb').read()
low = data.lower()
for pat in [b"skillleveldesc", b"skilllevel", b"local\\xml", b"local/xml", b".txt", b"skillinfo"]:
    c = low.count(pat)
    print(pat, "count:", c, "first:", low.find(pat))
# 索引区猜测：前 64 字节
print("head64:", data[:64].hex())
# 看文件名区是否像明文：取偏移 0x20~0x400
print(repr(data[0x20:0x120]))
