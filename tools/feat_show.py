p=r'D:\g22\server_yd\server\LoginServer64\data\features.xml.compiled'
d=open(p,'rb').read()
dec=bytes(((x-0x80)&0xFF) for x in d[2:])
# 打印前 400 个字符的可打印形态
s=''.join(chr(b) if 32<=b<127 else ('|%02X|'%b) for b in dec[:400])
print(s)
print('---- 统计 ----')
print('字节总数', len(dec), '非 ASCII 字节数', sum(1 for b in dec if not (32<=b<127)))
