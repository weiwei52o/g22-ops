import pefile
for p in [r'D:\g20s2\MabiServer\GameServer\GameServer.exe', r'D:\g22\server_yd\server\GameServer64_ch1\GameServer(x64).exe']:
    try:
        pe=pefile.PE(p, fast_load=True)
        print('==',p)
        print(' size',__import__('os').path.getsize(p),'entry',hex(pe.OPTIONAL_HEADER.AddressOfEntryPoint),'image',hex(pe.OPTIONAL_HEADER.SizeOfImage))
        for s in pe.sections:
            print('  ',s.Name.decode().strip(),hex(s.VirtualAddress),hex(s.Misc_VirtualSize),hex(s.SizeOfRawData))
    except Exception as e:
        print(p,'ERR',e)
