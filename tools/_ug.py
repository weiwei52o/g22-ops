import re
b=open(r'D:\g22\_newshop\server\wwwroot\web\bin\UpdateGuard.dll','rb').read()
print('len',len(b))
for enc,pat in [('a',rb'[\x20-\x7e]{4,}'),('u',None)]:
    if enc=='a':
        for m in re.finditer(pat,b): print('A:',m.group(0).decode('latin-1'))
    else:
        s=b.decode('utf-16-le',errors='ignore')
        for m in re.finditer(r'[\u0020-\u007e\u4e00-\u9fff]{3,}',s): print('U:',m.group(0))
