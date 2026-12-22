# -*- coding: utf-8 -*-
"""G22 技能ID查询：中文名 <-> SkillID <-> 数据库有符号值
用法:
  python skill_id_lookup.py 鸡蛋采集
  python skill_id_lookup.py 55003
  python skill_id_lookup.py -10533
"""
import re, sys, io
SRV = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\Skill\SkillInfo.xml"
CLI = r"D:\MabinogiPotato\data\local\xml\SkillInfo.china.txt"

def load_names():
    m = {}
    raw = open(CLI, "rb").read()
    try:
        text = raw.decode("utf-16")
    except Exception:
        text = raw.decode("gbk", "ignore")
    for line in text.splitlines():
            p = line.rstrip("\r\n").split("\t", 1)
            if len(p) == 2 and p[0].isdigit():
                m[int(p[0])] = p[1]
    return m

def load_skills():
    t = io.open(SRV, "rb").read().decode("utf-16-le")
    out = []
    for mt in re.finditer(r"<Skill[^>]*>", t):
        s = mt.group(0)
        sid = re.search(r'SkillID="(\d+)"', s)
        if not sid:
            continue
        name = re.search(r'SkillLocalName="_LT\[xml\.skillinfo\.(\d+)\]"', s)
        en = re.search(r'SkillEngName="([^"]*)"', s)
        out.append((int(sid.group(1)),
                    int(name.group(1)) if name else 0,
                    en.group(1) if en else ""))
    return out

def main():
    if len(sys.argv) < 2:
        print(__doc__); return
    q = sys.argv[1].strip()
    names = load_names()
    skills = load_skills()
    if q.lstrip("-").isdigit():
        v = int(q)
        sid = v + 65536 if v < 0 else v
    else:
        sid = None
        for s in skills:
            cn = names.get(s[1], "")
            if q in cn or q.lower() in s[2].lower():
                sid = s[0]; break
    if sid is None:
        print("没找到:", q); return
    for s in skills:
        if s[0] == sid:
            db = sid - 65536 if sid >= 32768 else sid
            print("SkillID = %d" % sid)
            print("库里值   = %d" % db)
            print("中文名   = %s" % names.get(s[1], "?"))
            print("英文名   = %s" % s[2])
            print("名字文本 = %d" % s[1])
            return
    print("SkillInfo.xml 里没有 SkillID", sid)

if __name__ == "__main__":
    main()


