import io,re
p=r"D:\g22\_newshop\server\GameServer64_ch1\data\local\xml\SkillLevelDescription.china.txt.bak_1x"
t=io.open(p,"r",encoding="utf-16").read()
lines=t.splitlines()
i=[k for k,l in enumerate(lines) if l.startswith("15295\t")][0]
print("原版 E 级:", lines[i].split("\t",1)[1])
p2=r"D:\g22\_newshop\server\GameServer64_ch1\data\local\xml\SkillLevelDescription.china.txt"
t2=io.open(p2,"r",encoding="utf-16").read().splitlines()
j=[k for k,l in enumerate(t2) if l.startswith("15295\t")][0]
print("现在 E 级:", t2[j].split("\t",1)[1])
