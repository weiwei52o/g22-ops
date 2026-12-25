# G22-393｜itemdb Locale 生效规则与生产差异基线调查报告

- 报告编号：G22-393
- 执行日期：2026-12-26
- 执行环境：DESKTOP-IAI62H7（Windows，PowerShell），只读分析
- 任务性质：**只读调查**。不改生产、不部署、不启停服务、不碰账号与数据库
- 生产数据指纹（全程未变）：`itemdb.xml` 44,076,995 B / 40,647 行 / SHA256 `94B0E7FCA750C8873F9F98904EA832F2A08634377527A9901BAF117B5F58C021`
- 结论等级：A 段 **PASS（含 1 项明确残余不确定 + 2 项真实缺陷候选）**；B 段 **PASS**；生产零写入 **PASS**

---

## 0. 结论先行

| 编号 | 结论 | 判定 | 证据 |
|---|---|---|---|
| A-1 | `itemdb.xml` 的 `Locale` 是**逐行持久化的语义字段**（不是注释），取值 `korea / china / japan / taiwan / usa / europe`，支持 `!` 否定前缀与大小写变体 | 确认 | E1-02、E1-03、E1-05 |
| A-2 | 服务进程的 locale 由启动参数注入：所有业务 bat 均为 `setting:"file://data/features.xml=Regular, China"`，脚本层用 `GetLocale().LowerCase() == \`china\`` 直接分支，**G22 现役 locale = china** | 确认 | E2-01、E2-02、E2-03 |
| A-3 | 加载期存在专职的 **locale 感知重复校验 `CheckItemByLocale`**：按 ID 取已有条目、比较 locale 字段 + 3 个 dword，与当前服务器 locale 比对后返回 0/1/2 三态；**不同 locale 的同 ID 行不是覆盖关系，而是并存、运行期按当前 locale 取用** | 确认 | E1-06、E1-07 |
| A-4 | 557 个「Category 跨行不一致」ID 中，**只有 226 个与 Locale 有关**；**331 个与 Locale 无关**（官方同一 ID 多条通用行的重复定义） | 确认 | E3-01、E3-03 |
| A-5 | 557 中 **223 个可确定**（81 个有 china 行确定判 china 行；142 个只有一个适用行）、1 个否定语义确定、**331 个属官方重复定义歧义**（首行/末行取舍未取得代码定序）、**2 个真实缺陷候选**（85028、86086） | 确认+残余 | E3-02、E3-03 |
| A-6 | 85028（Large Blessing Water）、86086（Feather of Phoenix For Party）在**中国服无任何适用行**（既无通用行也无 china 行），而脚本确实在发放 → **真实缺陷候选**；且客户端名称表 `ItemDB.china.txt` 同样无此两 ID，修复需跨端，本轮不实施 | 确认 | E3-04、E3-05 |
| A-7 | 91287 的 5 条大写 Locale 行（China/Europe/Japan/Taiwan/USA）Category 与 korea 行**完全相同**，仅文本键不同 → **即使大小写被视为不同 locale，也不改变语义** | 确认 | E3-06 |
| B-1 | 生产 vs 官方母本：行数同为 40,647，差异 **89 行**，分属 **8 个道具 ID + 81 行注释**（此前「9 个 ID」实为「8 个 ID + 1 类非道具行」） | 确认 | E4-01、E4-02 |
| B-2 | 8 个道具 ID = 92392 / 92393 / 92394 / 92395 / 92396 / 93848 / 50100950 / 60010031，全部为「官方 `Pawn` 金币占位 → 客户端真值」的已完成修复（TOOL-20261214-038），**必须保留、禁止回灌母本** | 确认 | E4-03、E5-01 |
| B-3 | 89 行归因可完整闭合：6 个 ID 的语义字段由 itemfix（12-14）引入；93848、60010031 在 itemfix 之前另有 `Inv_XSize/Inv_YSize 1→2` 更早修改；81 行注释由 commentfix（12-14 23:55）规范化 | 确认 | E4-04 |
| B-4 | 81 行注释为**中韩文分区注释的格式规范化**（如 `<!------常规武器------>` → `<!-- 常规武器 -->`），纯注释、不参与解析，净减小 93 字节，**保留** | 确认 | E4-02、E4-04 |
| C-1 | 本轮生产目录零写入，服务全程未启停 | PASS | §2、check_393.ps1 |

**唯一明确的残余不确定**：331 个「同一 ID 存在多条通用行且 Category 令牌集不同」的条目，若这些行都被加载，最终生效的是首行还是末行，本轮**未取得代码或运行期定序证据**（三条静态路径均失败，见 §3.9）。已在 `LOCALE_557.csv` 中逐条标注 `待查-重复定义`，不做推断。

---

## 1. 对象与口径

| 项 | 值 |
|---|---|
| 生产 itemdb（CH1） | `D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\db\itemdb.xml` |
| 生产 itemdb（HOUSE） | `...\GameServer64_house\data\db\itemdb.xml`（与 CH1 同大小同 SHA256） |
| 官方母本 | `D:\G22_CENTER\07_Deploy\G22-392\MASTER\itemdb.xml`（自 `server新商城.part01-03.rar` 提取） |
| 编码 | UTF-8 **带 BOM**（比较前已剥离 BOM） |
| 解析口径 | 以 `<Mabi_Item` 行计元素 40,402 条、唯一 `ID` 38,102 个、重复 ID 1,873 个；文件总行 40,647 |

「Category 跨行不一致的 ID」定义：同一 `ID` 在 `itemdb.xml` 中出现 ≥2 行，且这些行的 `Category` 属性不全相同。命中 **557** 个 ID（与 G22-392 的统计一致）。

---

## 2. 执行边界与零写入证明

| 约束 | 执行情况 |
|---|---|
| 不写生产 | 全部脚本只读；输出只落 `D:\G22_CENTER\07_Deploy\G22-393\` 下 `WORK\`、`EVIDENCE\` |
| 不启停服务 | 全程未执行任何 bat / 未拉进程；日志仅读取既有文件 |
| 不改 itemdb / 脚本 / 数据库 | itemdb SHA256 与登记值一致（见下表），脚本与 db 目录无本轮写入 |
| 不碰受保护测试账号（已脱敏） | 未连接任何数据库 |
| 不部署 G22-392 候选包 | 未触碰 `07_Deploy\G22-392\CANDIDATE\` |

四态指纹（本轮新取证，用于 B 段归因）：

| 状态 | 文件 | 大小 (B) | 行数 | SHA256 |
|---|---|---|---|---|
| 官方母本 | `07_Deploy\G22-392\MASTER\itemdb.xml` | 44,077,372 | 40,647 | `8560211C81E4B728DEF78553A480FD837FC59E9CBA9E3BE93469CE4CB96965D6` |
| itemfix 前现场 | `...\db\itemdb.xml.bak_20261214_2355_itemfix` | 44,077,372 | 40,647 | `85387D25EBFC0A05D8595F8B0D72B4F2453B75732AA4E857609F7642665B63DB` |
| commentfix 前现场 | `...\db\itemdb.xml.bak_20261215_commentfix` | 44,077,088 | 40,647 | `69D9E4EF7C5D8FEB960C3A59F1968E794A57FDDD66925ED9805A9258DADF11FA` |
| 现役生产 | `...\db\itemdb.xml` | 44,076,995 | 40,647 | `94B0E7FCA750C8873F9F98904EA832F2A08634377527A9901BAF117B5F58C021` |

> 注：`bak_*` 两份仍在 `db` 目录内（文件名以 `itemdb.xml.bak_` 开头，不是 `bak_` 开头，早期按 `bak_*` 前缀扫描会漏）。

被证二进制指纹：`StandardD64.dll` 21,319,168 B，SHA256 `FBE931A1AC3601E4A7A7510BEEBF3DA1AFF8DEB1A3C2A35086147DE4BDB7C035`（全程只读，未修改）。

---

## 3. A 段：Locale 生效规则

### 3.1 加载链路（五环闭合）

1. **启动参数注入 locale**：`06_主频道_CH1.bat` / `07_房屋服_HOUSE.bat` / `04b_拍卖行_Auction.bat` / `05_协调服_Coordinator.bat` / `08*_NPC客端_*.bat` 全部为
   `... setting:"file://data/features.xml=Regular, China"`（13 个 bat 实测一致）。
2. **资源根**：`ServerInfo.ini` 的 `[PATH] ASSET=` 指向本进程 `data` 目录（CH1 → `GameServer64_ch1\data`，HOUSE → `GameServer64_house\data`）。
3. **itemdb 路径**：`StandardD64.dll` 内 UTF-16 常量 `data/db/ItemDB.xml`，唯一 `lea` 引用位于 `LoadItemDB`（`0x1800B6040`），随后转调实际加载实现 `0x180038D2F`。
4. **locale 的读取**：`SItemDBDesc` 导出符号含 `GetLocale()` / `SetLocale(ECulturalInformationId)`，说明 locale 是条目对象上的持久化字段、类型为 `ECulturalInformationId` 枚举；另有 `CFeatureMatrix::GetLocale / GetLocaleString`、`stdapi_GetLocaleDir`。
5. **运行期取值**：`data\script\features.mint` 中大量 `if (GetLocale().LowerCase() == \`china\`)` 分支，直接证明运行期拿到的是 locale 名字符串、且比较时统一小写化。

### 3.2 Locale 的数据形态（生产 itemdb 实测）

| 取值 | 行数 |
|---|---|
| 无 `Locale` 属性（通用行） | 39,747 |
| `korea` | 692 |
| `china` | 279 |
| `japan` | 185 |
| `taiwan` | 175 |
| `usa` | 155 |
| `!korea` | 4 |
| `europe` | 3 |
| `China` / `Europe` / `Japan` / `Taiwan` / `USA`（首字母大写） | 各 1，全部集中在 ID 91287 |

两条形态证据：
- **`!korea` 否定式存在** → locale 匹配不是「字面精确等值」的朴素实现；
- **大写变体存在** → 解析层要么大小写不敏感，要么把 `China` 当成与 `china` 不同的区域（后者会使 91287 的 5 行成为「无人归属的死行」，但因其 Category 与 korea 行相同，语义无差，见 A-7）。

### 3.3 运行期 locale = china

- 13 个业务 bat 的 `setting:` 参数全部为 `Regular, China`（逐文件实测，见 E2-01）；
- `features.mint` 的 `GetLocale().LowerCase()` 分支把 `china` 与 `korea/japan/usa/taiwan/europe` 并列，证明这是同一套 locale 名字符串；
- 结论：**G22 现役进程的 locale 为 `china`**，`itemdb.xml` 中 `china` 行与通用行对本次运行有效，`korea/japan/taiwan/usa/europe` 专属行对中国服不生效（除被 `!` 语义或大小写规则改变归属，见 A-7）。

### 3.4 加载期校验：`CheckItemByLocale`

二进制取证（`StandardD64.dll`，21,319,168 B，ImageBase `0x180000000`）：

- UTF-16 消息串 `Item - ID[%d] ........ CheckItemByLocale ....... Invalid Item ID !!!` 位于文件偏移 `0xE19E50`（VA `0x180E1B050`）；
- 唯一 `lea` 引用在 `rva=0x48BF12`，所在函数起点 `0x18048BC10`（完整反汇编见 `EVIDENCE\04b_func_disasm.txt`，252 行）；
- 该函数语义（反汇编归纳）：**按 ID 在已加载集合中查已有条目 → 比较 `(Locale 字符串 + 3 个 dword 字段)` → 与当前服务器 locale（取自全局单例虚调用）比对 → 分支返回 0 / 1 / 2**；日志行号常量 `0x65f`(1631)、`0x6cb`(1739)；
- 属性名常量表（文件 `0xE89A00–0xE8A200`）含 `DB_StoreType / Text_Name0/1 / Attr_ActionFlag / Inv_XSize / Price_Buy` 等，但**不含 `Category`、`Locale`、`ID`** —— 三者被特判处理，说明 `Locale` 与 `ID`/`Category` 同属「结构性字段」而非普通属性。

→ 由此确认：**同 ID 不同 locale 的行是并存的多条描述，加载器按 locale 校验并保留，运行期按当前 locale 取用**；这解释了为什么官方数据里同 ID 可以有 korea/china/usa 多行而不冲突。

### 3.5 生效规则（R1–R6，附确定度）

| 规则 | 内容 | 确定度 |
|---|---|---|
| R1 | `Locale` 是逐行语义字段，缺省 = 通用行（全区域可用） | 确定（E1-02/03） |
| R2 | 同 ID 不同 locale 行并存，不互相覆盖；运行期按服务器 locale 取用 | 确定（E1-06/07） |
| R3 | 当前服务器 locale = `china`（启动参数注入） | 确定（E2-01/02/03） |
| R4 | 有 `china` 行时，中国服取 china 行（822→81 个 ID 属此类） | 确定（R2+R3 推论，与 226 个 locale 差异全部可解释） |
| R5 | 无 `china` 行、无通用行 → 中国服**该 ID 无定义** | 确定（85028、86086 实证：客户端/服务端均无） |
| R6 | 同一 ID 存在多条**通用行**且 Category 令牌集不同 → 首行/末行取舍 | **未定**（残余不确定，见 §3.9） |

### 3.6 557 个 ID 的逐项结果

已全部落盘：`LOCALE_557.csv`（557 行，UTF-8-BOM，列：ID / Rows / Locales / LineNos / HasChinaRow / GenericRows / ChinaEffectiveSource / ChinaEffectiveCategory / Determinacy / DiffCause / SemanticDiffFields / RiskTokens / Name）。

**确定性分布**

| 判定 | 数量 | 说明 |
|---|---|---|
| 确定 | 223 | 81 个有 china 行（china 行确定覆盖通用行）+ 142 个仅一个适用行、无歧义 |
| 确定(否定语义) | 1 | 命中 `!korea` 否定式的 ID |
| 待查-重复定义 | 331 | 同一 ID 多条通用行、Category 令牌集两两不同，官方数据自身歧义 |
| 真实缺陷候选 | 2 | 85028、86086 |

**成因分布**

| 成因 | 数量 |
|---|---|
| locale 差异（跨 locale 行的 Category 不同） | 226 |
| 重复定义（同一 locale 内多行 Category 不同，331 全部为「通用行 × 通用行」） | 331 |
| 两者兼有 | 0 |

> 关键纠正：557 中约 **6 成与 Locale 无关**。此前把 557 整体当作「Locale 问题」会把 331 条官方重复定义误判为区域化缺陷。

**331 条重复定义的结构**

| 维度 | 结果 |
|---|---|
| ID 段分布 | <10000：15；10000–99999：273；1e6–5e7：43 |
| 通用行 Category 令牌集是否不同 | **331 / 331 全部不同** |
| 差异令牌含 `usable` | 68 |
| 差异令牌含货币/钱袋类（`money`/`temp_money`/`pouch`/`purseNN`） | 18（多以 2000 段金币/钱袋为主，如 2000：`/money/not_given/` vs `/money/not_given/temp_money/`；2057：`/usable/goldbox/script_keep_bundle/` vs `/money/not_given/pouch/purse02/`） |
| 差异令牌不含任何常见行为令牌（差异在区域/外观类标签） | 208 |

**中国区风险令牌**：557 中命中 `usable / not_dropable / destroyable / expiring / self_destructive / not_given / equip` 等行为令牌差异的共 **460** 条，其中多数是 china 行新增 `equip / usable / lampgacha / premiumvip` 等区域化标记（官方区域裁剪），属正常差异。

### 3.7 影响面评估

| 影响面 | 结论 | 依据 |
|---|---|---|
| 道具 ID 解析（能否被 `additem`/`giveitem` 认到） | 223 个确定项**不受影响**；85028、86086 **受影响**（中国服无定义） | R4/R5 |
| 使用行为（`usable`/`onuse`） | 226 个 locale 差异中，china 行新增 `usable` 的 ID 在中国服可正常使用（区域解锁）；被裁掉 `usable` 的 ID 在中国服不可使用（官方区域差异，非缺陷） | E3-02 |
| 交易 / 丢弃 / 商店 | 631→仅 460 条含 `not_dropable`/`premiumvip` 等令牌差异，均在 china 行明确声明，无冲突 | E3-02 |
| 过期 / 销毁（`expiring`/`destroytime_20min`/`self_destructive`） | 331 条重复定义中有 7 个 ID 涉及 `destroytime_20min` 的有无，理论上存在「按行序取胜」的过期差异 → 归入 R6 残余不确定 | E3-03 |
| 脚本行为 | 85028 在 `Event\game_event.mint` L14364、`Event\pc_event.mint` L17638/17659、`Korea\NPC\Variable\devilcat.mint` L127 被发放；86086 仅数据库声明与中国区不可用的 korea/taiwan 行 | E3-04 |

### 3.8 两个真实缺陷候选

**85028｜Large Blessing Water（大祝福药水）**

| 项 | 值 |
|---|---|
| 现存行 | korea ×2、japan ×2、taiwan ×1、usa ×1；**无通用行、无 china 行** |
| 定义 | `Category=/usable/blessing/large_blessing_potion/writelog_use/notTransServer/`，`onuse_client prepareskill(50009)`，`Bundle_Max` 5/20，`Attr_ActionFlag=3`，`Attr_Type=1000` |
| 发放入口 | `data\script\Event\game_event.mint` L14364 `additemex(id:85028 expire:10080 ...)`；`data\script\Event\pc_event.mint` L17638 / L17659 礼包；`data\script\Korea\NPC\Variable\devilcat.mint` L127 商店 5 个 |
| 客户端名称 | `data\local\xml\ItemDB.china.txt` 中 **查无 85028** |
| 定性 | 中国服加载后该 ID 无定义 → 发放即失败/空道具；**真实缺陷候选**，成因是官方数据按区域裁剪后中国服无对应行 |

**86086｜Feather of Phoenix For Party**

| 项 | 值 |
|---|---|
| 现存行 | korea ×2（其中一条带 `hotkey_bar`）、taiwan ×1；**无通用行、无 china 行** |
| 定义 | `Category=/usable/resurrection/party/writelog_use/notTransServer/recovery/`，`AuctionSearchFlag="korea;china;usa;taiwan;"` |
| 矛盾点 | `AuctionSearchFlag` 明确写了 `china`，说明官方**曾计划**在中国服启用，但缺 china 行 → 数据裁剪/漏配 |
| 客户端名称 | `ItemDB.china.txt` 中查无 |
| 定性 | 真实缺陷候选（优先级低于 85028：未见中国服脚本发放点，属拍卖行声明与实际定义不一致） |

**修复建议（本轮不实施，仅登记）**

- 方案 S1（推荐，最小）：为 85028 补一条**无 `Locale` 属性**的通用行，字段取 korea 行（`Category` 去掉 `notTransServer` 视需要保留），`Text_Name1` 换到既有中国服文本键或新增键；服务端即可认 ID。
- 客户端配套：`ItemDB.china.txt` 无该 ID → 界面名称仍会缺失/显示键名，需随启动器更新清单下发（属客户端文本变更，须单独授权）。
- 方案 S2：改脚本发放为其他同效道具 → **违反「不得擅自替换同族道具 ID」**，不采用。
- 方案 S3：认定该活动在中国服本不开放，从中国服脚本分支移除发放点 → 需先证明活动开关；未证，不做。
- 结论：**85028 = P2 待授权；86086 = P3 登记不修**（无脚本发放入口，仅声明矛盾）。

### 3.9 91287 与大小写

ID 91287（Flamemare's Present）共 5 条大写 Locale 行（China/Europe/Japan/Taiwan/USA），其 `Category` 与 korea 行**完全相同**，仅 `Text_Name1` / `Text_Desc1` 语言键不同。因此：

- 若解析层大小写不敏感 → 这 5 行就是各区域的正常行；
- 若大小写敏感 → 这 5 行成为无人归属的死行，中国服仍由 korea 行 + 通用行提供定义（korea 行存在），**语义结果不变**。

→ 判「无实际影响」，不修。

### 3.10 残余不确定（明示）

**R6：多条通用行时的首/末行取舍。** 已尝试并被否证的三条路径：

| 路径 | 结果 | 证据 |
|---|---|---|
| `.pdata` 异常表定函数边界 | 不可靠：51,918 条记录不覆盖 `0x38D2F` 等函数 | `EVIDENCE\07_itemdb_load_impl.txt` |
| 找 `0x18048BC10` 的直接 `call rel32` 调用者 | 无直接调用者（间接/vtable 调用） | `EVIDENCE\05_callers.txt`（空结果） |
| 追 `Mabi_Item` 元素解析回调 | 回调指针计算得 `0x5F94E`，落在 jmp thunk 表内，非真实实现 | `EVIDENCE\10_mabiitem_handler.txt` |

运行期交叉验证也不成立：`CH1.log` / `HOUSE.log` 仅有 `Loading ItemDB...` 一行，无 `CheckItemByLocale` / `Item - ID[` 告警（606 个日志文件全量检索，0 命中）——这只能说明加载期未报告同 locale 冲突（或该告警不落此级日志），**不能反推取舍顺序**。

能定序的可行方法（供后续授权参考，本轮不做）：在测试副本上把某 ID 两条通用行的 `Category` 改为可观测差异（如一条 `usable`、一条不可用），启动后实机点用观察；或用调试器在 `0x18048BC10` 返回处断点读取返回码。

---

## 4. B 段：生产 itemdb 差异基线

### 4.1 差异总量

以官方母本为基准逐行比较生产现役 `itemdb.xml`：

| 指标 | 值 |
|---|---|
| 行数（两方） | 40,647 / 40,647 |
| 差异行 | **89** |
| 起始差异行 | L25340 |
| 差异涉及的 ID | 92392、92393、92394、92395、92396、93848、50100950、60010031（8 个道具）+ 81 行非道具行 |

**口径解释**：G22-259 记「8 个 ID」、本轮初判「9 个」——第 9 个是 `(非道具行)` 这一类（81 行中文注释），不是第 9 个道具 ID。两者不矛盾，现统一为 **8 个道具 ID + 81 行注释 = 89 行差异**。

### 4.2 阶段归因（四态串联）

| 变化首次出现于 | 行数 | 内容 |
|---|---|---|
| 母本 → itemfix 前（`bak_..._itemfix`） | 2 | 仅 93848、60010031 的 `Inv_XSize/Inv_YSize 1→2`（更早的 ch1 单独修改） |
| itemfix 前 → commentfix 前（即 itemfix 生效，TOOL-20261214-038） | 6 | 92392/92393/92394/92395/92396/50100950 的语义字段；93848、60010031 在此阶段续改其余字段 |
| commentfix 前 → 现役生产（即 commentfix 生效） | 81 | 81 行注释格式规范化（净 −93 字节） |

### 4.3 8 个道具 ID 的字段级差异（母本 → 生产）

共同模式：官方母本为**金币类 `Pawn` 占位**（`File_FieldMesh=;item_coin_001<10;...`、`File_InvImage=coin_phone1`、`Inv 1x1`、`Category` 带 `destroytime_20min`、`Text_Name0=Pawn`），生产已改为**客户端真值**（真图标、`item_gift_001` 模型、`Inv 2x2`、去掉 20 分钟销毁、真名称/描述键、`Attr_ActionFlag 1→2`）。

| ID | 生产名称 | 关键字段变化（母本 → 生产） |
|---|---|---|
| 92392 | Eweca's Cristal Ball | `Attr_ActionFlag 1→2`；`Bundle_Max 1000→100`；Category 去 `destroytime_20min`；`File_FieldMesh 金币串→item_gift_001`；`File_InvImage coin_phone1→item_crystalball_01`；`Inv 1x1→2x2`；`Price_Buy 4,000,000→10,000`；`Text_Desc1 45102→48640`；`Text_Name0 Pawn→Eweca's Cristal Ball` |
| 92393 | Winter Queen's Crystal | 同上模式；`Price_Buy 20,000,000→1,000`；图标 `item_snowqueen_box`；描述键 48648 |
| 92394 | Carasek's Treasure Chest | 同上；`Bundle_Max 500→100`；`Price_Buy 40,000,000→10,000`；图标 `item_box01`；描述键 48786 |
| 92395 | Blaze Wing Lucky Box | 同上；`Price_Buy 200,000,000→1,000`；图标 `item_815mysterypetegg`；描述键 48793 |
| 92396 | Green Cristal Ball | 同上；`Price_Buy 100,000,000→1,000`；图标 `item_good_devill_of_crystal_ball`；描述键 48794 |
| 93848 | My School days Package For Men | 同上 + `App_UseC4Layer false→true`；`Price_Buy 4,000,000→10,000`；图标 `item_School_gachabag`；描述键 59641 |
| 50100950 | Box | 同上 + `App_Color2/3 12→0`；`Bundle_Max 1000→10000`；Category 改 `script_keep_bundle`（保留打包）；`Price_Buy 10,000,000→500`；图标 `acc_balloon_childrenday`；`Text_Name1/W1 sq01456→sq01455` |
| 60010031 | Box | 同 50100950；`Price_Buy 2,000,000→500`；描述键 sq02434 |

逐字段完整对照见 `ITEMDB_BASELINE.md` 表 1 与 `EVIDENCE\15_b_diff8_table.txt`。

### 4.4 81 行注释规范化

母本与生产在这些行上同为注释，仅格式不同（去掉了母本里的多余连字符、补了空格）：

| 行 | 母本 | 生产 |
|---|---|---|
| L37396 | `<!-- 更改-->` | `<!-- 更改 -->` |
| L37542 | `<!------常规武器------>` | `<!-- 常规武器 -->` |
| L37543 | `<!--新手武器-->` | `<!-- 新手武器 -->` |
| L37612 | `<!-- 5星武器-->	` | `<!-- 5星武器 -->	` |
| L37678 | `<!----------防具装备2000000---------->` | `<!-- 防具装备2000000 -->` |

分布区间以 L37396–L39xxx（装备/商店分区注释为主）。81 行全部为注释节点，不参与 `Mabi_Item` 解析，**无功能影响**；净字节 −93 属格式压缩。

### 4.5 差异登记结论（以生产为基准）

| 分类 | 数量 | 处置 |
|---|---|---|
| **必须保留**（已完成修复，回灌会退回金币占位/20 分钟销毁） | 8 个道具 ID / 8 行 | 禁止用母本覆盖 |
| **必须保留**（注释格式规范化） | 81 行 | 保留，无影响 |
| **可恢复** | 0 | — |
| **待查** | 0（B 段内） | 85028/86086 属 A 段缺陷，不在 B 段差异内 |
| **禁止** | — | 「用旧母本覆盖生产 itemdb」在本轮被明确排除 |

---

## 5. 回滚方案

本任务**不产生生产变更**，无需生产回滚。若需撤销本轮工作产物：

1. 删除 `D:\G22_CENTER\07_Deploy\G22-393\` 整目录（仅含 `WORK\` 分析脚本、`EVIDENCE\` 证据、4 份文档、`check_393.ps1`、`SHA256SUMS.txt`）；
2. 生产侧无需操作：`itemdb.xml` 与三份 `bak_*` 均未被写入（SHA256 见 §2 表，check 脚本逐项核对）。

---

## 6. 未覆盖范围

| 项 | 状态 | 原因 |
|---|---|---|
| 客户端 `package\470_SQ.pack` 内是否另有含属性结构的 itemdb | **未覆盖** | 未获授权解包（413.5 MB）；本轮仅确认 `data\local\xml\ItemDB.china.txt` 为 `id⇥名称` 无属性格式 |
| 多通用行首/末行取舍 | **未定** | §3.10 三条静态路径失败，需实机/调试器 |
| `features.xml` 明文 | **未覆盖** | 磁盘上只有 `features.xml.compiled`（72,599 B，含 CP949 文本，非 UTF-8 可检索）；`China` 值以启动参数与 `features.mint` 反推 |
| 85028 活动开关是否在中国服打开 | **未覆盖** | 需查活动开关配置，超出本轮只读边界 |

---

## 7. 交付物与验证

| 交付物 | 说明 |
|---|---|
| `REPORT_393.md` | 本报告 |
| `LOCALE_557.csv` | 557 个 ID 逐项调查结果（13 列） |
| `ITEMDB_BASELINE.md` | 生产 vs 母本 89 行差异登记表（生产为基准） |
| `EVIDENCE.md` | 关键证据与复核方法（E0–E4 分级） |
| `check_393.ps1` | 自动检查脚本（40 项断言） |
| `SHA256SUMS.txt` | 全部交付文件与证据文件哈希 |
| `EVIDENCE\` | 15 份取证产物（二进制字符串/导出/反汇编/字符串 xref/加载器/分类/四态链路/8 件对照） |
| `WORK\` | 全部分析脚本与中间表（可复跑） |

**check / selfcheck 结果**：见 `check_393.ps1` 输出与台账 `TEST-20261226-011`（双 PASS 后写入）。

---

## 8. 下一步建议

1. **B 段无需任何动作**：8 个道具 ID 与 81 行注释均判定「必须保留」，生产 itemdb 相对母本的差异已全部归因闭合。
2. **85028**：若接受「服务端补通用行 + 客户端补文本」两段式，可另立任务做候选包（服务端一行 XML + 客户端文本表一行），本轮已备好精确插入位置与字段来源（korea 行）。
3. **86086**：登记 P3，暂不修。
4. **R6 定序**：若后续要做道具过期/销毁类修复，建议先按 §3.10 的实机观测法把首/末行规则定死，再动 331 条中涉及 `destroytime_20min` 的 7 个 ID。
5. 遗留编号排查到此为止，回到 G22-388 三项实机验收与玩家体验主线。
