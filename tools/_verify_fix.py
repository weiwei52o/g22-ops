import re, xml.etree.ElementTree as ET
for p in (r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml',
          r'D:\g22\_newshop\server\GameServer64_house\data\db\itemdb.xml'):
    raw=open(p,'rb').read()
    print(p.split('\\')[-3], 'BOM=',raw[:3]==b'\xef\xbb\xbf', 'CRLF数=',raw.count(b'\r\n'), 'size=',len(raw))
    try:
        ET.fromstring(raw.decode('utf-8-sig'))  # 全量解析
        print('   XML 解析 OK')
    except Exception as e:
        print('   XML 解析失败:',e)
def load(p,enc):
    t=open(p,'rb').read().decode(enc,'ignore'); d={}
    for m in re.finditer(r'<Mabi_Item\s+([^>]*?)/?>',t):
        a=dict(re.findall(r'([\w]+)="([^"]*)"',m.group(1)))
        if a.get('ID'): d[a['ID']]=a
    return d
cli=load(r'D:\G22_DIAG\_pack1_db_itemdb.xml','utf-8')
for p in (r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml',
          r'D:\g22\_newshop\server\GameServer64_house\data\db\itemdb.xml'):
    sv=load(p,'utf-8-sig')
    diff=[(i,{k:(cli[i].get(k),sv[i].get(k)) for k in set(cli[i])|set(sv[i]) if cli[i].get(k)!=sv[i].get(k)}) for i in ('92392','92393','92394','92395','92396','93848','50100950','60010031')]
    print('---',p.split('\\')[-3])
    for i,d in diff:
        print('  ',i,'剩余差异字段:',list(d.keys()))