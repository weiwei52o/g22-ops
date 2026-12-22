# -*- coding: utf-8 -*-
import struct, os, sys

HEADER_LEN = 544

def list_entries(path):
    f = open(path, 'rb')
    hdr = f.read(HEADER_LEN)
    if hdr[:4] != b'PACK':
        return None
    (sig, fmt, packver, fcount, ft1, ft2) = struct.unpack_from('<4siiiqQ', hdr, 0)
    list_count, list_len, blank_len, data_len = struct.unpack_from('<iiii', hdr, 512)
    lb = f.read(list_len)
    p = 0
    out = []
    for _ in range(list_count):
        nt = lb[p]; p += 1
        if nt <= 3:
            size = 0x10 * (nt + 1)
            raw = lb[p:p + size - 1]; p += size - 1
        elif nt == 4:
            raw = lb[p:p + 0x5F]; p += 0x5F
        elif nt == 5:
            size = struct.unpack_from('<I', lb, p)[0]; p += 4
            raw = lb[p:p + size]; p += size
        else:
            f.close(); return None
        name = raw.split(b'\0')[0].decode('utf-8', 'replace')
        seed, zero, off, csize, usize, flag = struct.unpack_from('<IIIIII', lb, p)
        p += 24
        p += 40
        out.append(dict(name=name, seed=seed, off=off, csize=csize, usize=usize, flag=flag))
    f.close()
    return dict(fmt=fmt, entries=out, data_start=HEADER_LEN + list_len)

for pk in sys.argv[1:]:
    r = list_entries(pk)
    if r is None:
        print(pk, '-> 非标准 PACK 或异常')
        continue
    hits = [e for e in r['entries'] if 'skillleveldescription' in e['name'].lower()]
    print(os.path.basename(pk), '条目', len(r['entries']), 'fmt', r['fmt'], '命中技能表', len(hits))
    for e in hits:
        print('   ', e['name'], 'usize', e['usize'], 'off', e['off'], 'csize', e['csize'], 'flag', e['flag'])
