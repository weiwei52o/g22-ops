# -*- coding: utf-8 -*-
import struct, zlib, sys, os
sys.path.insert(0, r'D:\g22\_tools\pack_tools')
from patch_pack import mt_crypt

PACK = r'D:\MabinogiPotato\package\470_SQ.pack'
HEADER_LEN = 544
OUT = r'D:\g22\_origshop\_cmp'

def parse(path):
    f = open(path, 'rb')
    hdr = f.read(HEADER_LEN)
    sig, fmt, packver, fcount, ft1, ft2 = struct.unpack_from('<4siiiqQ', hdr, 0)
    list_count, list_len, blank_len, data_len = struct.unpack_from('<iiii', hdr, 512)
    lb = f.read(list_len); f.close()
    ds = HEADER_LEN + list_len
    ents = []; p = 0
    for _ in range(list_count):
        nt = lb[p]; p += 1
        if nt <= 3:
            size = 0x10 * (nt + 1); raw = lb[p:p + size - 1]; p += size - 1
        elif nt == 4:
            raw = lb[p:p + 0x5F]; p += 0x5F
        elif nt == 5:
            size = struct.unpack_from('<I', lb, p)[0]; p += 4
            raw = lb[p:p + size]; p += size
        else:
            raise SystemExit('bad nt')
        name = raw.split(b'\0')[0].decode('utf-8', 'replace')
        seed, zero, off, csize, usize, flag = struct.unpack_from('<IIIIII', lb, p)
        p += 64
        ents.append((name, seed, off, csize, usize, flag))
    return ds, ents

def read_one(ds, ent):
    name, seed, off, csize, usize, flag = ent
    with open(PACK, 'rb') as fh:
        fh.seek(ds + off); raw = fh.read(csize)
    for att in ('crypt', 'plain'):
        try:
            return zlib.decompress(mt_crypt(raw, seed) if att == 'crypt' else raw)
        except Exception:
            pass
    return None

def load(path):
    b = open(path, 'rb').read()
    if b[:2] == b'\xff\xfe':
        return b[2:].decode('utf-16-le', 'replace')
    for enc in ('utf-16', 'utf-8-sig', 'utf-8', 'cp949', 'gbk'):
        try:
            t = b.decode(enc)
            if '\t' in t or len(t) > 200:
                return t
        except Exception:
            pass
    return b.decode('latin-1')

def ids_from(text):
    s = set()
    for line in text.splitlines():
        if not line or line.startswith('#'):
            continue
        i = line.find('\t')
        if i <= 0:
            continue
        k = line[:i].strip()
        if k.isdigit():
            s.add(int(k))
    return s

os.makedirs(OUT, exist_ok=True)
ds, ents = parse(PACK)
low = {e[0].lower().replace('/', '\\'): e for e in ents}

def dump(key, outname):
    e = low.get(key)
    if not e:
        print('缺', key); return None
    c = read_one(ds, e)
    if c is None:
        print('解压失败', key); return None
    fp = os.path.join(OUT, outname)
    open(fp, 'wb').write(c)
    print('导出 %-38s %10d B' % (key, len(c)))
    return fp

pi_path = dump('local\\xml\\itemdb.china.txt', 'pack_ItemDB.china.txt')
pn_path = dump('local\\script\\npc.china.txt', 'pack_npc.china.txt')

srv_i = r'D:\g22\server_yd\server\GameServer64_ch1\data\local\xml\ItemDB.china.txt'
cli_i = r'D:\MabinogiPotato\data\local\xml\ItemDB.china.txt'
srv_n = r'D:\g22\server_yd\server\GameServer64_ch1\data\local\script\npc.china.txt'
cli_n = r'D:\MabinogiPotato\data\local\script\npc.china.txt'

if pi_path and os.path.exists(srv_i):
    P = ids_from(load(pi_path))
    S = ids_from(load(srv_i))
    C = ids_from(load(cli_i))
    print('\n[ItemDB] pack=%d 服务端=%d 客户端data=%d' % (len(P), len(S), len(C)))
    a = sorted(P - S); b = sorted(S - P)
    print('  pack有服务端没有: %d 个' % len(a))
    print('    ', a[:40])
    print('  服务端有pack没有: %d 个' % len(b))
    print('    ', b[:40])
    print('  pack有data没有: %d / data有pack没有: %d' % (len(P - C), len(C - P)))

# NPC 脚本：比较 NPC ID（行首数字）
def npc_ids(text):
    s = set()
    for line in text.splitlines():
        t = line.split('\t')
        if t and t[0].strip().isdigit():
            s.add(int(t[0]))
    return s

if pn_path or True:
    n_srv = npc_ids(load(srv_n)) if os.path.exists(srv_n) else set()
    n_cli = npc_ids(load(cli_n)) if os.path.exists(cli_n) else set()
    print('\n[npc.china.txt] 服务端 NPC ID=%d 客户端data NPC ID=%d' % (len(n_srv), len(n_cli)))
    print('  客户端多: %d %s' % (len(n_cli - n_srv), sorted(n_cli - n_srv)[:20]))
    print('  服务端多: %d %s' % (len(n_srv - n_cli), sorted(n_srv - n_cli)[:20]))
