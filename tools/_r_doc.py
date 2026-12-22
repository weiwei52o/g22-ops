import io
p=r"D:\g20s2\docs\G20魔改知识档案.md"
t=io.open(p,encoding="utf-8-sig").read()
print("LEN",len(t))
lines=t.split("\n")
print("总行数",len(lines))
print("--- 最后 25 行 ---")
print("\n".join(lines[-25:]))
