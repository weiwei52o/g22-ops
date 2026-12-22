$bd='D:\g22\_tools\补丁看板.txt'
$add=@(
 'data/db/pet/PetRaceDesc.xml|edc3a496d6d24eace61a775e356fc5acab392a5edd726daa686e34c1f125073d|宠物新建列表：下架 31 条未拥有的道具/期限/支援/伙伴条目，补全 18 条缺失图标，1.2.99',
 'data/gfx/image/gui_miniportrait_card_partner_female.dds|184a05705c3faaf2e38a6ced1ca901b132bf209a932ef6e7da2fd6bbc70478d2|伙伴（女）卡图标，1.2.99 新增',
 'data/gfx/image/gui_miniportrait_card_partner_male.dds|3f809300174e0f1729f53023fec6e010c58a5c1fea868ed6e247989a8d465dcb|伙伴（男）卡图标，1.2.99 新增'
)
Add-Content -LiteralPath $bd -Value $add -Encoding UTF8
Get-Content -LiteralPath $bd | Select-Object -Last 3
