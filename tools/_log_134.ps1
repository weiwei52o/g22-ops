$mem = "C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1"
& $mem log -Type change -TaskId "T-099" `
  -Title "宠物列表 1.3.4：包内四张宠物表一起删 33000-33101，四表一致" `
  -Reason "1.3.3 只换 data 覆盖目录的 PetRaceDesc（561）玩家实机毫无变化，反证客户端宠物列表读的是包内那份，data 覆盖对这四张表不生效；而 1.3.0/1.3.1 崩的原因是包内只删 desc、另外三张表还留着这 102 条的引用，所以这次包内四张表一起删" `
  -Files "D:\MabinogiPotato\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\updates\package\470_SQ.pack;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt;D:\g22\_newshop\server\wwwroot\web\Launcher\files.txt.sig;D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt" `
  -Before "包 427008706B / 94ea2a35（1.3.2，四张宠物表 desc 663、age 663、skill 663、gen 3183，含 102 条空壳）" `
  -Method "以 1.3.2 包为底，把 data 覆盖目录里已经删好空壳的四份表注入包内：petracedesc 930928B(561)、petagetable 12444140B(561)、petskilltable 3437872B(561)、petgenerationtable 412784B(3081行/584宠)；8412 条全量校验 0 异常；包 426924456B / f127a12a，清单 pack 行与版本 1.3.4 重签" `
  -BackupPath "D:\MabinogiPotato\package\470_SQ.pack.bak_132_20261203_234336 (427008706B/94ea2a35)；清单/签名/版本 *.bak_pet134_20261203_234336" `
  -Rollback "把 470_SQ.pack.bak_132_20261203_234336 覆盖回母本与线上 updates/package；清单 pack 行改回 427008706|94ea2a3562a23c9367728aeae1eeb3022953b809aaf1569c5f5040ecf468e5ce；version 回 1.3.2 重签；看板 pack 行同步改回" `
  -Test "包内四表复核：desc/age/skill 各 561 条、gen 584 宠 3081 行，四表均 0 条 33000-33101；_validate_pack_any.py 8412 条 异常 0；库内 Pet 表 type 33000-33101 拥有数 0（删了不会影响已有宠物）；HTTP 取回 version=1.3.4、线上包 Content-Range 426924456；补丁看板 8/8" `
  -Result "已发布 1.3.4（包已换，玩家需下约 427MB），实机未验证" `
  -Status "待验证" `
  -Evidence "校验补丁看板.ps1 通过 8/0；_verify_pack134.py 四表 561/0 空壳；_check_134.py 库内 0 只、version 1.3.4"
