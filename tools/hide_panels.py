# -*- coding: utf-8 -*-
import os, hashlib
STUB = '''\ufeff///////////////////////////////////////////////////////////////////////////////
//  disabled_panel.mint
//  \u5f00\u53d1\u8005/\u73a9\u5bb6\u9762\u677f\u505c\u7528\u5360\u4f4d\u811a\u672c\uff08CHG-20261129-002\uff09
/////////////////////////////////////////////////////////////////////////////

server void OnLogin(character me)
{
}

server void OnTalk(character me, character player, item giftItem)
{
}

server void OnPulse(character me)
{
}
'''
rels = [
 ('GameServer64_ch1', r'data\db\NPCScriptLink_KOR.xml'),
 ('GameServer64_house', r'data\db\NPCScriptLink_KOR.xml'),
]
targets = [
 ('item5000001', 'data/script/Zhengzong/itemnpc/gmpanel.mint'),
 ('item5001001', 'data/script/Zhengzong/itemnpc/vippanel.mint'),
 ('item5002001', 'data/script/Zhengzong/itemnpc/moneypanel.mint'),
 ('xinshou',      'data/script/Zhengzong/xinshou.mint'),
 ('black_market', 'data/script/Zhengzong/blackmarket.mint'),
 ('saodang',      'data/script/Zhengzong/itemnpc/saodang.mint'),
]
NEW = 'data/script/Zhengzong/disabled_panel.mint'
base = r'D:\g22\_newshop\server'
for srv, rel in rels:
    p = os.path.join(base, srv, rel)
    if not os.path.exists(p):
        print('MISS', p); continue
    raw = open(p,'rb').read()
    txt = raw.decode('utf-16')
    changed = 0
    for name, old in targets:
        oldline = '<npc name="%s" script="%s" />' % (name, old)
        newline = '<npc name="%s" script="%s" />' % (name, NEW)
        if oldline in txt:
            txt = txt.replace(oldline, newline)
            changed += 1
        else:
            print('  未找到:', name, old)
    if changed:
        open(p,'wb').write(txt.encode('utf-16'))
        print('%s: 替换 %d 条, SHA %s' % (srv, changed, hashlib.sha256(open(p,'rb').read()).hexdigest().upper()[:16]))
    # 写 stub
    sp = os.path.join(base, srv, 'data','script','Zhengzong','disabled_panel.mint')
    os.makedirs(os.path.dirname(sp), exist_ok=True)
    open(sp,'wb').write(STUB.encode('utf-16'))
    print('   stub ->', sp, os.path.getsize(sp), 'B')
