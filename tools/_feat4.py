p=r'D:\MabinogiPotato\features.xml.compiled'
b=open(p,'rb').read()
d=bytes(x & 0x7F for x in b)
t=d.decode('utf-16-be','replace')
import re
print(repr(t[:2500]))
