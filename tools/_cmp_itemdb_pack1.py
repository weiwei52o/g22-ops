import re
srv = set(re.findall(r'<Mabi_Item\s+ID="(\d+)"',
          open(r'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml', 'rb').read().decode('utf-8-sig')))
pk1 = set(re.findall(r'<Mabi_Item\s+ID="(\d+)"',
          open(r'D:\G22_DIAG\_pack1_db_itemdb.xml', 'rb').read().decode('utf-8-sig')))
print('服务端', len(srv), ' client pack1', len(pk1))
print('服务端有客户端无:', len(srv - pk1), sorted(srv - pk1)[:10])
print('客户端有服务端无:', len(pk1 - srv), sorted(pk1 - srv)[:10])