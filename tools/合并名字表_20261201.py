# -*- coding: utf-8 -*-
r"""重建客户端名字表 Race.china.txt（UTF-16LE + CRLF）。
以包内 race.china.txt 的原始行序为底（一行不改、不删空值行），
再追加本地独有的键，最后补 3 条无译名宠物。输出到 data\local\xml\Race.china.txt。
"""
import os, shutil

LOCAL = r'D:\MabinogiPotato\data\local\xml\Race.china.txt'
LOCAL_BAK = r'D:\g22\_tools\_petrebirth_backup\v1226_names_20261201\Race.china.txt.bak'
PACK  = r'D:\g22\_tools\_extract\race.china.pack.txt'
OUT   = r'D:\g22\_tools\_modified\Race.china_merged_20261201.txt'

MANUAL = {'5570': '冰霜巨龙', '5571': '传送术小恶魔', '5923': '主厨的马车'}


def read_text(path):
    raw = open(path, 'rb').read()
    if raw[:2] == b'\xff\xfe':
        return raw.decode('utf-16')
    if raw[:3] == b'\xef\xbb\xbf':
        return raw[3:].decode('utf-8')
    return raw.decode('utf-8')


def key_of(line):
    return line.split('\t', 1)[0].strip() if '\t' in line else None


pack_lines = [ln for ln in read_text(PACK).replace('\r\n', '\n').split('\n')]
while pack_lines and pack_lines[-1].strip() == '':
    pack_lines.pop()
local_lines = [ln for ln in read_text(LOCAL_BAK).replace('\r\n', '\n').split('\n') if '\t' in ln]

seen = set()
for ln in pack_lines:
    k = key_of(ln)
    if k:
        seen.add(k)

out = list(pack_lines)
added_local = 0
for ln in local_lines:
    k = key_of(ln)
    if k and k not in seen:
        out.append(ln.rstrip())
        seen.add(k)
        added_local += 1

added_manual = 0
for k, v in MANUAL.items():
    if k not in seen:
        out.append('%s\t%s' % (k, v))
        seen.add(k)
        added_manual += 1

data = ('\r\n'.join(out) + '\r\n').encode('utf-16')
os.makedirs(os.path.dirname(OUT), exist_ok=True)
os.makedirs(os.path.dirname(LOCAL_BAK), exist_ok=True)
if not os.path.exists(LOCAL_BAK):
    shutil.copy2(LOCAL, LOCAL_BAK)
open(OUT, 'wb').write(data)
shutil.copy2(OUT, LOCAL)
print('包内 %d 行 ；本地 %d 行 ；合并 %d 行（本地独有 %d，人工 %d）'
      % (len(pack_lines), len(local_lines), len(out), added_local, added_manual))
print('%s %d B' % (OUT, len(data)))
print('已放置 %s %d B' % (LOCAL, os.path.getsize(LOCAL)))
print('回滚备份 %s' % LOCAL_BAK)

