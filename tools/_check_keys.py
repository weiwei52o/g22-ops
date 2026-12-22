import re
p = r'D:\g22\_newshop\server\_master\updates\data\local\xml\ItemDB.china.txt'
t = open(p, 'rb').read().decode('utf-8-sig', 'ignore')
need = ['48640', '48647', '48648', '48785', '48786', '48791', '48792', '48793', '48794',
        '59639', '59641', 'sq01455', 'sq01456', 'sq02433', 'sq02434', 'sq02222', 'sq02223',
        'sq02507', 'sq02508', 'sq02509', 'sq02510']
# 文本格式一般是 "key" "value"
for k in need:
    m = re.search(r'"%s"\s+"([^"]*)"' % re.escape(k), t)
    print(k, '->', m.group(1)[:60] if m else '缺失!!')