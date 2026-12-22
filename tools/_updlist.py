import io
p=r"D:\g22\_newshop\server\_master\Launcher\files.txt"
old="df634899340b106c54efcc92f6c3b033cfd50815b1084343d31838bbbe76deaa"
new="ae9d8da20a205dc2d5278ce78f966a7cc8a629c426ca6f17878a7be437431fe4"
s=io.open(p,encoding="utf-8").read()
n=s.count(old)
s2=s.replace(old,new)
io.open(p,"w",encoding="utf-8",newline="\n").write(s2)
print("替换", n, "处; 行数", len(s2.split("\n")))
for ln in s2.split("\n"):
    if "G22Launcher.exe|" in ln: print("  ", ln)
