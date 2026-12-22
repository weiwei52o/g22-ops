$ErrorActionPreference='Stop'
$mem = 'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
& $mem log -Type change -TaskId 'T-20261203-NO04' `
 -Title '注册改为送 1 张角色卡（100_1002），点券/宠物/会员仍不送' `
 -Reason '零赠送后新号没有任何角色卡，进游戏建不了角色；改为每号只发 1 张不可交易的角色卡' `
 -Files 'D:\g22\_newshop\server\wwwroot\web\Register\Register.aspx' `
 -Before '4de75459a289e1edbbfc0dd2c7f7809437072923310dcfdc65991f1e1ab2fc84' `
 -Method '在 Register.aspx 注册事务内、account 与空白 Shop_premiumpack 之后加一条 INSERT [mabi_shop].dbo.shop_charactercard (id, tid, type, status, created) VALUES (@id, NEWID(), ''100_1002'', 0, GETDATE())；cardid 为 IDENTITY 自动生成；页面文案不放送卡字样' `
 -BackupPath 'D:\G22_PROJECT_MEMORY\_backups\20261203_184421' `
 -Rollback '用 D:\G22_PROJECT_MEMORY\_backups\20261203_184421\Register.aspx 覆盖回去即回到零赠送' `
 -Test 'POST /Register/Register.aspx 建 zztest1801 → 注册成功；account points=0 credits=0；shop_charactercard 恰 1 行 type=100_1002 status=0；shop_petcard=0；Shop_premiumpack 无会员日期；测试数据已清，账号总数仍 202' `
 -Result '已生效' -Status '成功' `
 -Evidence 'cardid=2432951 tid=7AD18A50-64BB-4550-8CB5-58284339D03F type=100_1002 status=0 created=2026-12-03 18:44:44' `
 2>&1 | Out-String -Width 200

& $mem log -Type decision -TaskId 'T-20261203-NO04' `
 -Title '角色卡 type 不绑定种族：任一种卡都能建人类/精灵/巨人' `
 -Reason '判断新号该发哪张卡时，需要确认是否必须按种族发卡' `
 -Files 'D:\g22\_newshop\server\wwwroot\web\Register\Register.aspx' `
 -Before '' `
 -Method '把 mabi_shop.shop_charactercard(status=2) 与 mabinogi.dbo.character 按 game_charactername 关联，统计 cardtype vs charrace 全量分布' `
 -BackupPath '' `
 -Rollback '无需回滚（只读核查）' `
 -Test '100_1002/100_1011/100_1021/100_3011/100_3016 五种 type 都出现过用于 8001/8002/9001/9002/10001/10002 各族的角色' `
 -Result '已确认：卡 type 只是商品来源标记，不限制建角种族；因此每号 1 张 100_1002 足够，玩家可自选种族' -Status '成功' `
 -Evidence '分组统计：100_1002 用于 9001×14 9002×6 10001×17 10002×2；100_3016 覆盖六族共 177 次' `
 2>&1 | Out-String -Width 200

& $mem log -Type todo -TaskId 'T-20261203-NO04' `
 -Title '新号建角实机验证：注册只发 1 张 100_1002 后能否正常建角色' `
 -Reason '静态只有卡行，服务端建角流程未实机跑过' `
 -Files 'D:\g22\_newshop\server\wwwroot\web\Register\Register.aspx' `
 -Before '' -Method '用一个新注册号登录客户端，走建角界面确认能看到 1 张卡并成功建角' `
 -BackupPath '' -Rollback '如建角失败，可临时对该号补发其它 type 卡或改用老 MVC 接口对比' `
 -Test '待验证' -Result '待验证' -Status '待验证' `
 -Evidence '卡行已存在；客户端建角未测' `
 2>&1 | Out-String -Width 200
