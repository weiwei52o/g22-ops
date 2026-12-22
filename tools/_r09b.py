import io
p=r"D:\G22_PROJECT_MEMORY\09_待办与后续计划.md"
t=io.open(p,encoding="utf-8").read()
print("LEN",len(t))
for key in ("待办","TODO-20261206","##"):
    print(key, t.find(key))
print(t[:1800])
