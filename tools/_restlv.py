# -*- coding: utf-8 -*-
import re, io
def rd(p):
    raw=open(p,"rb").read()
    return (raw.decode("utf-16") if raw[:2] in (b"\xff\xfe",b"\xfe\xff") else raw.decode("utf-8-sig"))
p=r"D:\g22\_tools\_pkx\skillleveldescription.xml"
s=rd(p)
print("Training 出现:", s.count("Training"), " TrainingCondition:", s.count("TrainingCondition"))
# 找 Rest / EggCollecting 节点
for key in ["<Rest", "<Egg", "EggCollecting"]:
    idx=[m.start() for m in re.finditer(re.escape(key), s)][:3]
    print(key, "命中", len(idx), idx[:3])
i=s.find("<Rest")
if i>=0:
    io.open(r"D:\g22\_tools\_pkx\rest_lv.txt","w",encoding="utf-8").write(s[i:i+6000])
    print(s[i:i+3000])
