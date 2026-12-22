# -*- coding: utf-8 -*-
"""features.xml.compiled 解码/重编码（格式来自 Fetitor FeaturesFile.cs）
结构:
 u16 settingCount
   每项: lpString Name, lpString Locale, byte generation, byte season,
         byte (subseason<<2 | test<<0 | dev<<1)
 u16 featureCount
   每项: u32 hash, lpString Default, lpString Enable, lpString Disable,
         [可选] lpString StartTime, lpString EndTime
lpString: u16 length + length 字节（字节 XOR 0x80）
"""
import sys

def read_lp(data, o):
    ln = data[o] | (data[o+1] << 8)
    o += 2
    s = bytes(((b ^ 0x80) & 0xFF) for b in data[o:o+ln]).decode('utf-8', 'ignore')
    return s, o + ln

def parse(path):
    d = open(path, 'rb').read()
    o = 0
    sc = d[o] | (d[o+1] << 8); o += 2
    settings = []
    for _ in range(sc):
        name, o = read_lp(d, o)
        loc, o = read_lp(d, o)
        gen, seas, flags = d[o], d[o+1], d[o+2]; o += 3
        settings.append(dict(name=name, locale=loc, gen=gen, season=seas,
                             subseason=flags >> 2, test=bool(flags & 1), dev=bool(flags & 2)))
    fc = d[o] | (d[o+1] << 8); o += 2
    features = []
    ver = 0
    for j in range(fc):
        h = int.from_bytes(d[o:o+4], 'little'); o += 4
        de, o = read_lp(d, o)
        en, o = read_lp(d, o)
        dis, o = read_lp(d, o)
        if j == 0:
            if int.from_bytes(d[o:o+4], 'little') == 0:
                ver = 1
        st = et = None
        if ver:
            st, o = read_lp(d, o)
            et, o = read_lp(d, o)
        features.append(dict(hash=h, default=de, enable=en, disable=dis, start=st, end=et))
    return dict(settings=settings, features=features, version=ver, consumed=o, total=len(d))

def load_names(path):
    names = {}
    try:
        for line in open(path, encoding='utf-8', errors='ignore'):
            n = line.strip()
            if not n or n.startswith('//'):
                continue
            s = 5381
            for ch in n:
                s = (s * 33 + ord(ch)) & 0xFFFFFFFF
            names[s] = n
    except FileNotFoundError:
        pass
    return names

if __name__ == '__main__':
    p = sys.argv[1]
    names = load_names(sys.argv[2]) if len(sys.argv) > 2 else {}
    r = parse(p)
    print('compiled version =', r['version'], 'settings =', len(r['settings']), 'features =', len(r['features']),
          'consumed =', r['consumed'], '/', r['total'])
    print('--- settings ---')
    for s in r['settings']:
        print('  %-22s locale=%-8s gen=%d season=%d sub=%d test=%s dev=%s' % (s['name'], s['locale'], s['gen'], s['season'], s['subseason'], s['test'], s['dev']))
    print('--- features (前 25) ---')
    for f in r['features'][:25]:
        print('  %08x %-30s d=%-10s e=%-10s x=%-10s' % (f['hash'], names.get(f['hash'], '?'), f['default'][:10], f['enable'][:10], f['disable'][:10]))
