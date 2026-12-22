p=r'D:\MabinogiPotato\features.xml.compiled'
b=open(p,'rb').read()
for enc in ('utf-16-le','utf-16','utf-8','latin-1'):
    try:
        t=b.decode(enc, 'replace')
    except Exception as e:
        continue
    hit = t.find('gfTutorialRenewal2014')
    hit2 = t.find('Tutorial')
    print('%-12s Tutorial=%d gfTutorialRenewal2014=%d  head=%r' % (enc, hit2, hit, t[:60]))
