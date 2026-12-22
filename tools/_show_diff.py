# -*- coding: utf-8 -*-
import difflib, io

def rd(p):
    b = open(p, 'rb').read()
    enc = 'utf-16' if b[:2] in (b'\xff\xfe', b'\xfe\xff') else 'utf-8-sig'
    return b.decode(enc, 'replace').splitlines()

pairs = [
    (r'gamequest\c1\213001_g1_1_snowman.xml', '小文件 2 字节差异'),
    (r'npc.xml', 'NPC 表'),
    (r'layout2\event\eventpopupbuttonlistview.xml', '签到入口按钮'),
    (r'itemdroptype.xml', '掉落类型'),
    (r'smartcontenttodaycontents_china.xml', '今日内容'),
    (r'layout2\smartcontent\smartgameinfoview.xml', '智能资讯视图'),
    (r'compensationtable.xml', '补偿表'),
]
A = r'D:\g22\_newshop\server\GameServer64_ch1\data\db'
B = r'D:\g22\_newshop\server\GameServer64_house\data\db'
for rel, tag in pairs:
    print('\n' + '=' * 90)
    print('### %s  (%s)' % (rel, tag))
    a = rd(A + '\\' + rel); b = rd(B + '\\' + rel)
    d = list(difflib.unified_diff(a, b, 'ch1', 'house', n=1, lineterm=''))
    if len(d) > 60:
        d = d[:60] + ['... 共 %d 行差异' % len(d)]
    print('\n'.join(d) if d else '  （无行级差异）')
