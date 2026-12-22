p = r'D:\g22\_tools\_unpack_renewal\db_layout2_newcharacter_renewal_newcharacter2renewal.xml'
raw = open(p,'rb').read()
t = raw.decode('utf-16' if raw[:2] in (b'\xff\xfe',b'\xfe\xff') else 'utf-8','ignore')
lines = t.split('\n')
print('原版行数', len(lines), '字节', len(raw))
for i,l in enumerate(lines,1):
    if any(k in l for k in ('PreviewTitle','PreviewFrame','PreviewButton')):
        print('%4d: %s' % (i, l.rstrip()[:260]))
