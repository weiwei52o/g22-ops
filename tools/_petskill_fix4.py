# -*- coding: utf-8 -*-
import re, subprocess, sys, collections

XML = r'D:\g22\server_yd\server\GameServer64_ch1\data\db\pet\PetSkillTable.xml'
SQLCMD = r'C:\Program Files\Microsoft SQL Server\Client SDK\ODBC\180\Tools\Binn\SQLCMD.EXE'

def sql(q):
    p = subprocess.run([SQLCMD, '-S', r'.\SQLEXPRESS', '-E', '-C', '-h', '-1', '-W', '-s', '|', '-d', 'mabinogi', '-Q', 'SET NOCOUNT ON;' + q],
                       capture_output=True)
    out = p.stdout.decode('utf-8', 'replace')
    rows = []
    for line in out.splitlines():
        line = line.strip()
        if not line or line.startswith('('):
            continue
        rows.append(line.split('|'))
    return rows

txt = open(XML, 'r', encoding='utf-16').read()
rank_cols = ['Lv0_T','Lv1_F','Lv2_E','Lv3_D','Lv4_C','Lv5_B','Lv6_A','Lv7_9','Lv8_8','Lv9_7','Lv10_6','Lv11_5','Lv12_4','Lv13_3','Lv14_2','Lv15_1']
table = {}
for m in re.finditer(r'<Pet\s+ID\s*=\s*"(\d+)"\s*>(.*?)</Pet>', txt, re.S):
    race = int(m.group(1))
    skills = {}
    for sm in re.finditer(r'<Skill\s+Skill_ID\s*=\s*"(-?\d+)"(.*?)/>', m.group(2), re.S):
        sid = int(sm.group(1))
        attrs = dict(re.findall(r'(\w+)\s*=\s*"(-?\d+)"', sm.group(2)))
        skills[sid] = [int(attrs.get(c, 999)) for c in rank_cols]
    table[race] = skills

def rank_at(thr, lv):
    best = None
    for i, t in enumerate(thr):
        if t <= lv:
            best = i
    return best

pets = sql("SELECT CAST(id AS bigint), CAST(type AS varchar(20)), CAST(level AS varchar(10)) FROM dbo.pet")
skill_rows = sql("SELECT CAST(id AS bigint), CAST(skill AS varchar(20)), CAST(level AS varchar(10)), CAST(flag AS varchar(20)) FROM dbo.pet_skill")
bypet = collections.defaultdict(list)
for r in skill_rows:
    if len(r) < 4:
        continue
    bypet[int(r[0])].append((int(r[1]), int(r[2]), int(r[3])))
pet_info = {int(r[0]): (int(r[1]), int(r[2])) for r in pets}

# per-skill majority flag (fallback)
flags = collections.defaultdict(collections.Counter)
for pid, rows in bypet.items():
    for sk, lv, fl in rows:
        flags[sk][fl] += 1
mode_flag = {sk: c.most_common(1)[0][0] for sk, c in flags.items()}

donors_by_race = collections.defaultdict(list)
for pid, rows in bypet.items():
    race, lv = pet_info[pid]
    donors_by_race[race].append((pid, lv))

missing = [pid for pid in pet_info if not bypet.get(pid)]
lines = ["SET NOCOUNT ON;", "BEGIN TRAN;"]
stat = collections.Counter()
uncovered = []
rows_total = 0
for pid in missing:
    race, lv = pet_info[pid]
    rows_out = []
    dlist = donors_by_race.get(race)
    if dlist:
        # 优先同等级供体
        dlist_sorted = sorted(dlist, key=lambda x: (abs(x[1] - lv), x[0]))
        donor, dlv = dlist_sorted[0]
        for sk, slv, fl in bypet[donor]:
            if race in table and sk in table[race]:
                k = rank_at(table[race][sk], lv)
                if k is None:
                    continue
                rows_out.append((sk, k, fl))
            else:
                rows_out.append((sk, slv, fl))
        stat['from_same_race_donor'] += 1
    elif race in table:
        for sk, thr in table[race].items():
            k = rank_at(thr, lv)
            if k is None:
                continue
            rows_out.append((sk, k, mode_flag.get(sk, 0)))
        stat['from_xml_only'] += 1
    else:
        uncovered.append((pid, race, lv))
        continue
    seen = set()
    for sk, slv, fl in rows_out:
        if sk in seen:
            continue
        if sk > 32767 or sk < -32768:
            continue
        seen.add(sk)
        lines.append("INSERT INTO dbo.pet_skill (id, skill, level, flag) VALUES (%d, %d, %d, %d);" % (pid, sk, slv, fl))
        rows_total += 1

lines.append("COMMIT;")
lines.append("SELECT COUNT(*) AS still_missing FROM dbo.pet p WHERE NOT EXISTS(SELECT 1 FROM dbo.pet_skill s WHERE s.id=p.id);")
open(r'D:\g22\_tools\_petskill_fill_c.sql', 'w', encoding='utf-8').write('\n'.join(lines))
print('覆盖方式: %s' % dict(stat))
print('生成行数: %d' % rows_total)
print('仍无方案: %d 只 %s' % (len(uncovered), uncovered))

