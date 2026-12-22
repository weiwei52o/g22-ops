import re
raw=open(r'D:\g22\_tools\_pk_petracedesc.xml','rb').read().decode('utf-16')
blocks=re.findall(r'<Pet.*?>', raw, re.S) if False else None
# 打印前两条与指定的三条
for target in ('ID="640104"','ID="490246"','ID="33000"','ID="490201"'):
    m=re.search(r'<Pet\b[^>]*?%s[^>]*?/?>'%target, raw, re.S)
    print('=====',target)
    print(m.group(0) if m else 'NOT FOUND')
    print()
