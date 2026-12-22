raw = open(r'D:\g22\_tools\_appearancechangeframe_new.xml','rb').read()
txt = raw.decode('utf-16')
body = txt.split('?>',1)[1]
import xml.etree.ElementTree as ET
ET.fromstring(body)
print('XML 解析 OK, 字节', len(raw))
print('色板高度 225:', 'height="225"' in txt)
for k in ('PreviewTitle','PreviewButton1','PreviewButton2','PreviewButton3'):
    print('  含', k, ':', k in txt)
# 打印 SelectColorFrame 段落
i = txt.find('<Frame name="SelectColorFrame"')
j = txt.find('</Frame>', txt.find('ChangeImage'))
print(txt[i:j+8][-700:])
