import io
p = r'D:\g22\_tools\_acf_dump\db_layout2_newcharacter_renewal_newcharacter2renewal.xml'
raw = open(p,'rb').read()
t = raw.decode('utf-16' if raw[:2] in (b'\xff\xfe',b'\xfe\xff') else 'utf-8', 'ignore')
lines = t.split('\n')
for i,l in enumerate(lines,1):
    if 'PreviewButton' in l or 'PreviewTitle' in l or 'SelectColorFrame' in l or 'PreviewFrame' in l:
        print('%4d: %s' % (i, l.strip()[:220]))
