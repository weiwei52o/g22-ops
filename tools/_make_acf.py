src = r'D:\g22\_tools\_appearancechangeframe_now.xml'
out = r'D:\g22\_tools\_appearancechangeframe_new.xml'
txt = open(src,'rb').read().decode('utf-16')

# 1) 色块网格：6 行（6*25 + 5*7 = 185）
old = '<ViewBox2 name="SelectColorBox" x="0" y="25" width="[$parent $innerWidth]-10" height="[$parent $innerHeight]"'
new = '<ViewBox2 name="SelectColorBox" x="0" y="25" width="[$parent $innerWidth]-10" height="185"'
assert txt.count(old) == 1
txt = txt.replace(old, new)

# 2) 面板外框本身缩到 25+185+4 = 214（这才是那句“方框没缩小”的根源）
old2 = '<Frame name="SelectColorFrame" x="[RecommendGoodsFrame x] + [RecommendGoodsFrame width] + 8" y="0" width="140" height="330"'
new2 = '<Frame name="SelectColorFrame" x="[RecommendGoodsFrame x] + [RecommendGoodsFrame width] + 8" y="0" width="140" height="214"'
assert txt.count(old2) == 1
txt = txt.replace(old2, new2)

# 3) 试穿/类别1-3 从框内挪到框外（AppearanceChangeFrame 的子节点，紧贴框下方）
mark = '<Image name="ChangeImage"'
i = txt.find(mark); assert i > 0
close = txt.find('</Frame>', i); assert close > i
close_end = close + len('</Frame>')
block = (
"\n\t<!-- 试穿选项：跟着缩小的色板外框，放在框下方 -->\n"
"\t<Text name=\"PreviewTitle\" title=\"_LT[xml.layout.1440]\" x=\"[RecommendGoodsFrame x] + [RecommendGoodsFrame width] + 18\" y=\"220\" width=\"120\" height=\"22\" />\n"
"\t<CheckBox name=\"PreviewButton1\" title=\"_LT[xml.layout.1441]\" x=\"[RecommendGoodsFrame x] + [RecommendGoodsFrame width] + 18\" y=\"244\" width=\"120\" height=\"22\" />\n"
"\t<CheckBox name=\"PreviewButton2\" title=\"_LT[xml.layout.1442]\" x=\"[RecommendGoodsFrame x] + [RecommendGoodsFrame width] + 18\" y=\"268\" width=\"120\" height=\"22\" />\n"
"\t<CheckBox name=\"PreviewButton3\" title=\"_LT[xml.layout.1443]\" x=\"[RecommendGoodsFrame x] + [RecommendGoodsFrame width] + 18\" y=\"292\" width=\"120\" height=\"22\" />\n\t"
)
txt = txt[:close_end] + block + txt[close_end:]
open(out,'wb').write(txt.encode('utf-16'))
print('已生成', len(open(out,'rb').read()), '字节')
print('框高 214:', 'height="214"' in txt, ' 网格 185:', 'height="185"' in txt)
print('试穿在框外:', txt.find('name="PreviewTitle"') > close_end)
