import re
for p,label in [(r'D:\g22\_tmp_wording\urls_pack.xml','PACK'), (r'D:\MabinogiPotato\data\db\urls.xml','LOOSE')]:
    raw=open(p,'rb').read().decode('utf-16')
    print('=====',label)
    for m in re.finditer(r'<Url Locale="china"[^>]*>', raw):
        tag=m.group(0)
        if 'Gacha' in tag or 'Log' in tag or '110.42' in tag:
            for k,v in re.findall(r'(\w+)="([^"]*)"', tag):
                if '110.42' in v or 'Gacha' in k or 'Log' in k: print(' ',k,'=',v)
        if '110.42' in tag: print('  [110.42 段]', tag[:600])