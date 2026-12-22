import io
p=r"D:\G22_PROJECT_MEMORY\09_待办与后续计划.md"
t=io.open(p,encoding="utf-8").read()
i=t.find("当前真正待办")
print(t[i-200:i+2200])
