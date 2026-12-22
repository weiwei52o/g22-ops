# -*- coding: utf-8 -*-
import re
p = r"D:\g22\_newshop\server\GameServer64_ch1\data\db\Balance.data"
b = open(p, "rb").read()
print("size", len(b), "head", b[:24].hex())

def score(s):
    n = sum(1 for ch in s if 32 <= ord(ch) < 127)
    return n / max(1, len(s))

cands = {
    "utf-16-le": b.decode("utf-16-le", errors="ignore"),
    "utf-16-be": b.decode("utf-16-be", errors="ignore"),
    "swap(be->le)": b.decode("utf-16-be", errors="ignore").encode("utf-16-le", errors="ignore").decode("utf-16-le", errors="ignore"),
    "utf-8": b.decode("utf-8", errors="ignore"),
}
for k, t in cands.items():
    print(k, "printable=%.3f" % score(t), repr(t[:60]))

# 选最好的
best = max(cands.items(), key=lambda kv: score(kv[1]))
print("\nBEST:", best[0])
t = best[1]
# 提取 BalanceFactor.xxx 名字
names = re.findall(r"[A-Za-z_]+(?:[._][A-Za-z0-9_]+)*", t)
names = [n for n in names if len(n) > 6]
seen = []
for n in names:
    if n not in seen:
        seen.append(n)
print("名字串 %d 个" % len(seen))
for n in seen[:120]:
    print("   ", n)
