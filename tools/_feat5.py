p=r'D:\MabinogiPotato\features.xml.compiled'
b=open(p,'rb').read()
pats = {
 'Tutorial(xor80)': bytes([0xD4,0xF5,0xF4,0xEF,0xF2,0xE9,0xE1,0xEC]),
}
for k,v in pats.items():
    i=b.find(v); print(k,'hit',i)
    j=b.find(v[::-1]); print(k,'rev hit',j)
# 也试直接 ascii
for w in ('Tutorial','Renewal','gfTutorial'):
    print(w, b.count(w.encode()), b.count(bytes([x^0x80 for x in w.encode()])))
