t=open(r'D:\g22\_tools\_acf_dump\db_layout2_newcharacter_renewal_newcharacter2renewal.xml','rb').read().decode('utf-16')
for i,l in enumerate(t.split('\r\n'),1):
    if 'gfTutorialRenewal2014' in l: print(i, l.strip()[:180])
