# -*- coding: utf-8 -*-
import io,re,math,zlib,sys
sys.path.insert(0, r"D:\g22\_tools\pack_tools")
import patch_pack as pp
p=r"D:\g22\_newshop\server\GameServer64_ch1\data\local\xml\SkillLevelDescription.china.txt.bak_1x"
t=io.open(p,"r",encoding="utf-16").read()
PAT=re.compile(r'add\(\s*([0-9]+(?:\.[0-9]+)?)\s*,\s*([0-9]+)\s*,')
def fmt(v):
    s=f'{v:.4f}'.rstrip('0').rstrip('.')
    return s if s else '0'
def clen(s):
    return len(pp.mt_crypt(zlib.compress(s.encode("utf-16"),9),240822))
def build(rate):
    def repl(m):
        ov=float(m.group(1)); on=int(m.group(2)); total=ov*on
        nv=round(ov*rate,4)
        if nv<0.0001: nv=0.0001
        nn=math.ceil(on/rate); need=math.ceil(total/nv-1e-9)
        if need>nn: nn=need
        if nn>32767: nn=32767; nv=math.ceil(total/nn*10000)/10000
        if nv*nn+1e-9<total: nn=math.ceil(total/nv-1e-9)
        return f'add({fmt(nv)}, {nn},'
    return PAT.sub(repl,t)
def jump_counts(txt):
    lines=txt.splitlines()
    s=[i for i,l in enumerate(lines) if l.startswith("15294\t")][0]
    rows=[]
    for i in range(s,len(lines)):
        b=lines[i].split("\t",1)[1] if "\t" in lines[i] else ""
        if not b.startswith("add("): break
        rows.append([(float(m.group(1)),int(m.group(2))) for m in re.finditer(r'add\(\s*([\d.]+)\s*,\s*(\d+)\s*,',b)])
    def mc(items,need=100.0):
        got=0.0;c=0
        for v,n in sorted(items,key=lambda x:-x[0]):
            if got>=need: break
            k=min(n,int(math.ceil((need-got)/v-1e-9)))
            if k>0: got+=k*v; c+=k
        return c
    e=mc(rows[1]); tot=sum(mc(rows[i]) for i in range(1,14))
    return rows[1], e, tot
for r in (0.5,0.45,0.4,0.35,0.3):
    txt=build(r); sz=len(txt.encode("utf-16")); cz=clen(txt)
    items,e,tot=jump_counts(txt)
    desc=" + ".join(f"{v:g}x{n}" for v,n in items)
    print(f"rate {r:<5} size {sz:>9} B  packed {cz:>7} B  fit(321809)={cz<=321809}  跳斩E[{desc}] E→1最少 {tot} 次")
