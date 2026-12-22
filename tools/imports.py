import pefile
p=r'D:\g22\server_yd\server\GameServer64_ch1\StandardD64.dll'
pe=pefile.PE(p, fast_load=True)
pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY['IMAGE_DIRECTORY_ENTRY_IMPORT']])
for e in pe.DIRECTORY_ENTRY_IMPORT:
    names=[imp.name.decode() if imp.name else 'ord%d'%imp.ordinal for imp in e.imports]
    hit=[n for n in names if any(k in n for k in ('MessageBox','DialogBox','CreateDialog','MessageBoxIndirect'))]
    if hit: print(e.dll.decode(), '->', hit)
