import pefile, os, sys
d=r'D:\g22\server_yd\server\GameServer64_ch1'
for f in ['GameSystemD64.dll','ServerBaseD64.dll','StandardD64.dll','MintD64.dll','ESLD64.dll','ServiceHack.dll']:
    p=os.path.join(d,f)
    if not os.path.exists(p): continue
    try:
        pe=pefile.PE(p, fast_load=True)
        pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY['IMAGE_DIRECTORY_ENTRY_EXPORT']])
    except Exception as e:
        print(f,'parse error',e); continue
    exps=[]
    if hasattr(pe,'DIRECTORY_ENTRY_EXPORT'):
        for s in pe.DIRECTORY_ENTRY_EXPORT.symbols[:40]:
            exps.append(s.name.decode() if s.name else ('ord%d'%s.ordinal))
    print(f, 'exports:', len(exps))
    for e in exps: print('    ', e)
    pe.close()
