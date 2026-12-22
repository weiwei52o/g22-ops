import struct, os
paths = {
 'local': r'D:\MabinogiPotato\package\470_SQ.pack',
 'server': r'D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack',
}
for k,p in paths.items():
    if not os.path.exists(p):
        print(k,'不存在'); continue
    with open(p,'rb') as f:
        hdr = f.read(544)
    fcount = struct.unpack_from('<i', hdr, 12)[0]
    a,b,c,d = struct.unpack_from('<4i', hdr, 512)
    size = os.path.getsize(p)
    print(k, '大小', size, '条目数hdr', fcount, 'list_count', a, 'list_len', b, 'blank', c, 'data_len', d)
    print('   544+list+data =', 544+b+d, '  与文件差 =', size-(544+b+d))
    print('   头前32字节:', hdr[:32].hex())
