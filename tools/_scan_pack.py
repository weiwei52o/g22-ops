import sys
p = r"D:\MabinogiPotato\package\470_SQ.pack"
data = open(p,'rb').read()
print("pack size:", len(data))
for name, pat in [("utf8", b"SkillLevelDescription"), ("utf16", "SkillLevelDescription".encode("utf-16-le"))]:
    idx = 0; hits = []
    while True:
        i = data.find(pat, idx)
        if i < 0: break
        hits.append(i); idx = i+1
        if len(hits) > 40: break
    print(name, "hits:", len(hits), hits[:10])
# 顺便看 pack 头部
print("head:", data[:32].hex())
