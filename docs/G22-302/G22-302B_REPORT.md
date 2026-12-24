# G22-302B 新手引导沉浸感修正（狐狸伤害飘字场景限定 + 接待员名称收口）

- 任务：G22-302 第一项（飘字限定）、第二项（接待员名称）
- 执行时间：2026-12-24 10:00–10:30（本地）
- 环境：`D:\G22_CENTER\01_Server\Production`（ch1 + house 双端同步）
- 服务状态：**全程未启停任何服务**（CH1 = GameServer(x64) PID 13536，2026-12-24 09:19:02 起，21020/11022 LISTENING）

---

## 0. 结论摘要

| 项 | 结论 | 证据等级 |
|---|---|---|
| ① 狐狸伤害飘字限定 | **已改**：`comDamage.mint` 的 `SayToAll` 改由副本级标记 `TutorialDamageTip` 控制，仅骑士团教程脚本置位；其余 46 个 dungeon2 副本不再冒教程提示 | E1（静态闭合），实机 PENDING |
| ② 接待员名称「娜儿」 | **无需再改**：G22-304 已把 `NpcInfo ID=7303` 指向 `10047`「骑士团执事」，本轮复核链路完全闭合；用户所述"模型换了名还是娜儿"对应的是 G22-300 阶段（当时 7303 仍指 10034 娜儿） | E1，实机 PENDING |
| 当前正式环境 | 本轮 3 个文件改动未进入运行内存，**需下次重启 CH1 才生效**（未擅自重启） | E1 |

---

## 1. 第一项：狐狸中文伤害飘字限定为骑士团教程

### 1.1 触发链（全部实证，E1）

```
玩家攻击怪物
  → 副本脚本 SetOnHitFunction("…::OnHitMonster")
  → comDamage.mint::OnHitMonster（L7-30）
        入口闸门 L11: if (!_monster.IsKnownSkill(50016)){return;}
  → OnActionSkill L445 → AddDamageFloat(...)
     （烟幕/精英路径 checkMonsterCondition L712 同一函数）
  → AddDamageFloat L1239-1266
        L1262 _dmgdesc = "命中！造成 " + ToString(_damage) + " 点伤害"
        L1265 _monster.SayToAll(_dmgdesc)   ← 中文教程提示在此发出
```

关键点：`50016` 由 **`comDamage.mint::InitMonsterData` L1177** 统一给怪物打上（同函数还加异界护甲 293、按难度设血）。`InitMonsterData` 被 **46 个 dungeon2 副本** 引用（2000xxx 龙系、2001xxx、2002xxx、2003xxx、2200001Kraken 等），因此这些副本打任何怪都会冒这条教程文案——这才是"普通狐狸也显示"的真实来源，而不是野外。

野外地图怪物不加载 dungeon2 脚本，本身不进入该链（静态结论）。

### 1.2 改动方案（最小、按场景判定，不按怪物名）

用 dungeon2 自带的跨脚本数据容器 `SetData/GetData` 做副本级标记（同一 dungeon 对象跨脚本共享已被现役代码双向证实：comDamage L788 写 `HardLevel`、教程 `UpdateCaption` L81 读 `HardLevel`）。

**A. `dungeon2\comDamage.mint`（UTF-8 + BOM，L1265-1266）**

```diff
-	_monster.SayToAll(_dmgdesc);
+	int _tipon = 0;_dungeon.GetData("TutorialDamageTip", _tipon);
+	if (_tipon > 0){_monster.SayToAll(_dmgdesc);}
```

**B. `dungeon2\2309151KnightTutorial.mint`（UTF-16LE + BOM，OnCharacterEntered L251 后）**

```diff
 	_dungeon.SetData("dungeonState", 0);
+	_dungeon.SetData("TutorialDamageTip", 1);
```

**C. `dungeon2\2309152KnightTutorial2.mint`（UTF-16LE + BOM，OnCharacterEntered L169 后）**

```diff
 	_dungeon.SetData("dungeonState", 0);
+	_dungeon.SetData("TutorialDamageTip", 1);
```

- 教程 1（2309151，入口 `item50000002.mint:106 CreateAndEnterDungeon2(1000,2309151)`）内有两只 `BrownFox`（L127 普通攻击练习、L192 重击练习）→ 仍显示提示。
- 教程 2（2309152，由 `kaour1.mint:48 _missid=2309152`、`xiuanjiaoxue2.mint:25`、`goblet.mint:47` 关联）内是 `SN_MnnPuppet` 人偶 → 同属训练场景，保留提示。
- 未改动：`OnHitMonster` 入口闸门、伤害计算、`CheckHolySkill`、`DamageData/Word*` 那一整套伤害字体系统。仅"聊天/头顶文本"这一条被加闸。

### 1.3 主动回退过一处（避免非必要改动）

`2309151Test.mint` 一度同样打标，但全 script 目录检索 **0 处引用**（G22 自建死副本），按"最小改动"原则已从备份**恢复原样**（SHA256 回到 `b84a5db4…`）。

### 1.4 静态验证

| 检查 | 结果 |
|---|---|
| 键名全局唯一性 | `TutorialDamageTip` 全 script 仅 4 处：comDamage L1265、2309151 L252、2309152 L170（Test 已回退） |
| 正文完整性 | 三个文件"去掉新增行后"与备份逐字节一致（True/True/True） |
| 编码保真 | comDamage 仍 `EF BB BF` + UTF-8；两教程仍 `FF FE` + UTF-16LE（G22-300 的编译故障即由此而来，本轮显式校验） |
| 换行保真 | 全部 CRLF 未变 |
| ch1/house 一致性 | 三文件两侧 SHA256 完全相同 |

---

## 2. 第二项：新手接待员名称（结论＝已被 G22-304 修复）

### 2.1 现行链路（E1）

| 环节 | 实测值 |
|---|---|
| `NPC.xml` `_xinshou`（ch1 第 39093 行起） | `feature="gfDramaIria"`、`<base race="10001" title="0"/>`、`pos region=1 x=13240 y=38398`、6 件装备；**无 `localname` 属性**（全文件 71 个 `localname` 中不含 `_xinshou`） |
| `NpcInfo.xml` | `ID="7303" GeneralName="xinshou" LocalName="_LT[xml.npcinfo.10047]" DisplayNameType="all"`（G22-304 由 `npcinfo.123` 改来，并移除 Icon/BGM 字段） |
| 服务端文本表 | 无（`NpcInfo.xml` 不含中文文本，只存键） |
| 客户端文本表（data） | `02_Client\Client\data\local\xml\npcinfo.china.txt`：`10047 骑士团执事` |
| 客户端文本表（pack 内） | `470_SQ.pack` → `local\xml\npcinfo.china.txt`（71,648 B，逐字节与 data 版一致）：`10047 骑士团执事` |

结论：名称显示应已是「骑士团执事」，**再改会重复施工**。

### 2.2 关于"用户看到娜儿"的解释（时间线）

- G22-225（12-21）记录：当时 `_xinshou` 头顶显示 `10034`＝娜儿，模型 race318（娜儿外观）。
- G22-300（12-24 前段）只换模型、未改 NpcInfo → **"模型换了、名字还是娜儿"正是这个阶段**，与用户描述完全吻合。
- G22-304（12-24 00:17）把 7303 改为 10047 → 该问题已闭环。

### 2.3 复核过但排除的三种可能

1. `feature="gfDramaIria"` 覆盖名称 —— 排除：G22-304 之前 7303 指 123 时头顶显示的是「迪恩」系列命名，说明名称确实取 7303，而非 feature 回退。
2. 客户端文本表未更新 —— 排除：data 与 pack 两份 `10047` 均为「骑士团执事」。
3. 看到的是隔壁 `_shangdian01`（7300→10034 娜儿）—— 已核实该实体 G22-225 起即隐至 `region=22`，r1 场景内不可见；仅作为"若实机仍见娜儿"的排查分支保留。

---

## 3. 改动清单与前后 SHA256

| 文件（ch1 = house） | 改前 | 改后 |
|---|---|---|
| `data\script\dungeon2\comDamage.mint` | 65,285 B `fb0833b48177344bc06853d9435831513e08247026cc1568eb259015574d0160` | 65,366 B `714d08c797b94179d771f8f09b9ec01666e8949282a86d7953bb9cdd3d24ca14` |
| `data\script\dungeon2\2309151KnightTutorial.mint` | 22,004 B `7f34af1989915e1bb7b976055ff038e2bdaaee96a5a981924e80b48a02686107` | 22,092 B `d8cd69e05ee11d4f97dc19da3f0dcd7694a2ff628fe39709d173ae62e96b756d` |
| `data\script\dungeon2\2309152KnightTutorial2.mint` | 16,534 B `5625aa94619ce9dc929afa7c0c74d20496149c41e63b0001a16d1897201e0fb4` | 16,622 B `6afa6ceffc7269c2a615558cc0683ad03a17225cb111c4558a5f62ad4495b88c` |
| `data\script\dungeon2\2309151Test.mint` | 20,136 B `b84a5db43293791cdba297993c521eba760928936a42a3561c52a20552119798` | **未改（已回退原样）** |

- 备份：`D:\G22_CENTER\03_Project_Memory\_backups\20261224_G22-302\`（`ch1\`、`house\` 各 4 份 + `manifest_before.txt`）
- 空间：改动净增量 +261 B（三文件）；备份副本 8 份约 176 KB；D 盘改动前 105.51 GB 可用，改动后 105.51 GB（四舍五入无变化）

## 4. 回滚方案

1. 从 `_backups\20261224_G22-302\ch1\` 与 `house\` 分别复制四个文件回原路径；
2. 复核 SHA256 等于上表"改前"值；
3. 三文件均为纯文本脚本，回滚不影响数据库、角色数据与已生成的运行缓存；
4. 回滚后需重启 CH1 才回到旧行为（脚本改动不热加载）。

## 5. 未验证 / PENDING（不伪造 PASS）

| 项 | 状态 | 验证条件 |
|---|---|---|
| 教程副本内打狐狸仍显示「命中！造成 N 点伤害」 | **PENDING** | 重启 CH1 后用角色拿 50000002 传送石进 2309151 打两只 BrownFox |
| 其他 dungeon2 副本（如 2003xxx / 2001xxx）打狐狸不再显示教程提示 | **PENDING** | 同上窗口，进任一非教程副本打怪 |
| 接待员头顶名牌＝「骑士团执事」 | **PENDING** | 重启后到迪尔科内尔 (13240,38398) 看名牌与对话标题 |
| mint 编译成功（改动是否语法无误） | **PENDING（静态无法编译）** | 重启时看 `_logs` 与 `.code` 生成；若失败立即按 §4 回滚 |

静态风险提示：mint 无离线编译器，`int _tipon = 0;` 与 `GetData(键, int变量)` 的写法与现役代码同构（如 L361 `int _dungeonbuff = 0;_dungeon.GetData("dungeonBuff", _dungeonbuff);`），语法风险低但只能由重启验证。

## 6. 未做的事（边界声明）

- 未重启、未停止任何进程（CH1 仍跑 09:19 启动的旧编译结果）。
- 未改数据库、角色数据、道具、任务、商品、客户端资源、发布链。
- 未再动 `_xinshou` 的 NPC.xml / NpcInfo.xml（G22-304 已定型）。
- 未触碰保护账号 <受保护账号> / <受保护账号2>。
- 未新建测试服或隔离环境。
