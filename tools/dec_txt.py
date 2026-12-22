import sys
for name in ['开启活动.txt','修改签到奖励.txt']:
    p = r'D:\g22\_newshop\server\架设和修改\%s' % name
    b = open(p,'rb').read()
    print('===== %s (%d bytes) =====' % (name,len(b)))
    print('raw hex:', b.hex())
    print('latin1 :', b.decode('latin-1'))
    # 尝试所有偏移的 utf-16
    for off in (0,1,2,3):
        for enc in ('utf-16-le','utf-16-be'):
            try:
                s = b[off:].decode(enc, 'ignore')
            except Exception:
                continue
            if any('\u4e00' <= c <= '\u9fa5' for c in s) or any(c.isascii() and c.isprintable() for c in s):
                print('   off=%d %s -> %r' % (off,enc,s[:120]))
    print()
