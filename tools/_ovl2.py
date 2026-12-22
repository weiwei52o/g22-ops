import io
p=r"D:\g22\_newshop\server\_master\updates\G22Launcher.exe"
b=io.open(p,"rb").read()
ov=b[4281856:]
print("overlay 大小",len(ov))
print("头 32 字节 hex:", ov[:32].hex())
print("头 32 字节 repr:", repr(ov[:32]))
print("尾 32 字节 repr:", repr(ov[-32:]))
# 找内部特征
for sig,name in [(b"PK\x03\x04","ZIP"),(b"MZ","PE/MZ"),(b"\x1f\x8b","GZIP"),(b"BZh","BZ2"),(b"\xfd7zXZ","XZ")]:
    print(name, ov.find(sig))
