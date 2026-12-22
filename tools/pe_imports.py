import pefile
p = r'D:\g22\_newshop\server\GameServer64_ch1\ChinaPTC\server\UserNotify(x64).dll'
pe = pefile.PE(p, fast_load=True)
pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY['IMAGE_DIRECTORY_ENTRY_IMPORT']])
print('Machine=0x%X  ImageBase=0x%X' % (pe.FILE_HEADER.Machine, pe.OPTIONAL_HEADER.ImageBase))
for s in pe.sections:
    print('%-8s VA=0x%08X vsize=0x%08X raw=0x%08X' % (s.Name.decode().strip('\x00'), s.VirtualAddress, s.Misc_VirtualSize, s.SizeOfRawData))
print('--- imports ---')
for e in pe.DIRECTORY_ENTRY_IMPORT:
    print('DLL:', e.dll.decode())
    for imp in e.imports:
        if imp.name:
            n = imp.name.decode()
            tag = ''
            if 'Profile' in n or 'Profile' in n: tag='  <== INI'
            print('   %-40s 0x%08X%s' % (n, imp.address, tag))
