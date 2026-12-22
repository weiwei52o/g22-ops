import re, os
def load(p):
    raw=open(p,'rb').read()
    if raw[:2]==b'\xff\xfe': t=raw[2:].decode('utf-16-le','replace')
    elif raw[:3]==b'\xef\xbb\xbf': t=raw[3:].decode('utf-8','replace')
    else: t=raw.decode('utf-8','replace')
    return t

srv = load(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml')
cli = load(r'D:\g22\_tmp_clientdb\itemdb_client.xml')

def parse(t):
    d={}
    for iid, attrs in re.findall(r'<Mabi_Item ID="(\d+)"([^>]*)/>', t):
        nm=re.search(r'Text_Name0="([^"]*)"', attrs)
        cat=re.search(r'Category="([^"]*)"', attrs)
        d[int(iid)]=(nm.group(1) if nm else '', cat.group(1) if cat else '')
    return d

S=parse(srv); C=parse(cli)
only_srv = sorted(set(S)-set(C))
only_cli = sorted(set(C)-set(S))
print("服务端", len(S), "客户端", len(C))
print("服务端独有(客户端缺) =", len(only_srv))
print("客户端独有(服务端缺) =", len(only_cli))
print("\n--- 服务端独有样本 30 ---")
for i in only_srv[:30]:
    print(" ", i, S[i][0][:40])
print("\n--- 客户端独有样本 10 ---")
for i in only_cli[:10]:
    print(" ", i, C[i][0][:40])

# 关键词筛选
kw = ('point','coupon','Coin','coin','Ticket','ticket','Cash','cash')
hit=[i for i in only_srv if any(k in S[i][0] for k in kw)]
print("\n服务端独有且名字含点券/券/币/票 关键词:", len(hit))
for i in hit[:40]:
    print("  ", i, S[i][0][:50], "|", S[i][1][:60])
