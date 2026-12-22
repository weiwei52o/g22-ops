import io
for p in [r"D:\G22_PROJECT_MEMORY\03_修改变更记录.md", r"D:\g20s2\docs\G20魔改知识档案.md"]:
    t=io.open(p,encoding="utf-8").read()
    print("=== %s  %d 字符"%(p,len(t)))
    lines=t.split("\n")
    heads=[l for l in lines if l.startswith("## ") or l.startswith("### CHG") or l.startswith("## CHG")]
    for h in heads[-6:]: print("   ",h[:110])
