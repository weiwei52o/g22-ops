import os,hashlib
copies={
 'ch1':r'D:\g22\_newshop\server\GameServer64_ch1\data\db',
 'house':r'D:\g22\_newshop\server\GameServer64_house\data\db',
 'orig2025':r'D:\g22\_newshop\server\LoginServer64\data_2025原版\db',
 'g20raw':r'D:\g22\_newshop\server\MabiPacker\G20服务端原始data\db',
}
rels=['ExploreExpTable.xml','ExplorationQuestGenerator.xml','Ruin\\ruin.xml','Ruin\\RelicInfo.xml',
      'Ruin\\RelicPositions.xml','Quest\\1339_Discover_Ruin_daily1.xml','Quest\\1340_RanoExplorerUnion_daily1.xml',
      'Quest\\1356_RanoExplorerUnionDelivery_daily1.xml','Quest\\1357_RanoExplorerUnionDelivery_daily1.xml']
def h(p):
    if not os.path.exists(p): return '不存在'
    m=hashlib.sha256()
    with open(p,'rb') as f:
        for b in iter(lambda:f.read(1<<20),b''): m.update(b)
    return '%s %d'%(m.hexdigest()[:16],os.path.getsize(p))
for r in rels:
    print('###',r)
    for k,v in copies.items():
        print('   %-9s %s'%(k,h(os.path.join(v,r))))
# Ruin 目录整体比对
import glob
print('\n=== Ruin 目录文件数比对 ===')
for k,v in copies.items():
    d=os.path.join(v,'Ruin')
    print('  %-9s %d'%(k,len(glob.glob(os.path.join(d,'*.xml'))) if os.path.isdir(d) else -1))