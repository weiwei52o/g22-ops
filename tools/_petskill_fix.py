# -*- coding: utf-8 -*-
import re, subprocess, os, sys, collections

XML = r'D:\g22\server_yd\server\GameServer64_ch1\data\db\pet\PetSkillTable.xml'
SQLCMD = r'C:\Program Files\Microsoft SQL Server\Client SDK\ODBC\180\Tools\Binn\SQLCMD.EXE'

def sql(q):
    p = subprocess.run([SQLCMD, '-S', r'.\SQLEXPRESS', '-E', '-C', '-h', '-1', '-W', '-s', '|', '-d', 'mabinogi', '-Q', 'SET NOCOUNT ON;' + q],
                       capture_output=True)
    out = p.stdout.decode('utf-8', 'replace')
    rows = []
    for line in out.splitlines():
        line = line.strip()
        if not line or line.startswith('(') or line.startswith('\u6d88\u606f'):
            continue
        rows.append(line.split('|'))
    return rows

# 1. parse PetSkillTable.xml
print('解析 PetSkillTable.xml ...')
txt = open(XML, 'r', encoding='utf-16').read()
rank_cols = ['Lv0_T','Lv1_F','Lv2_E','Lv3_D','Lv4_C','Lv5_B','Lv6_A','Lv7_9','Lv8_8','Lv9_7','Lv10_6','Lv11_5','Lv12_4','Lv13_3','Lv14_2','Lv15_1']
table = {}
for m in re.finditer(r'<Pet\s+ID\s*=\s*"(\d+)"\s*>(.*?)</Pet>', txt, re.S):
    race = int(m.group(1))
    body = m.group(2)
    skills = []
    for sm in re.finditer(r'<Skill\s+Skill_ID\s*=\s*"(-?\d+)"(.*?)/>', body, re.S):
        sid = int(sm.group(1))
        attrs = dict(re.findall(r'(\w+)\s*=\s*"(-?\d+)"', sm.group(2)))
        thr = [int(attrs.get(c, 999)) for c in rank_cols]
        skills.append((sid, thr))
    table[race] = skills
print('种族数:', len(table))

def rank_at(thr, lv):
    best = None
    for i, t in enumerate(thr):
        if t <= lv:
            best = i
    return best

# 2. mode flag per skill from DB
flagrows = sql("SELECT CAST(skill AS varchar(20)), CAST(flag AS varchar(20)), COUNT(*) AS n FROM dbo.pet_skill GROUP BY skill, flag")
per_skill = collections.defaultdict(list)
for r in flagrows:
    if len(r) < 3:
        continue
    per_skill[int(r[0])].append((int(r[2]), int(r[1])))
mode_flag = {k: sorted(v, reverse=True)[0][1] for k, v in per_skill.items()}
print('有 flag 参考的技能数:', len(mode_flag))

# 3. verification mode: compare computed profile vs DB for healthy pets
if '--verify' in sys.argv:
    pets = sql("SELECT CAST(id AS bigint), CAST(type AS varchar(20)), CAST(level AS varchar(10)) FROM dbo.pet p WHERE p.level=1 AND EXISTS(SELECT 1 FROM dbo.pet_skill s WHERE s.id=p.id)")
    actual = sql("SELECT CAST(id AS bigint), CAST(skill AS varchar(20)), CAST(level AS varchar(10)), CAST(flag AS varchar(20)) FROM dbo.pet_skill")
    bypet = collections.defaultdict(dict)
    for r in actual:
        if len(r) < 4:
            continue
        bypet[int(r[0])][int(r[1])] = (int(r[2]), int(r[3]))
    ok = bad = skipped = 0
    details = []
    for r in pets:
        pid, race, lv = int(r[0]), int(r[1]), int(r[2])
        if race not in table:
            skipped += 1
            continue
        exp = {}
        for sid, thr in table[race]:
            k = rank_at(thr, lv)
            if k is None:
                continue
            exp[sid] = k
        act = bypet.get(pid, {})
        if set(exp.keys()) == set(act.keys()) and all(exp[s] == act[s][0] for s in exp):
            ok += 1
        else:
            bad += 1
            if len(details) < 8:
                details.append((pid, race, sorted(exp.items()), sorted((k, v[0]) for k, v in act.items())))
    print('验证: 一致 %d / 不一致 %d / 无表 %d' % (ok, bad, skipped))
    for d in details:
        print('  差异 pid=%s race=%s' % (d[0], d[1]))
        print('    期望', d[2])
        print('    实际', d[3])
    sys.exit(0)

# 4. generate inserts for missing pets
missing = sql("SELECT CAST(p.id AS bigint), CAST(p.type AS varchar(20)), CAST(p.level AS varchar(10)) FROM dbo.pet p WHERE NOT EXISTS(SELECT 1 FROM dbo.pet_skill s WHERE s.id=p.id)")
lines = ["SET NOCOUNT ON;", "BEGIN TRAN;"]
cnt_pet = cnt_row = 0
no_tbl = []
for r in missing:
    pid, race, lv = int(r[0]), int(r[1]), int(r[2])
    if race not in table:
        no_tbl.append((pid, race))
        continue
    got = False
    for sid, thr in table[race]:
        k = rank_at(thr, lv)
        if k is None:
            continue
        fl = mode_flag.get(sid, 0)
        lines.append("INSERT INTO dbo.pet_skill (id, skill, level, flag) VALUES (%d, %d, %d, %d);" % (pid, sid, k, fl))
        cnt_row += 1
        got = True
    if got:
        cnt_pet += 1
lines.append("COMMIT;")
lines.append("SELECT COUNT(*) AS still_missing FROM dbo.pet p WHERE NOT EXISTS(SELECT 1 FROM dbo.pet_skill s WHERE s.id=p.id);")
open(r'D:\g22\_tools\_petskill_fill_b.sql', 'w', encoding='utf-8').write('\n'.join(lines))
print('生成 SQL: 宠物 %d 只 / 技能行 %d 条；无种族表 %d 只 -> %s' % (cnt_pet, cnt_row, len(no_tbl), no_tbl[:10]))
