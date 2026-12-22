import os, re

FILES = [
    r'D:\g22\_newshop\server\GameServer64_ch1\GameServer(x64).exe',
    r'D:\g22\_newshop\server\GameServer64_ch1\StandardD64.dll',
]
KEYS = ['CTimeEventSender', 'readConfig', 'MabiOnTime', 'OnTimeEvent', 'daily', 'TimeEvent']

for f in FILES:
    if not os.path.exists(f):
        continue
    b = open(f, 'rb').read()
    print('===', os.path.basename(f), len(b))
    for k in KEYS:
        for enc in ('utf-16-le', 'ascii'):
            pat = k.encode(enc)
            i = b.find(pat)
            if i >= 0:
                seg = b[max(0, i-120):i+200]
                outs = re.findall(rb'[\x20-\x7e]{3,}', seg) if enc == 'ascii' else []
                if enc == 'utf-16-le':
                    try:
                        outs = [seg.decode('utf-16-le', 'ignore').encode('utf-8')]
                    except Exception:
                        outs = []
                print(f'  HIT {k} ({enc}) @0x{i:X}:', (b' | '.join(outs))[:260])
                break
        else:
            pass
