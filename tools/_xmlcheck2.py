import xml.etree.ElementTree as ET, re
def chk(p, label):
    t=open(p,'rb').read().decode('utf-16')
    try:
        ET.fromstring(t); print(label,"严格解析 OK")
    except Exception as e:
        print(label,"严格解析失败:",e)
    t2=t.replace(' & ',' &amp; ')
    try:
        r=ET.fromstring(t2); print(label,"转义后 OK  root=%s 子节点=%d"%(r.tag,len(r)))
    except Exception as e:
        print(label,"转义后仍失败:",e)
chk(r"D:\g22\_tools\_acf_dump\db_layout2_newcharacter_renewal_newcharacter2renewal.xml","原版-原件")
chk(r"D:\g22\_tools\_fix_preview_1206\newcharacter2renewal.xml","新版-原件")
chk(r"D:\g22\_tools\_acf_dump\db_layout2_equipmentcollection_firstlayer_secondlayer_appearancechangeframe.xml.xml","原版-副本")
chk(r"D:\g22\_tools\_fix_preview_1206\appearancechangeframe.xml","新版-副本")
