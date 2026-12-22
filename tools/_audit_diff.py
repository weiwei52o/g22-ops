# -*- coding: utf-8 -*-
"""Line-diff the 10 size-mismatched files: package original vs live."""
import difflib, os

SRC = r'D:\g22\_compare_orig\srv2'
LIVE = r'D:\g22\server_yd\server\GameServer64_ch1'
OUT = r'D:\g22\_tools\_audit'

pairs = [
    (r'ServerInfo.ini', r'ServerInfo.ini'),
    (r'data\db\CompensationTable.xml', r'data\db\CompensationTable.xml'),
    (r'data\db\NPC.xml', r'data\db\NPC.xml'),
    (r'data\db\NPCScriptLink_KOR.xml', r'data\db\NPCScriptLink_KOR.xml'),
    (r'data\db\RecordBook\RecordBookQuest.xml', r'data\db\RecordBook\RecordBookQuest.xml'),
    (r'data\db\UrlsServer.xml', r'data\db\UrlsServer.xml'),
    (r'data\db\urls.xml', r'data\db\urls.xml'),
    (r'data\local\xml\SkillLevelDescription.china.txt', r'data\local\xml\SkillLevelDescription.china.txt'),
    (r'data\local\xml\recordbookquest.china.txt', r'data\local\xml\recordbookquest.china.txt'),
]

def read(p):
    for enc in ('utf-8-sig', 'utf-16', 'cp949', 'latin-1'):
        try:
            with open(p, 'r', encoding=enc) as f:
                return f.read().splitlines(), enc
        except Exception:
            continue
    return [], None

report = []
for rel, liveRel in pairs:
    a_path = os.path.join(SRC, os.path.basename(rel))
    b_path = os.path.join(LIVE, liveRel)
    if not os.path.exists(a_path):
        report.append(f'### {rel}\n  [原包文件未提取]\n')
        continue
    a, ea = read(a_path)
    b, eb = read(b_path)
    sm = difflib.SequenceMatcher(None, a, b)
    added = removed = 0
    samples = []
    for tag, i1, i2, j1, j2 in sm.get_opcodes():
        if tag == 'equal':
            continue
        if tag in ('replace', 'delete'):
            removed += i2 - i1
            for ln in a[i1:i2][:2]:
                samples.append(('原包', ln.strip()[:150]))
        if tag in ('replace', 'insert'):
            added += j2 - j1
            for ln in b[j1:j2][:2]:
                samples.append(('现网', ln.strip()[:150]))
    hdr = f'### {rel}\n  原包 {len(a)} 行 / 现网 {len(b)} 行  删 {removed} 行  增 {added} 行'
    body = '\n'.join(f'   [{w}] {t}' for w, t in samples[:14])
    report.append(hdr + '\n' + body + '\n')

txt = '\n'.join(report)
print(txt)
with open(os.path.join(OUT, 'diff_report.txt'), 'w', encoding='utf-8') as f:
    f.write(txt)
