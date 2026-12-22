import pefile,sys
for p in [r"D:\g22\server_yd\server\GameServer64_ch1\msvcp90.dll",
          r"D:\g22\server_yd\server\GameServer64_ch1\msvcr90.dll",
          r"D:\g22\_newshop\server\GameServer64_ch1\msvcp90.dll",
          r"D:\g22\_newshop\server\GameServer64_ch1\msvcr90.dll"]:
    try:
        pe=pefile.PE(p,fast_load=True)
        print(p, "Machine=0x%x"%pe.FILE_HEADER.Machine, "TS=%d"%pe.FILE_HEADER.TimeDateStamp, "Size=%d"%pe.OPTIONAL_HEADER.SizeOfImage)
    except Exception as e:
        print(p,"ERR",e)
