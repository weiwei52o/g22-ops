# -*- coding: utf-8 -*-
import os

BASE = r'D:\g22\_newshop\server\GameServer64_ch1\data'


def load(p):
    raw = open(p, 'rb').read()
    for enc in ('utf-16', 'utf-8'):
        try:
            c = raw.decode(enc)
            if enc == 'utf-8' and '\x00' in c[:40]:
                continue
            return c
        except Exception:
            pass
    return None


# 1) banquet_event.mint 里的公告/事件调用
p = os.path.join(BASE, 'script', 'Event', 'banquet_event.mint')
t = load(p)
print('=== banquet_event.mint 里 announce/notice/Event 相关 ===')
ls = t.splitlines()
for i, l in enumerate(ls, 1):
    low = l.lower()
    if any(k in low for k in ('announce', 'notice', 'set_event', 'event(', 'iscurrentevent', 'notice(')):
        print('%4d| %s' % (i, l.strip()[:240]))

# 2) game_event.mint 27280-27420
p = os.path.join(BASE, 'script', 'Event', 'game_event.mint')
t = load(p)
ls = t.splitlines()
print('\n=== game_event.mint 27275-27420 ===')
for i in range(27274, min(len(ls), 27420)):
    print('%5d| %s' % (i + 1, ls[i][:260]))

# 3) 全 data 搜 "爱琳一周王城宴会"
print('\n=== 全 data 搜「爱琳一周王城宴会」 ===')
for base in (BASE,):
    for dirpath, dirs, files in os.walk(base):
        for fn in files:
            if not fn.lower().endswith(('.xml', '.txt', '.mint', '.ini', '.data')):
                continue
            pp = os.path.join(dirpath, fn)
            try:
                raw = open(pp, 'rb').read()
            except Exception:
                continue
            t2 = None
            for enc in ('utf-16', 'utf-8'):
                try:
                    c = raw.decode(enc)
                    if enc == 'utf-8' and '\x00' in c[:40]:
                        continue
                    t2 = c
                    break
                except Exception:
                    continue
            if t2 and '爱琳一周王城宴会' in t2:
                print('  ', pp.replace(base, '..'))
