# -*- coding: utf-8 -*-
import xml.etree.ElementTree as ET, os
base=r'D:\g22\_newshop\server'
for n in ('NpcClient_ch1','NpcClient_ch2','NpcClient_ch3'):
    p=os.path.join(base,n,'NPCClient.xml')
    a=os.path.join(base,n,'NPCAccount.xml')
    print('==',n)
    try:
        t=ET.parse(p); r=t.getroot()
        for j in r.iter('job'):
            if j.get('name')=='default': print('   NPCClient default =', j.get('commands'))
        acct=[e.text.strip() for e in r.iter('account')][0]
        print('   NPCClient account =', acct)
    except Exception as e:
        print('   XML ERROR', e)
    try:
        t2=ET.parse(a); r2=t2.getroot()
        d={e.tag:(e.text or '').strip() for e in r2}
        print('   NPCAccount:', d.get('account'), d.get('multiserver'), d.get('servergroup'))
    except Exception as e:
        print('   Account XML ERROR', e)
