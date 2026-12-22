p = r'D:\g22\_tools\_acf_dump\db_layout2_newcharacter_renewal_newcharacter2renewal.xml'
t = open(p,'rb').read().decode('utf-16')
lines = t.split('\n')
for i,l in enumerate(lines,1):
    s=l.strip()
    if 'AppearanceChange' in s or 'include' in s.lower() or 'Tab' in s:
        print('%4d: %s' % (i, s[:200]))
print('----- 130~150 -----')
for i in range(129,150):
    print('%4d: %s' % (i+1, lines[i].rstrip()[:200]))
