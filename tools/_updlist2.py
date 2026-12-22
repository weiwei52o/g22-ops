import io
old="df634899340b106c54efcc92f6c3b033cfd50815b1084343d31838bbbe76deaa"
old2="e9dea737112ae9c9e425c97e6646a22897b9d10c10819098aabb7e313bba6652"
new="ae9d8da20a205dc2d5278ce78f966a7cc8a629c426ca6f17878a7be437431fe4"
for p in [r"D:\g22\_newshop\server\_master\Launcher_dev\files.txt",
          r"D:\g22\_newshop\server\_master\Launcher_pub\files.txt",
          r"D:\g22\_newshop\server\_master\Launcher\files.boot.txt"]:
    s=io.open(p,encoding="utf-8").read()
    n=s.count(old)+s.count(old2)
    s=s.replace(old,new).replace(old2,new)
    io.open(p,"w",encoding="utf-8",newline="\n").write(s)
    print(p.split("\\server\\")[-1], "替换", n)
