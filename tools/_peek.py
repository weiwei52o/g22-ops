p=r"D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml"
raw=open(p,'rb').read()
txt=raw.decode('utf-16','ignore') if raw[:2]==b'\xff\xfe' else raw.decode('utf-8-sig','ignore')
i=txt.find('<Pet')
print(txt[i:i+1200])
print('...')
j=txt.find('202101')
print(txt[max(0,j-400):j+800])
