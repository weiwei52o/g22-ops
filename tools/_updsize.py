import io
for p in [r"D:\g22\_newshop\server\_master\Launcher_dev\files.txt",
          r"D:\g22\_newshop\server\_master\Launcher_pub\files.txt",
          r"D:\g22\_newshop\server\_master\Launcher\files.boot.txt"]:
    s=io.open(p,encoding="utf-8").read()
    n=s.count("G22Launcher.exe|4448768|")
    s=s.replace("|4448768|ae9d8d","|4490000|ae9d8d").replace("G22Launcher.exe|4448768|","G22Launcher.exe|4490000|").replace("root/G22Launcher.exe|4448768|","root/G22Launcher.exe|4490000|")
    io.open(p,"w",encoding="utf-8",newline="\n").write(s)
    print(p.split("\\server\\")[-1], "改大小", n, "剩余4448768:", s.count("4448768"))
