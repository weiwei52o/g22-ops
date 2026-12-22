raw=open(r'D:\g22\_tools\_pk_petracedesc.xml','rb').read().decode('utf-16')
i=raw.find('<Pet ID = "33000"')
print(raw[i:i+1500])
