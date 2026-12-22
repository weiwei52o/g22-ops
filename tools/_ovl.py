import pefile, os
p=r"D:\g22\_newshop\server\_master\updates\G22Launcher.exe"
pe=pefile.PE(p)
off=pe.get_overlay_data_start_offset()
print("overlay 起始:", off, "文件大小", os.path.getsize(p), "overlay大小", (os.path.getsize(p)-off) if off else 0)
pe.close()
