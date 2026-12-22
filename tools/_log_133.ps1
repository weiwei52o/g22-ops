$P = "D:\g22\_tools\launcher_signing\..\..\..\_tools"
$mem = "C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1"
& $mem log -Type change -TaskId "T-099" `
  -Title "宠物列表 1.3.3：四表一致的 data 覆盖，剔除 33000-33101 菲尼变身空壳" `
  -Reason "玩家要求创建宠物列表别再显示这 102 条菲尼变身形态；12-01 的 1.2.26 做法（四张宠物表同步剔除 + data 覆盖下发）是唯一实机验证过不闪退且列表里没有它们的方案，今天 1.3.0/1.3.1 只改包内单表才两次闪退，故复用旧做法" `
  -Files "D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml;D:\g22\_newshop\server\wwwroot\web\updates\data\db\pet\PetRaceDesc.xml;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig;D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt" `
  -Before "data PetRaceDesc 1083630B / a53bc118（663 条，含 102 条空壳）；age/skill/gen 已是 561 版" `
  -Method "把 data 覆盖目录的 PetRaceDesc.xml 换回 12-01 删过空壳的 561 版（930928B / 07ebcbea），与客户端已在用的 PetAgeTable(561)、PetSkillTable(561)、PetGenerationTable(561) 重新一致；包 470_SQ.pack 一个字节没动；只改清单里 data/db/pet/PetRaceDesc.xml 一行（1083630→930928，sha a53bc118→07ebcbea），版本 1.3.2→1.3.3 重签" `
  -BackupPath "D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml.bak_663_20261203_233821 (1083630B)；清单/签名/版本备份 D:\g22\_newshop\server\wwwroot\web\Launcher\*.bak_pet133_20261203_233821" `
  -Rollback "把 PetRaceDesc.xml.bak_663_20261203_233821 覆盖回 D:\MabinogiPotato\data\db\pet\ 与 updates 镜像；清单该行改回 1083630|a53bc1186d214a70fd21abf2bbb9a9480aef189933d75e24fb3eef3d569a8b29；version.txt 回 1.3.2 重签；看板该行同步改回" `
  -Test "静态：age/skill 各 561 条 ID 全部存在于 desc561（缺 0、多 0）；清单/客户端/线上镜像三处 sha 一致（四张表全部一致）；补丁看板 8/8 通过；HTTP(Host: rd.343499.xyz) 取回 version=1.3.3、PetRaceDesc=930928B/07ebcbea" `
  -Result "已发布 1.3.3，包未更换、玩家最多下 0.9MB；实机未验证" `
  -Status "待验证" `
  -Evidence "校验补丁看板.ps1 输出 通过 8 / 失败 0；_pet133_verify.py 四表清单/客户端/镜像一致"
