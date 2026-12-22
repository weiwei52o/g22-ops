import re
p = r'D:\g22\_newshop\server\GameServer64_ch1\ChinaPTC\server\UserNotify(x64).dll'
b = open(p,'rb').read()
def dump_near(needle, span=400):
    offs=[m.start() for m in re.finditer(re.escape(needle), b)]
    print('=== %r 命中 %d 处 ===' % (needle, len(offs)))
    for off in offs[:6]:
        seg = b[max(0,off-span): off+span]
        # ascii 串
        asc = [m.group(0).decode() for m in re.finditer(rb'[ -~]{3,80}', seg)]
        u16 = []
        try:
            s16 = b[max(0,off-span): off+span].decode('utf-16-le', 'ignore')
            u16 = [m.group(0) for m in re.finditer(r'[\u0020-\u007e\u4e00-\u9fa5]{3,60}', s16)]
        except Exception:
            pass
        print(' off=0x%X' % off)
        print('   ASCII:', ' | '.join(asc[:25]))
        if u16:
            print('   U16  :', ' | '.join(u16[:15]))
    print()
for nd in [b'\\config.ini', b'CTimeEventSender::readConfig', b'CTimeEventSender Constructor', b'UserNotify.dll']:
    dump_near(nd)
