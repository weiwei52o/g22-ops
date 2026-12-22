$ErrorActionPreference='Stop'
$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem log -Type change -TaskId 'T-20261203-NO07' `
 -Title '按用户要求删除误注册的 5 个账号（weiwei/weiwei1/weiyou/weiyou12/118487）' `
 -Reason '用户要自己重新注册，这 5 个是编码误报期间实际建出来的试号' `
 -Files 'D:\G22_PROJECT_MEMORY\_backups\20261203_185547\account.xml' `
 -Before '' -Method '先把 account / account_character_ref / shop_charactercard / shop_petcard / Shop_premiumpack 五表的相关行导出为 XML；再在同一连接事务里跨库 DELETE 三个 mabi_shop 表与 mabinogi.account' `
 -BackupPath 'D:\G22_PROJECT_MEMORY\_backups\20261203_185547' `
 -Rollback '按备份 XML 逐表回插；account.xml 5 行、shop_charactercard.xml 5 行、Shop_premiumpack.xml 5 行，account_character_ref/shop_petcard 均 0 行' `
 -Test '删除前后计数核对：卡 5→0、会员行 5→0、account 5→0；账号总数回到 202；无角色引用（account_character_ref=0）' `
 -Result '已删除' -Status '成功' `
 -Evidence '删除前 card=5 premiumpack=5 account=5；删除后全部 0；账号总数 202' `
 2>&1 | Out-String -Width 200
