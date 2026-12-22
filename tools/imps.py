import pefile
pe=pefile.PE(r'D:\g22\server_yd\server\GameServer64_ch1\GameServer(x64).exe', fast_load=True)
pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY['IMAGE_DIRECTORY_ENTRY_IMPORT']])
for e in getattr(pe,'DIRECTORY_ENTRY_IMPORT',[]):
    print(e.dll.decode(), [ (i.name.decode() if i.name else 'ord%d'%i.ordinal) for i in e.imports][:12])
