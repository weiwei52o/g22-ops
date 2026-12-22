import re
files = [
 r'D:\g22\_newshop\server\GameServer64_ch1\ServiceHack.dll',
 r'D:\g22\_newshop\server\GameServer64_ch1\SkillD64.dll',
 r'D:\g22\_newshop\server\GameServer64_ch1\MintD64.dll',
 r'D:\g22\_newshop\server\GameServer64_ch1\StandardD64.dll',
]
pats = [b'actioneffect', b'ActionEffect', b'ACTIONEFFECT', b'plw_actioneffect']
for f in files:
    b = open(f,'rb').read()
    name = f.split('\\')[-1]
    print('=== %s (%.1f MB) ===' % (name, len(b)/1048576))
    for pt in pats:
        n = b.count(pt)
        if n: print('   %s : %d' % (pt.decode(), n))
    # UTF-16 中文“挂机/在线”
    for zh in ['挂机','在线','经验值']:
        u = zh.encode('utf-16-le')
        n = b.count(u)
        if n: print('   UTF16 %s : %d' % (zh, n))
        a = zh.encode('utf-8')
        n2 = b.count(a)
        if n2: print('   UTF8 %s : %d' % (zh, n2))
