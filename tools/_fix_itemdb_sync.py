import re, os, shutil, datetime, io

CLI = r'D:\G22_DIAG\_pack1_db_itemdb.xml'
TARGETS = [
    r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml',
    r'D:\g22\_newshop\server\GameServer64_house\data\db\itemdb.xml',
]
IDS = ['92392', '92393', '92394', '92395', '92396', '93848', '50100950', '60010031']
# 只改这些语义字段
FIELDS = ['Category', 'Text_Name0', 'Text_Name1', 'Text_Desc1', 'Bundle_Max', 'Price_Buy',
          'Attr_ActionFlag', 'File_FieldMesh', 'File_InvImage', 'Inv_XSize', 'Inv_YSize',
          'App_Color2', 'App_Color3', 'App_UseC4Layer']

cli_t = open(CLI, 'rb').read().decode('utf-8', 'ignore')
cli = {}
for m in re.finditer(r'<Mabi_Item\s+([^>]*?)/>', cli_t):
    a = dict(re.findall(r'([\w]+)="([^"]*)"', m.group(1)))
    if a.get('ID') in IDS:
        cli[a['ID']] = a
print('客户端取到', len(cli), '个基准条目')

stamp = datetime.datetime.now().strftime('%Y%m%d_%H%M')
for path in TARGETS:
    raw = open(path, 'rb').read()
    txt = raw.decode('utf-8-sig')
    changed = {}
    for i in IDS:
        cref = cli.get(i)
        if not cref: continue
        m = re.search(r'(<Mabi_Item\s+ID="%s"\s+[^>]*?)/>' % i, txt)
        if not m:
            print('  !! 未找到', i); continue
        tag = m.group(0)
        newtag = tag
        edits = []
        for f in FIELDS:
            if f not in cref: continue
            cm = re.search(r'(\s%s=")([^"]*)(")' % f, newtag)
            if not cm: continue
            if cm.group(2) != cref[f]:
                edits.append((f, cm.group(2), cref[f]))
                newtag = newtag[:cm.start(2)] + cref[f] + newtag[cm.end(2):]
        if newtag != tag:
            txt = txt[:m.start()] + newtag + txt[m.end():]
            changed[i] = edits
    if not changed:
        print(path, '无需修改'); continue
    bak = path + '.bak_%s_itemfix' % stamp
    shutil.copy2(path, bak)
    with io.open(path, 'w', encoding='utf-8-sig', newline='') as f:
        f.write(txt)
    print('== 已修改', path)
    print('   备份', os.path.basename(bak), os.path.getsize(bak), '->', os.path.getsize(path))
    for i, e in changed.items():
        print('   ', i, '改了', len(e), '项')
        for f, o, n in e:
            print('        %-16s %s -> %s' % (f, str(o)[:40], str(n)[:40]))