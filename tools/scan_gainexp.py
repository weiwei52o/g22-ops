import re
files = {
 'GameSystemD64.dll': r'D:\g22\_newshop\server\GameServer64_ch1\GameSystemD64.dll',
 'StandardD64.dll'  : r'D:\g22\_newshop\server\GameServer64_ch1\StandardD64.dll',
 'MintD64.dll'      : r'D:\g22\_newshop\server\GameServer64_ch1\MintD64.dll',
}
pats = [b'GainExp', b'plw_', b'ActionEffect', b'SendActionEffect', b'UserNotify', b'TimeServer']
for name, f in files.items():
    b = open(f,'rb').read()
    print('=== %s ===' % name)
    for p in pats:
        n = b.count(p)
        if n: print('   %-18s %d' % (p.decode(), n))
