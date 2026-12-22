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
    skills = []
    for sm in re.finditer(r'<Skill\s+Skill_ID\s*=\s*"(-?\d+)"(.*?)/>', m.group(2), re.S):
        sid = int(sm.group(1))
        attrs = dict(re.findall(r'(\w+)\s*=\s*"(-?\d+)"', sm.group(2)))
        skills.append((sid, [int(attrs.get(c, 999)) for c in rank_cols]))
    table[race] = skills

def rank_at(thr, lv):
    best = None
    for i, t in enumerate(thr):
        if t <= lv:
            best = i
    return best

def profile(race, lv):
    if race not in table:
        return None
    out = []
    for sid, thr in table[race]:
        k = rank_at(thr, lv)
        if k is not None:
            out.append((sid, k))
    return tuple(sorted(out))

# donors: healthy pets -> their own XML profile signature
pets = sql("SELECT CAST(id AS bigint), CAST(type AS varchar(20)), CAST(level AS varchar(10)) FROM dbo.pet")
skill_rows = sql("SELECT CAST(id AS bigint), CAST(skill AS varchar(20)), CAST(level AS varchar(10)), CAST(flag AS varchar(20)) FROM dbo.pet_skill")
bypet = collections.defaultdict(list)
for r in skill_rows:
    if len(r) < 4:
        continue
    bypet[int(r[0])].append((int(r[1]), int(r[2]), int(r[3])))

donors = collections.defaultdict(list)   # signature -> list of pet ids
pet_info = {}
for r in pets:
    pid, race, lv = int(r[0]), int(r[1]), int(r[2])
    pet_info[pid] = (race, lv)
    if bypet.get(pid):
        sig = profile(race, lv)
        if sig is not None:
            donors[sig].append(pid)

missing = [pid for pid in pet_info if not bypet.get(pid)]
print('缺技能宠物: %d 只' % len(missing))

lines = ["SET NOCOUNT ON;", "BEGIN TRAN;"]
cov = collections.Counter()
uncovered = []
rows_total = 0
for pid in missing:
    race, lv = pet_info[pid]
    sig = profile(race, lv)
    donor = None
    if sig is not None and donors.get(sig):
        # 优先同种族
        same = [d for d in donors[sig] if pet_info[d][0] == race]
        donor = (same or donors[sig])[0]
    if donor is None:
        uncovered.append((pid, race, lv))
        continue
    cov['copy_from_same_race' if pet_info[donor][0] == race else 'copy_from_other_race'] += 1
    for sk, sfl, fl in bypet[donor]:
        lines.append("INSERT INTO dbo.pet_skill (id, skill, level, flag) VALUES (%d, %d, %d, %d);" % (pid, sk, sfl, fl))
        rows_total += 1

lines.append("COMMIT;")
lines.append("SELECT COUNT(*) AS still_missing FROM dbo.pet p WHERE NOT EXISTS(SELECT 1 FROM dbo.pet_skill s WHERE s.id=p.id);")
open(r'D:\g22\_tools\_petskill_fill_b.sql', 'w', encoding='utf-8').write('\n'.join(lines))
print('覆盖: %s  行数 %d' % (dict(cov), rows_total))
print('仍未覆盖 %d 只: %s' % (len(uncovered), uncovered))
