t = open(r'D:\g22\_tools\_appearancechangeframe_new.xml','rb').read().decode('utf-16')
i = t.find('<Frame name="SelectColorFrame"')
print(t[i:])
