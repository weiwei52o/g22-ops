import sys, hashlib

LEFT  = r'D:\g22\server_yd\server'
RIGHT = r'D:\MabinogiG22\G22\G22'
PAIRS = [
    (r'GameServer64_ch1\GameSystemD64.dll', r'GameServer64_ch1\GameSystemD64.dll'),
    (r'GameServer64_ch1\StandardD64.dll',   r'GameServer64_ch1\StandardD64.dll'),
    (r'GameServer64_ch1\SkillD64.dll',      r'GameServer64_ch1\SkillD64.dll'),
]

def load(p):
    with open(p, 'rb') as f:
        return f.read()

def txt(b):
    s = ''.join(chr(c) if 32 <= c < 127 else '.' for c in b)
    return s

for rel_l, rel_r in PAIRS:
    a = load(LEFT + '\\' + rel_l)
    b = load(RIGHT + '\\' + rel_r)
    print('=' * 70)
    print(rel_l)
    print('  size', len(a), len(b), 'same' if len(a) == len(b) else 'DIFF SIZE')
    n = min(len(a), len(b))
    diffs = [i for i in range(n) if a[i] != b[i]]
    print('  diff bytes:', len(diffs))
    # group into ranges
    ranges = []
    for i in diffs:
        if ranges and i - ranges[-1][1] <= 16:
            ranges[-1][1] = i
        else:
            ranges.append([i, i])
    print('  ranges:', len(ranges))
    for s, e in ranges[:40]:
        lo = max(0, s - 24); hi = min(n, e + 25)
        print(f'    @0x{s:X}-0x{e:X} ({e - s + 1}B)')
        print('      运行树:', txt(a[lo:hi]))
        print('      原  包:', txt(b[lo:hi]))
    if len(ranges) > 40:
        print('    ...还有', len(ranges) - 40, '段')
