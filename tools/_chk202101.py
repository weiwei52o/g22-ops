import re,io,os
def load(p):
    raw=open(p,'rb').read()
    if raw[:2]==b'\xff\xfe': return raw.decode('utf-16','ignore')
    if raw[:3]==b'\xef\xbb\xbf': return raw.decode('utf-8-sig','ignore')
    return raw.decode('utf-8','ignore')
paths={
 'client_data':r"D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml",
 'server_ch1':r"D:\g22\server_yd\server\GameServer64_ch1\data\db\Pet\PetRaceDesc.xml",
}
for k,p in paths.items():
    if not os.path.exists(p):
        print(k,"缺文件",p); continue
    t=load(p)
    ids=set(re.findall(r'\bPet_ID\s*=\s*"(\d+)"',t))
    if not ids: ids=set(re.findall(r'\bID\s*=\s*"(\d+)"',t))
    print(k,"条目",len(ids),"| 490312在:", '490312' in ids, "| 202101在:", '202101' in ids)
