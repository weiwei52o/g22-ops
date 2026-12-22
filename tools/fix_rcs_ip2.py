import codecs, re
paths=[r'D:\g22\server_yd\server\RCSWork(Server)\RCSConfig.xml',
       r'D:\g22\server_yd\server\RCSWork(Client)\RCCconfig.xml',
       r'D:\g22\server_yd\server\MabiOpTool\MabiOpToolConfig.xml']
for p in paths:
    raw=open(p,'rb').read()
    txt=raw.decode('utf-16')
    ips=re.findall(r'\b(?:\d{1,3}\.){3}\d{1,3}\b', txt)
    print(p.split('\\')[-1], 'IPs:', sorted(set(ips)))
    new=re.sub(r'192\.168\.200\.5','127.0.0.1', txt)
    open(p,'wb').write(new.encode('utf-16'))
    print('  first bytes',open(p,'rb').read(4))
