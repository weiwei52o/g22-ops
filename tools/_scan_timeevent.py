import re, os

FILES = [
    r'D:\g22\_newshop\server\GameServer64_ch1\GameServer(x64).exe',
    r'D:\g22\_newshop\server\GameServer64_ch1\StandardD64.dll',
]
KEY = [b'CTimeEventSender', b'readConfig', b'MabiOnTime', b'OnTimeEvent', b'timeevent']

for f in FILES:
    if not os.path.exists(f):
        print('missing', f); continue
    b = open(f, 'rb').read()
    print('===', os.path.basename(f), len(b), 'bytes')
    for k in KEY:
        pos = 0
        found = []
        while True:
            i = b.find(k, pos)
            if i < 0:
                break
            found.append(i)
            pos = i + 1
            if len(found) >= 4:
                break
        if found:
            print(f'  {k.decode()}: {len(found)}+ hits')
            for i in found[:3]:
                seg = b[max(0, i-80):i+160]
                # 提取可打印串
                out = re.findall(rb'[\x20-\x7e]{4,}', seg)
                print('    @0x%X:' % i, b' | '.join(out)[:300])
