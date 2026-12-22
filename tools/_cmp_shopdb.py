# -*- coding: utf-8 -*-
import re
def ids(p):
    b=open(p,'rb').read()
    s=b.decode('utf-8-sig',errors='replace')
    return set(int(x) for x in re.findall(r'<Mabi_Item ID="(\d+)"',s)), len(s)
a,la=ids(r'D:\g22\server_yd\server\GameServer64_ch1\data\db\itemdb.xml')
b,lb=ids(r'D:\g22\_newshop\server\publish\itemdb.xml')
print('服务端 itemdb.xml: %d 个ID, %d 字符'%(len(a),la))
print('商城 publish/itemdb.xml: %d 个ID, %d 字符'%(len(b),lb))
print('商城有、服务端没有:', len(b-a))
print('服务端有、商城没有:', len(a-b))
miss=[270902,320001,320002,320003,320004,320017,490015,490016,490041,490059,490060,490066,490206,490208,490209,490210,490227,490228,490229,490230,490253,490254,500033,600103,600108,600112,600137,600164,600165,600341,600366,600368,600400,600401,600402,600405,600419,600435,600436,600438,600442,600443,600450,600451,700045,700071,700072,700094,700107,700108,700117,700124,700158,700159,700160,700161,700162,700163,700170,700184,700236,700301,700302,700308,700309,700310,700313,700373,700376,700398,710011,710013,730201,730202,730206,730207,730208,730209,730210,800102,800395,800404,860001,860002,860003,860004,860005,900036]
print('88个里 商城版认识:', len([m for m in miss if m in b]))
print('  ',[m for m in miss if m in b])
print('88个里 商城版也不认识:', len([m for m in miss if m not in b]))
print('  ',[m for m in miss if m not in b])
