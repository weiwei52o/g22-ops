# 追加 G22-317 部署执行与 G22-318 审计结论到知识档案
$ErrorActionPreference='Stop'
$k='D:\g20s2\docs\G20魔改知识档案.md'
$add=@'

## G22-317 部署执行（2026-12-24 14:39–14:52，实机待验）

- 四层判定分离：**停服成功 / 部署成功 / 启动成功 / 实机修复成功**，前三层已完成，实机 PENDING，不可互相代替。
- 停服决策依据（可复用）：停服前先取进程与端口快照，`netstat` 的 Established 连接**全部是 127.0.0.1**、无远程玩家地址 → 在线人数为 0，停服成本为零，才动 `09_停止全部服务端.bat`（AbioticFactorServer 不在其名单内，不受影响）。
- 一个易误判点：停服前 **21000 端口本来就没有监听**（LoginServer 未起），不要当成故障；`00_一键启动全部.bat` 会把 XMLDB→Login→Messenger→Authenticator→Auction→Coordinator→Redis/CashShop→CH1/HOUSE→3×NpcClient 全链拉起。启动后 9 个进程 + 8 个端口（21020/11022/11031/11033/11110/15001/13001/8002 等）齐备。
- apply 的进程门禁是硬门禁：有相关进程在跑时直接退出码 1，不会「半推半就」写盘。verify 的「按 patchspec 反向还原=改前字节」是「只改了这些行」的强证明。
- 启动成功判据（比肉眼扫日志可靠）：① 两服日志出现 `Caching script files done.` + `Server Activation Completed` + `launcher:on`（本轮 CH1 64s / HOUSE 65s）；② `cache\script_cache\mint@cache.xml` 重生成时间（14:50 / 14:52）证明脚本**整体编译通过**；③ 异常行数对照改前基线——CH1 9 条 `NPC failed to enter region` 属历史噪音、HOUSE 0 条。
- HOUSE 按设计 `Skip Loading FieldQuestMgr...(Housing Server)`，CH1 才 `Loading FieldQuestMgr...`；不要把它当缺失。
- 踩坑：生产 `_logs\CH1.log`、`HOUSE.log` 被运行进程占用，`mem.ps1 log -Files` 取哈希会失败（`The process cannot access the file`）。做法：先 `Copy-Item` 一份只读快照到 `06_Documentation\G22-318\_work\logsnap\*.snapshot`，再用快照路径登记。
- 交付与台账：apply 日志 `07_Deploy\G22-317\apply_20261224_144645.log`；CHG-20261224-016 / TEST-20261224-013 / TODO-20261224-020 / 交接摘要首条；备份 `_backups\20261224_G22-317` 仍在，`rollback.ps1` 需先停服。
- 待办：满背包实机三项（委托奖励不扣券 / 邀请不吃凭证 / 图腾置换保留原属性），服务端无 GPU 必须另机执行。

## G22-318 127 处「先扣后发」同类写法审计（只读，2026-12-24）

- 口径：127 处 / 113 文件，来源为 G22-317 普查的 T1 未判空集合（另有 T2 4 处已判空，不计）。CH1 与 HOUSE 共用同一 `data\script` 内容，故为「单服点数 × 双服一致」，不存在双服差异数。
- 结论：**P0=0 / P1=17 / P2=12 / P3=95 / 已修 3**（合计 127）。
- **可达性是定级的分水岭（本轮最关键方法改进）**：同一段烂代码，挂载与否差整整两级。用三源交叉核验入口真实存在——
  - `data\db\NPCScriptLink_KOR.xml`（唯一在用的挂载表，另有 3 个 `.bak_20261215*`）+ `data\db\NPC.xml` + `NpcInfo.xml` 检索脚本名；
  - `data\db\itemdb.xml` 检索道具 ID（注意 ID 是 7 位，如 `50101001`、`30000001`、`2010001`，不要用 8 位猜）；
  - 全树 `extern ("data/script/...")` 引用计数。
- 实测结果：`peelspecial` / `jinjienpc` / `tailormgr` / `duanzaoshi` **已挂载→可达**；`blackmarket`（4 处）/ `gmpanel` / `vippanel` **零引用→未挂载→静态不可达**，由 P1 降 P3，并注明「一旦挂载立即升 P1」。`comTotem.onOpenBox` 由 `item50101001..item50102024.mint` 调用且箱体在 itemdb 存在 → 可达。`Skill50063.mint` 按 `Skill<id>.mint` 自动绑定 + `52162` 在 itemdb 与中国券表都有 → 可达。
- P1 分布（17）：`duanzaoshi` 8（ComposeGem / OnPomieLevel / OnDuoheLevel / ForgeAccKnight / ForgeArmor51 / ForgeArmor41 / CraftWeapon / OnWeaponForge）、`jinjienpc` 2（OnWeapon / OnRelic）、`tailormgr.OnExchange`、`peelspecial.onPeelSpecial`、`effecttool::UpdateTool`（同文件 AddTotem 已修、此函数未修）、`comReward.RewardMessage`（星辰矿石→钥匙）、`comTotem.onOpenBox`（先建不判空、后无条件删箱）、`Skill50063.BondingCharacter`（删 52162 后双角色 AddItemEx 直接写属性）、`prop_event.OnExchangeWishToGift`（许愿签先删、DoStript 发奖零判空，条件可达）。
- 两个额外发现：① `tailormgr.OnExchange` **L349 数量预检误用 `_needitemid1`（应为 `_needitemid2`）**，与「先扣后发」方向相反——扣不足也照样发奖，属重复获利口子；② `duanzaoshi`/`blackmarket` 一族普遍在 `AddItemEx` 之后**无条件** `SetString/SetU32/SetExtraDesc/TransferMetalware`，满包时是「材料已扣 + 空对象写属性」双重问题，修的时候必须连属性写入一起挪到判空之后。
- 80 个礼包模板（`Event\Item\item*.mint::UseKeepBundleItem`）判 P3 的结构性理由：先删 1 个礼包**正好回收 1 格**，再发 1 件 → 自释放槽位，正常不会满包丢失；只有「一次发多件」或「count 超堆叠上限」才溢出。
- 通过代码印证 G22-317 修复已生效：`questnpc.OnReward` L269/275/282 三次 `IsNull` 判空 + 反向撤回、`invitation.OnTalk` L64 建→L65 判空→L84 删旧、`effecttool.AddTotem` L394 建→L395 判空→L404 才销毁旧图腾，可直接当其余 17 处的改法模板。
- 待取证：`AddItemWithEffect`（全树 8 处）与 `RcvItem` 的满包语义仍是 UNKNOWN，直接决定 720003-720009 钥匙族、`comReward` 造钥匙、樱花树三族最终定级。
- 交付：`06_Documentation\G22-318\G22-318_报告.md` + `G22-318_审计清单.csv`（127 行逐点：宿主/判空/定级/可达性/失败后果/依据/建议）；台账 D-20261224-013 / TEST-20261224-014 / TODO-20261224-021 / TODO-20261224-022。
'@
Add-Content -LiteralPath $k -Value $add -Encoding UTF8
"appended bytes=" + (Get-Item $k).Length