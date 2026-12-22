# -*- coding: utf-8 -*-
"""把 NpcClient 两个目录的 NPC.xml 里的 3 个 _shangdian 节点删掉（对齐 GameServer_ch1）。"""
import re, os, shutil, hashlib

def rd(p):
    b = open(p, 'rb').read()
    if b[:3] == b'\xef\xbb\xbf': return b[3:].decode('utf-8'), b'\xef\xbb\xbf'
    if b[:2] in (b'\xff\xfe', b'\xfe\xff'):
        return b.decode('utf-16'), b''
    return b.decode('utf-8'), b''

def norm(t):
    t = t.replace('\r\n', '\n').replace('\r', '\n')
    return '\n'.join(x.rstrip() for x in t.split('\n')).strip()

ch1p = r'D:\g22\_newshop\server\GameServer64_ch1\data\db\npc.xml'
ch1, _ = rd(ch1p)

for c in ('NpcClient_ch1', 'NpcClient_house'):
    p = r'D:\g22\_newshop\server\%s\data\db\NPC.xml' % c
    txt, bom = rd(p)
    pat = re.compile(r'[ \t]*<npc name="_shangdian0[123]".*?</npc>\r?\n', re.S)
    new, n = pat.subn('', txt)
    print('\n### %s  删除 %d 个节点  %d -> %d 字符' % (c, n, len(txt), len(new)))
    # 与 ch1 比
    ok = norm(new) == norm(ch1)
    print('    删后与 ch1 内容一致: %s' % ok)
    if not ok:
        import difflib
        d = list(difflib.unified_diff(norm(ch1).splitlines(), norm(new).splitlines(), 'ch1', c, n=1, lineterm=''))
        print('\n'.join(d[:30]))
        print('    ... 共 %d 行差异，暂不写入' % len(d))
        continue
    if n == 0:
        print('    无需改动'); continue
    bak = p + '.bak_housesync_20261206'
    if not os.path.exists(bak):
        shutil.copy2(p, bak)
    # 按原编码写回
    out = (bom + new.encode('utf-8')) if bom else new.encode('utf-16')
    open(p, 'wb').write(out)
    h = hashlib.sha256(open(p, 'rb').read()).hexdigest().upper()
    print('    已写入 %d B  sha=%s' % (os.path.getsize(p), h[:16]))
