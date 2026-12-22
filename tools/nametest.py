import pefile
p=r'D:\g22\server_yd\server\LoginServer64\StandardD64.dll'
data=open(p,'rb').read()
for n in ['gfSAOCollaboration','featureAlchemyBag','gfAlchemyBag','AlchemyBag','gfNewFace','gfMotionableWing','featureMabiRZ','gfMabiRZ']:
    a=data.find(n.encode()); w=data.find(n.encode('utf-16-le'))
    print(n, 'ascii', a, 'utf16', w)
