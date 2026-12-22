import re, collections
p=r'D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
raw=open(p,'rb').read().decode('utf-16')
ids=re.findall(r'<Pet ID = "(\d+)"', raw)
print('条数', len(ids), '唯一', len(set(ids)))
dup=[k for k,v in collections.Counter(ids).items() if v>1]
print('重复', dup[:10])
print('无Card_Icon条数', raw.count('<Pet ') - raw.count('Card_Icon'))
# 检查残留空行/半截标签
for bad in ('</Pet>\n\t</Pet>', '<Pet  ', 'Card_Icon = ""'):
    print(repr(bad), raw.count(bad))
# 用严格解析器试解析
import xml.etree.ElementTree as ET
try:
    root=ET.fromstring(raw.encode('utf-16'))
    print('XML解析 OK, 子节点', len(list(root)))
except Exception as e:
    print('XML解析失败', e)
