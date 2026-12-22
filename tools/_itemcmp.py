# -*- coding: utf-8 -*-
"""对比客户端 pack 与服务端 itemdb 的道具 ID 集合（找客户端缺失的道具）。"""
import sys, os, struct, zlib, re, time
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
import patch_pack as pp

HEADER_LEN = 544

def walk(lb, count):
    p = 0; out = []
    for _ in range(count):
        nt = lb[p]; p += 1
        if nt <= 3:
            size = 0x10 * (nt + 1); name = lb[p:p+size-1]; p += size-1
        elif nt == 4:
            name = lb[p:p+0x5F]; p += 0x5F
        elif nt == 5:
            size = struct.unpack_from('<I', lb, p)[0]; p += 4
            name = lb[p:p+size]; p += size
        else:
            raise ValueError('bad nt')
        out.append((name.split(b'\0')[0].decode('utf-8', 'replace'), p))
        p += 64
    return out

pack = r'D:\MabinogiPotato\package\470_SQ.pack'
t0 = time.time()
f = open(pack, 'rb')
hdr = f.read(HEADER_LEN)
count, list_len, blank, data_len = struct.unpack_from('<iiIi', hdr, 512)
lb = f.read(list_len)
ents = dict((n.lower(), p) for n, p in walk(lb, count))
pos = ents['db\\itemdb.xml']
seed, zero, off, cs, us, fl = struct.unpack_from('<IIIIII', lb, pos)
print('pack itemdb: off=%d csize=%d usize=%d' % (off, cs, us))
f.seek(HEADER_LEN + list_len + off)
raw = f.read(cs)
f.close()
txt = zlib.decompress(pp.mt_crypt(raw, seed)).decode('utf-16')
print('解出 %d 字符, %.1fs' % (len(txt), time.time() - t0))

pat = re.compile(r'<Mabi_Item ID="(\d+)"')
cli = set(pat.findall(txt))
print('客户端道具 %d 个' % len(cli))
del txt

srv_p = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml'
b = open(srv_p, 'rb').read()
st = b.decode('utf-8-sig', 'replace') if b[:3] == b'\xef\xbb\xbf' else b.decode('utf-8', 'replace')
srv = set(pat.findall(st))
print('服务端道具 %d 个  (%.1fs)' % (len(srv), time.time() - t0))

only_srv = sorted(srv - cli, key=int)
only_cli = sorted(cli - srv, key=int)
print('\n服务端有 / 客户端没有: %d 个' % len(only_srv))
print('  ' + ', '.join(only_srv[:60]))
print('\n客户端有 / 服务端没有: %d 个' % len(only_cli))
print('  ' + ', '.join(only_cli[:40]))

# 对缺失道具抓出名字，便于判断严重程度
if only_srv:
    print('\n=== 客户端缺失的道具（名称）===')
    lines = st.split('<Mabi_Item ')
    shown = 0
    for ln in lines:
        m = re.match(r'ID="(\d+)"', ln)
        if m and m.group(1) in set(only_srv):
            nm = re.search(r'Text_Name0="([^"]*)"', ln)
            print('  %-10s %s' % (m.group(1), nm.group(1) if nm else '?'))
            shown += 1
            if shown >= 40: break
