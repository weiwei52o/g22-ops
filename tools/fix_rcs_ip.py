import re
for p in [r'D:\g22\server_yd\server\RCSWork(Server)\RCSConfig.xml',
          r'D:\g22\server_yd\server\RCSWork(Client)\RCCconfig.xml',
          r'D:\g22\server_yd\server\MabiOpTool\MabiOpToolConfig.xml']:
    b=open(p,'rb').read()
    s=b.decode('utf-8','surrogateescape')
    hits=len(re.findall(r'192\.168\.200\.5', s))
    s2=re.sub(r'192\.168\.200\.5','127.0.0.1', s)
    open(p,'wb').write(s2.encode('utf-8','surrogateescape'))
    print(p.split('\\')[-1],'replaced',hits,'first3',open(p,'rb').read(3))
