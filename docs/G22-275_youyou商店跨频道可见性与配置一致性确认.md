# G22-275｜`_youyou` 商店跨频道可见性与配置一致性确认（只读）

- 任务编号：G22-275
- 执行日期：2026-12-23
- 前置：G22-274（youyou.mint 接入 Shop_youyou）、TODO-20261223-026
- 本轮性质：**只读**，正式环境 **0 改动**，未启停任何服务，未清缓存
- 证据等级：E1 静态（配置层 + 编译缓存层双重证据）；E0 实机 **NOT RUN**

---

## 0. 结论速览

| 问题 | 结论 |
|---|---|
| house 是否加载 `_youyou` | **定义加载，运行期从未实例化** |
| house 玩家能否接触该 NPC | **不能** |
| 两频道脚本差异 | house = 1,512 B 旧版；ch1 = 5,192 B；diff 60 行 = G22-274 的 4 处新增 |
| 是否建议同步商店 | **不建议**（无意义；且 house 频道本身当前不可用） |
| 若将来同步的最小范围 | 单文件 `GameServer64_house\data\script\Zhengzong\enternpc\youyou.mint` |
| 本轮正式环境修改 | **0** |

---

## 1. 两频道基础配置对照

| 项 | ch1 | house | 是否相同 |
|---|---|---|---|
| ServerInfo `SERVER_NAME` | 틉돛1 | house | 不同（正常） |
| `SERVER_PORT` | 21020 | 11031 | 不同 |
| `SERVER_PORT_NPC` | 11022 | 11033 | 不同 |
| **`CHANNELGROUP`** | **0** | **1** | **不同（关键）** |
| `CAPACITY` | 500 | 100 | 不同 |
| `ChannelInfo.xml` | 1,268 B `6636a7cc6f99` | 1,268 B `6636a7cc6f99` | **字节完全相同** |
| `NpcInfo.xml` | 1,078,246 B `12f06f8f85a1` | 同 | **完全相同** |
| `NPCScriptLink_KOR.xml` | 753,940 B `771c96f1de77` | 同 | **完全相同** |
| `RegionProperty.xml` | 40,894 B `651d1df4b27c` | 同 | **完全相同** |
| `NPC.xml` | 4,305,566 B `f9bdafc0a5cf` | 4,305,562 B `4953b60c735d` | 差 4 字节（仅两处 `<pos .../>` 空格，与 youyou 无关） |
| `itemdb.xml` | 44,076,995 B | 同 | 完全相同 |
| mint 总数 | 8,607 | **9,142** | **不同（house 多 535 个）** |

> 两频道 `ChannelInfo.xml` 字节完全相同，说明“哪个频道加载哪些 region”**完全由 ServerInfo.ini 的 `CHANNELGROUP` 值决定**，不是靠各自的 ChannelInfo 内容区分。

---

## 2. house 是否加载 `_youyou` —— 分两层看

### 2.1 配置层：NPC 定义存在

`GameServer64_house\data\db\NPC.xml` 中确实有：

```xml
<npc name="_youyou">
    <base race="10001" age="17" level="1" ap="7" title="" />
    <scale height="1" fat="1.000000" upper="1.000000" lower="1.000000" />
    <face id="3970" skincolor="19" eyetype="401" eyecolor="236" mouthtype="187" />
    <hair id="3022" color="004070A0" />
    <extra c1="00808080" c2="00808080" c3="00000000" />
    <pos region="14" x="35323" y="36930" dir="30.0"/>
    ...
```

- 与 ch1 的 `_youyou` 定义**逐字段完全一致**（含 `region="14"` x=35323 y=36930）
- `NPCScriptLink_KOR.xml` 与 ch1 字节相同 → 绑定 `youyou → data/script/Zhengzong/enternpc/youyou.mint` 同样存在
- 整个 `NPC.xml` 两频道只差 4 字节，且这 4 字节在别的 NPC 的 `<pos .../>` 空格上，与 youyou 无关

**所以：house 的 NPC 定义里“有” `_youyou`，脚本绑定也“有”。**

### 2.2 运行层：从未实例化（决定性证据）

`mint@cache.xml` 是脚本**按需编译**的登记表（NPC 被实例化时才加载并编译其脚本）。做磁盘 ↔ 缓存的全量比对：

| 频道 | 磁盘 mint | 缓存登记 | 未编译 | youyou 是否在缓存 |
|---|---|---|---|---|
| **ch1** | 8,607 | 8,607 | **0** | **是** |
| **house** | 9,142 | 9,141 | **1 —— 就是 `data\script\zhengzong\enternpc\youyou.mint`** | **否** |

house 唯一的“未编译”项恰好就是 `youyou.mint`，且缓存里连一条 youyou 记录都没有。

> 比对方法备注：`mint@cache.xml` 是 cp949 编码，中文目录名（如“副本”）在 cp949 里落成乱码，直接按字符串比对会误报 537 条差异；必须 `cp949 encode → gb18030 decode` 还原文件名后比对，才得到真实的“未编译 = 1”。

**结论：house 服跑过 9,141 个脚本，唯独从未加载 `_youyou` 的脚本。**

---

## 3. 为什么 house 不加载 region 14（配置层根因）

### 3.1 ChannelGroup 定义（两频道同一份文件）

```xml
<ChannelGroup ID="0" Default="true"  LoadField="true"  LoadHousingRegionGroup="" ... />
<ChannelGroup ID="1" Default="false" LoadField="false"
              LoadHousingRegionGroup="30|2000|2001|2002|2003|2004|2005|2006|200103|200104|2147483653" ... />
<ChannelGroup ID="2" Default="false" LoadField="false"
              LoadGuildWarRegionGroup="200136|2147483657" ... />
```

### 3.2 各频道归属

- **ch1 = ChannelGroup 0**：`LoadField="true"` → 加载野外/城镇 field region，**包含 region 14**
- **house = ChannelGroup 1**：`LoadField="false"` + `LoadHousingRegionGroup` 白名单 11 项 → **只加载房屋区**
- region 14 **不在**该白名单（白名单里是 30、2000–2006、200103、200104、2147483653）

### 3.3 region 14 的身份（旁证）

- `RegionProperty.xml`（113 条属性覆盖表）**没有 region 14 的条目** → region 14 用默认属性，不是特殊/housing 区；同表中 200/201/202/203 明确标注为“두갈드/센마이 하우징 리전”（都格尔德/森迈房屋区），即真正的 housing region
- `RegionLinkInfo.xml` 中 region 14 带**十余条 portal**，双向连通 region 1 / 20 / 21 / 其它野外（如 `exit_x 35263.8 / exit_z 38723.4` 与 `_youyou` 坐标 35323/36930 同一片地）→ region 14 是标准的 Uladh 大陆野外图，只能从野外走进去

**推断链（E1，配置层可证）：house 只加载房屋区 → region 14 不加载 → region 14 上的 `_youyou` 不会 spawn → 玩家在 house 频道走不到它。**

---

## 4. house 频道当前状态（补充发现）

这些不改变结论，但说明“即使镜像也无从验证”：

1. **未在运行**：端口 11031 / 11033 / 21020 / 11022 全部未监听，服务端进程为 0（只读确认，未启停）
2. **日志为空**：`GameServer64_house\Log\` 下文件数 **0**
3. **NPC 客端登录失败**：`GameServer64_house\UserNofify-Log.txt`（153,285 行，末条 2026-12-14 22:09:52）
   ```
   GLOBAL::UserLogin
   Return:-1 UserID:npchouse Tried:6
   ```
   → house 的 NPC 客端（08b，code:1215）最后一次尝试登录**返回 -1 失败**

---

## 5. 两个 `youyou.mint` 的实际差异（逐行，不只比大小）

| 项 | house | ch1 |
|---|---|---|
| 大小 | 1,512 B | 5,192 B |
| SHA256 | `9e7581490911f8f962a2714b6a1c604f0997c1fd4685d98c1fbcdd404fe58208` | `338267d725d682a83a3ef777046ed0d4c8543c4e3818fce2272ebf4a5f0a3968` |
| 行数 | 40 | 92 |
| 与 G22-274 改前版 | **字节完全相同**（即 house 保持原始版本） | 已改 |

`difflib` 逐行 diff（house → ch1，共 60 行差异），全部为 G22-274 的 4 处新增、**无一处删除或改写**：

1. `@@ -4,0 +5,19 @@`：`OnLogin` 内建店 19 行（`shop npcshop;` + `CreateShop(`Shop_youyou`, true)` + `IsNull()` 判空 + 2 个 `AddTab` + else Echo）
2. `@@ -9,0 +30,24 @@`：新增 `OnChangeShopDay` 共 24 行（2 个 tab 名 + 16 条 `AddItemEx`）
3. `@@ -22,0 +67 @@`：`OnTalk` 描述新增 1 行“也可以看看我备着的一些日常用品。”
4. `@@ -23,0 +69 @@`：新增「商店」按钮 1 行
5. `@@ -32,0 +79,6 @@`：新增 `@shop` 分支 6 行（`ShowTalkMessage` + `OpenNPCShop` + `return`）

> 即：house 保持“骑士团回忆 + 传送”原样，ch1 是“原样 + 商店”。

---

## 6. house 是否具备同样的商店 API

具备，无需另装：

| 项 | ch1 | house |
|---|---|---|
| `Zhengzong\shangdian.mint` | 19,140 B | **19,140 B（同尺寸存在）** |
| 全频道 `CreateShop` 调用总数 | 373 | **514** |
| mint 总数 | 8,607 | 9,142 |

house 的 `CreateShop` 调用比 ch1 更多，说明商店脚本机制在 house 完全可用，**技术层面“能同步”没有障碍**。

唯一注意：house 的 `data\script` 比 ch1 **多 535 个脚本**，两频道脚本集不是子集关系 → **绝不能整目录镜像**，只能单文件覆盖。

---

## 7. 执行决定（按任务卡 §三 规则）

任务卡规则：
- 玩家无法接触 → 保留旧版，不做无意义同步
- 玩家能接触 → 建议同步

**本轮判定：玩家无法接触（配置层 + 运行期双重证据），故不提议同步。**

### 7.1 判定

- `D-20261223-022`：**house 频道不同步 `Shop_youyou`**，保留 1,512 B 原始脚本
- 理由：① region 14 不在 house 的 LoadHousingRegionGroup；② house 缓存显示该脚本从未编译（从未实例化）；③ house 频道本身未运行（日志空、npchouse 登录 -1、端口未监听）——同步了也无从验证，属无意义改动

### 7.2 什么情况下需要重新评估

满足任一条件时，应重新提出同步：

1. house 的 `CHANNELGROUP` 被改成 0（或 `LoadField` 改 true）
2. house 的 `LoadHousingRegionGroup` 白名单里加入了 region 14
3. 有实机证据显示玩家在 house 频道确实遇到了 `_youyou`

---

## 8. 若将来同步：最小范围与回滚

（本轮**不执行**，仅为将来备查）

### 8.1 最小文件范围

**1 个文件**：

```
D:\g22\_newshop\server\GameServer64_house\data\script\Zhengzong\enternpc\youyou.mint
```

不需要动：house 的 `NPC.xml`（`_youyou` 已存在且与 ch1 一致）、`NpcInfo.xml`、`NPCScriptLink_KOR.xml`、`itemdb.xml`、`ChannelInfo.xml`、数据库、客户端。

### 8.2 同步方式

```powershell
# 1) 备份 house 原件
Copy-Item -LiteralPath "D:\g22\_newshop\server\GameServer64_house\data\script\Zhengzong\enternpc\youyou.mint" `
  -Destination "D:\G22_PROJECT_MEMORY\_backups\<时间戳>\house_youyou.mint" -Force
# 2) 用 ch1 已验证版覆盖（商品/价格/对话/购买行为天然一致：同一份字节）
Copy-Item -LiteralPath "D:\g22\_newshop\server\GameServer64_ch1\data\script\Zhengzong\enternpc\youyou.mint" `
  -Destination "D:\g22\_newshop\server\GameServer64_house\data\script\Zhengzong\enternpc\youyou.mint" -Force
# 3) 校验 SHA256 必须 = 338267d725d682a83a3ef777046ed0d4c8543c4e3818fce2272ebf4a5f0a3968
```

- 一致性保证：直接复制同一份字节 → 两频道商品、价格、对话、购买行为**逐字节一致**
- 缓存：house 的 `cache\script_cache\mint@cache.xml`（1,715,835 B）独立于 ch1；`Copy-Item` 会带上 ch1 文件的 mtime 还是当场 mtime 需要注意——**若 mtime 与 house 缓存登记值相同，将不会重编译**。house 缓存里当前没有 youyou 条目（首次编译），因此首次同步会正常编译；**后续再改时**必须显式刷新 `LastWriteTime`（与 G22-274 §6.1 同一机制：缓存键 = mtime）
- 生效前提：house 服必须重启（由用户手动，本轮不启停）
- house 的 NPC 客端（08b，code:1215）也需正常登录，否则 NPC 不驱动

### 8.3 回滚

```powershell
Copy-Item -LiteralPath "D:\G22_PROJECT_MEMORY\_backups\<时间戳>\house_youyou.mint" `
  -Destination "D:\g22\_newshop\server\GameServer64_house\data\script\Zhengzong\enternpc\youyou.mint" -Force
(Get-Item "D:\g22\_newshop\server\GameServer64_house\data\script\Zhengzong\enternpc\youyou.mint").LastWriteTime = Get-Date
# 校验回 9e7581490911f8f962a2714b6a1c604f0997c1fd4685d98c1fbcdd404fe58208
```

> 注意：house 缓存里若有 youyou 条目（说明同步后编译过），回滚时必须刷 mtime 触发重编译，否则仍跑新脚本。

---

## 9. 边界声明

- 未启停任何服务（收工时 11031/11033/21020/11022 仍未监听）
- 未建测试服/隔离环境
- 未触碰玩家数据
- 未修改任何正式文件（本轮 0 改动）
- 未清理全局脚本缓存
- 未修改内文商店或任何其他 NPC
- 唯一一次写盘是本报告与台账

---

## 10. 关联

- G22-274：`_youyou` 接入 Shop_youyou（CHG-20261223-015 / TEST-20261223-022 / D-20261223-021）
- G22-273：内文商店复用研究（D-20261223-020）
- 本轮台账：INV-20261223-005、TEST-20261223-023、D-20261223-022、TODO-20261223-027

（E1 静态双重证据：配置层 ChannelGroup/region 白名单 + 运行层脚本编译缓存；E0 实机 NOT RUN，未混用。）
