import zipfile, os
p=r'D:\g22\server_yd\server\GameServer64_ch1\data.zip'
print('size', os.path.getsize(p))
try:
    z=zipfile.ZipFile(p)
    n=len(z.namelist())
    print('entries', n)
    # 抽查 5 个文件的 CRC
    import random
    for name in z.namelist()[:5]:
        try:
            z.read(name); print('ok', name[:60])
        except Exception as e:
            print('READ FAIL', name, e)
    bad=z.testzip()
    print('first bad', bad)
except Exception as e:
    print('zip open failed:', e)
