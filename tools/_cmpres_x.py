import pefile, os
def dump(p):
    pe=pefile.PE(p, fast_load=True)
    pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY['IMAGE_DIRECTORY_ENTRY_RESOURCE']])
    res={}
    for d in pe.DIRECTORY_ENTRY_RESOURCE.entries:
        t=d.name if d.name else pefile.RESOURCE_TYPE.get(d.struct.Id,d.struct.Id)
        n=0; total=0
        for e in d.directory.entries:
            for l in e.directory.entries:
                n+=1; total+=l.data.struct.Size
        res[str(t)]=(n,total)
    secdir=pe.OPTIONAL_HEADER.DATA_DIRECTORY[4]
    print(p, "大小", os.path.getsize(p), "签名(addr,size)", secdir.VirtualAddress, secdir.Size, "节数", pe.FILE_HEADER.NumberOfSections)
    for k in sorted(res): print("   ", k, res[k])
    pe.close()
dump(r"D:\g22\_newshop\server\_master\updates\G22Launcher.exe")
print("----")
dump(r"D:\g22\_tools\_build_launcher_icon.exe")
