import pefile, os, io, hashlib
for p in [r"D:\g22\_newshop\server\_master\Launcher_dev\G22Launcher.exe", r"D:\g22\_newshop\server\_master\Launcher_pub\G22Launcher.exe"]:
    if not os.path.exists(p):
        print("缺", p); continue
    pe=pefile.PE(p, fast_load=True)
    pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY['IMAGE_DIRECTORY_ENTRY_RESOURCE']])
    res={}
    for d in pe.DIRECTORY_ENTRY_RESOURCE.entries:
        t=d.name if d.name else pefile.RESOURCE_TYPE.get(d.struct.Id,d.struct.Id)
        items=[(e.id, l.data.struct.Size) for e in d.directory.entries for l in e.directory.entries]
        res[str(t)]=items
    ov=pe.get_overlay_data_start_offset()
    print(p, os.path.getsize(p), "overlay", ov, "sha", hashlib.sha256(io.open(p,"rb").read()).hexdigest()[:16])
    for k,v in res.items(): print("   ",k,v)
    pe.close()
