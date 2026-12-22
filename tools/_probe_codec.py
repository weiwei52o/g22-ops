import zlib,bz2,lzma,sys
d=open(r"D:\G22_PROJECT_MEMORY\_backups\20261203_194932\orig_entry_payload.bin","rb").read()
print("len",len(d),"head",d[:8].hex())
for name,fn in [("zlib",lambda x: zlib.decompress(x)),
                ("raw",lambda x: zlib.decompress(x,-15)),
                ("raw-hdr",lambda x: zlib.decompressobj(-15).decompress(x)),
                ("bz2",lambda x: bz2.decompress(x)),
                ("lzma",lambda x: lzma.decompress(x))]:
    try:
        out=fn(d); print(name,"OK",len(out),out[:20])
    except Exception as e:
        print(name,"fail",type(e).__name__,str(e)[:60])
