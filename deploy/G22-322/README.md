# G22-322 部署包（新手接待员 名称/称号/外观 修复）

**当前状态：已构建、静态与离线仿真通过；生产零写入，等待部署批准。**

- 详情与根因：`D:\G22_CENTER\06_Documentation\G22-322\G22-322_完成报告.md`
- 清单：`MANIFEST.csv`（4 个服务端文件）；`SHA256SUMS.txt`（包内全部文件）

## 一句话说明改了什么

| 问题 | 改法 |
|---|---|
| 名牌显示「娜儿」 | 服务端 `NpcInfo.xml` ID=7303 改为 `_LT[xml.npcinfo.469]`；客户端 pack 内名称表把无人引用的键 `469` 由「村民」改为「莱恩」（**等长原地补丁**，整包体积不变） |
| 头顶显示「萌新接待员」 | 同一条 `NpcInfo` 的 `DisplayNameType` 由 `all` 改 `name_only`（隐藏阵营名） |
| 外观仍像娜儿、与邓肯重复 | `NPC.xml` 的 `_xinshou` 块：`race` 10001→10002（成年男性），face 4900 / hair 4021，装备换骑士团三件 15057/17066/18391；`pos`/`extra`/`feature` 不动 |

CH1 与 HOUSE 各改 `NpcInfo.xml`、`NPC.xml` 两份，共 4 个文件；另加客户端 1 个段 + 松散副本 + 发布链（chunks、两份 files.txt、verify_cache.txt、签名）。

## 维护窗口操作（需批准）

```powershell
# 1) 先用编号 bat 正常停服
# 2) 只读预检
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-322\precheck.ps1
# 3) 部署（-BumpVersion 让玩家端拉新块：1.5.97 -> 1.5.98）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-322\apply.ps1 -BumpVersion
# 4) 分阶段启动 + 观察 8-10 分钟日志
# 5) 失败回滚
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-322\rollback.ps1
```

`apply.ps1` 内置硬门禁：任何游戏进程存活或关键端口在监听 → 直接中止，不写一个字节；改前哈希、备份哈希、staged 哈希任一不符 → 中止。

## 不做什么

- 不改数据库、不改玩家数据、不开箱、不动受保护账号 <受保护账号> / <受保护账号2>。
- 不追加包尾字节（否则启动器会全量下 433MB）。
- 不改启动脚本；开服仍走 `00_一键启动` / 编号 bat。

## 备份与回滚点

- 服务端：`D:\G22_CENTER\03_Project_Memory\_backups\20261224_G22-322\{CH1,HOUSE}\{NpcInfo.xml,NPC.xml}`
- 客户端：`...\20261224_G22-322\client\`（原始 pack 段、原名称表、原 chunks、原 files.txt 行、原 verify_cache）
