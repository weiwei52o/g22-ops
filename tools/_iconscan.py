import pefile
p=r"D:\g22\_newshop\server\_master\updates\G22Launcher.exe"
pe=pefile.PE(p, fast_load=True)
pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY['IMAGE_DIRECTORY_ENTRY_RESOURCE']])
print("文件", p)
for d in pe.DIRECTORY_ENTRY_RESOURCE.entries:
    name = d.name if d.name else pefile.RESOURCE_TYPE.get(d.struct.Id, d.struct.Id)
    if name in ("RT_ICON","RT_GROUP_ICON",3,14):
        for e in d.directory.entries:
            for l in e.directory.entries:
                print(f"  type={name} id={e.id} lang={l.data.lang} size={l.data.struct.Size}")
pe.close()
