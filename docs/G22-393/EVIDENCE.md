# G22-393｜证据清单与复核方法

- 生成日期：2026-12-26
- 证据分级沿用项目规范：**E0** 官方原件/原始二进制 · **E1** 代码级静态证据 · **E2** 配置/启动参数实测 · **E3** 数据级统计 · **E4** 推断（不得单独作为结论依据）
- 本任务无生产变更，全部证据为**只读取证**。

## 0. 环境与被证物指纹

| 对象 | 路径 | 大小 (B) | SHA256 |
|---|---|---|---|
| 服务端主二进制 | `D:\G22_CENTER\01_Server\Production\GameServer64_ch1\StandardD64.dll` | 21,319,168 | `FBE931A1AC3601E4A7A7510BEEBF3DA1AFF8DEB1A3C2A35086147DE4BDB7C035` |
| 生产 itemdb | `...\GameServer64_ch1\data\db\itemdb.xml` | 44,076,995 | `94B0E7FCA750C8873F9F98904EA832F2A08634377527A9901BAF117B5F58C021` |
| 起点母本 | `D:\G22_CENTER\07_Deploy\G22-392\MASTER\itemdb.xml` | 44,077,372 | `8560211C81E4B728DEF78553A480FD837FC59E9CBA9E3BE93469CE4CB96965D6` |
| 特性脚本 | `...\data\script\features.mint` | 64,988 | `F7EAA13039DE75B0C2D7C5218EC3D3739B42DCC1A3FEF1D49E8B6D963AEB28B3` |

---

## 1. A 段证据

### E1-01｜itemdb 加载路径常量（E1）

- 结论：`StandardD64.dll` 内 UTF-16 常量 `data/db/ItemDB.xml` 位于文件偏移 `0xD343D0`（rva `0xD355D0`，VA `0x180D355D0`）；唯一 `lea` 引用 `rva=0xB6052`，位于函数 `LoadItemDB`（`0x1800B6040`），其后调用 `0x180038D2F` 为实际加载实现。
- 证据文件：`EVIDENCE\06_itemdb_loader.txt`（43 行 thunk 反汇编）、`EVIDENCE\04_code_xref.txt`
- SHA256：`13BE1758936F6725FC7ECF5DF6087C00226A0A7191591D7C005F64F2B46FCEF0`
- 复核：`python WORK\g393_loader.py`

### E1-02｜`Locale` 是逐行语义字段（E1）

- 结论：导出符号含 `SItemDBDesc::GetLocale()` / `SItemDBDesc::SetLocale(ECulturalInformationId)`，locale 是条目对象上的**类型化持久字段**；另有 `CFeatureMatrix::GetLocale / GetLocaleString`、`stdapi_GetLocaleDir`。
- 证据文件：`EVIDENCE\03_exports.json`（16,384 个导出符号 + rva，1,256,555 B）
- SHA256：`80974F09D0C9F00E04563048B85E8EBDF624A1DB06E0760AB5DDFD694E778372`
- 复核：`python WORK\g393_exports.py`，搜 `GetLocale` / `SetLocale` / `CulturalInformation`

### E1-03｜item 属性名表不含 Category / Locale / ID（E1）

- 结论：属性名常量表在文件 `0xE89A00–0xE8A200`（UTF-16），含 `DB_StoreType`、`Text_Name0/1`、`Attr_ActionFlag`、`Inv_XSize`、`Price_Buy` 等；**不含** `Category`、`Locale`、`ID` → 三者由解析器特判处理，`Locale` 与 `Category` 同级属结构性字段。
- 证据文件：`EVIDENCE\02_binary_locale_strings.json`
- SHA256：`7617367A349F8D0A31B8823C34A4B176341FA6A5A4122DEDF3970CF4AA40648F`

### E1-04｜locale 名令牌表（E1）

- 结论：UTF-16 串 `taiwan / china / usa / japan / korea` 连续排布于文件 `0xDCCF30–0xDCCF60`，证明 locale 取值为固定枚举集合。
- 证据文件：`EVIDENCE\02_binary_locale_strings.json`（含偏移与上下文）
- 复核：`python WORK\g393_scan_bin.py`

### E1-05｜`!korea` 与大小写变体的存在（E3）

- 结论：生产 itemdb 中 `Locale` 实测 8 种形态（含无属性通用行）：`korea 692 / china 279 / japan 185 / taiwan 175 / usa 155 / !korea 4 / europe 3 /` 首字母大写 5 行（全部集中在 ID 91287）。`!korea` 否定式与 `China` 大写变体同时存在，否证「按字面精确等值匹配」的朴素实现。
- 证据文件：`EVIDENCE\08_locale_invariants.txt`
- SHA256：`968449F6540DE4E19D152AF0B7185881A4ECF151AE5AEF1929B0AEE6637D37BC`

### E1-06｜`CheckItemByLocale` 校验函数（E1，核心）

- 结论：UTF-16 消息 `Item - ID[%d] ........ CheckItemByLocale ....... Invalid Item ID !!!` 位于文件 `0xE19E50`（VA `0x180E1B050`）；唯一 `lea` 引用 `rva=0x48BF12`，所在函数起点 **`0x18048BC10`**。函数体语义：按 ID 查已有条目 → 比较 `(Locale 字符串 + 3 个 dword)` → 与当前服务器 locale（全局单例虚调用）比对 → 分支返回 **0 / 1 / 2** 三态；日志行号常量 `0x65f`(1631)、`0x6cb`(1739)。
- 证据文件：`EVIDENCE\04b_func_disasm.txt`（252 行完整反汇编）、`EVIDENCE\04_code_xref.txt`
- SHA256：`9D3F8283037A4346ED493AB29E0FD8CF2F7BBDC3B3A7E1E760770036B0616625`
- 复核：`python WORK\g393_func.py`

### E1-07｜无直接调用者（E1，否证路径）

- 结论：`0x18048BC10` 无 `call rel32` 直接调用者（走间接/vtable），无法用「找调用者」法主线化。
- 证据文件：`EVIDENCE\05_callers.txt`（31 B，空结果）
- SHA256：`0C8A7ADF6681FB9260A7EFCCEEAFA49602A9EA1E2646F2C320FBAFEC7E95612C`

### E2-01｜13 个业务 bat 的 locale 注入（E2）

- 结论：`D:\G22_CENTER\01_Server\Production\` 下 `04b_拍卖行_Auction.bat`、`05_协调服_Coordinator.bat`、`06_主频道_CH1.bat`、`07_房屋服_HOUSE.bat`、`08/08b/08c/08d_NPC客端_*.bat` 全部为 `setting:"file://data/features.xml=Regular, China"`。
- 复核命令：
  ```powershell
  Get-ChildItem 'D:\G22_CENTER\01_Server\Production' -Filter '*.bat' -File |
    Select-String -Pattern 'features\.xml' | ForEach-Object { $_.Filename + ' :: ' + $_.Line.Trim() }
  ```

### E2-02｜资源根（E2）

- 结论：`GameServer64_ch1\ServerInfo.ini` → `[PATH] ASSET=D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data`；HOUSE 同理指向自身 `data`。故 CH1/HOUSE **各自读自己那份 itemdb**（两份同名同哈希）。

### E2-03｜脚本层 locale 分支（E2，运行逻辑证据）

- 结论：`data\script\features.mint` L235/L285/L355/L382-427 等处为 `if (GetLocale().LowerCase() == \`korea\`) … else if (GetLocale().LowerCase() == \`china\`) …`，直接证明运行期 locale 是**名字符串且比较时统一小写化**；L378 注释 `// 전 국가 투입으로 코드 수정`（全国家适用改法）说明官方自身也在做区域化裁撤。
- 证据：`data\script\features.mint`（SHA256 `F7EAA13039DE75B0C2D7C5218EC3D3739B42DCC1A3FEF1D49E8B6D963AEB28B3`），行号见正文引用。

### E3-01｜557 的统计与成因拆分（E3）

- 结论：40,402 元素 / 38,102 唯一 ID / 1,873 重复 ID / 40,647 行；Category 跨行不一致的 ID = **557**；成因拆分 = locale 差异 **226** + 同 locale 内重复定义 **331**（兼有 0）。
- 证据文件：`EVIDENCE\09_classify_557.txt`、`EVIDENCE\12_557_summary.txt`
- SHA256：`297D2AFDF3B858D1D692B1E0C34A31B65CE4F5E804CECD91B01C2AFB19F1CDB4` / `BFE2F0862823170285FBF767BB26DE29591492F1297871BEA127EA67970605D8`

### E3-02｜世 557 逐项结果表（E3，主交付）

- 结论：557 行逐项含 ID / 行数 / locale 集合 / 行号 / 是否 china 行 / 通用行数 / 中国区生效来源 / 生效 Category / 确定性 / 成因 / 语义差异字段 / 风险令牌 / 名称。确定性分布：确定 223、确定(否定语义) 1、待查-重复定义 331、真实缺陷候选 2。
- 证据文件：`D:\G22_CENTER\07_Deploy\G22-393\LOCALE_557.csv`（UTF-8-BOM，557 行 × 13 列）
- 复核：`python WORK\g393_a5.py`（重生成）与 `python WORK\g393_a6.py`（交叉表）

### E3-03｜331 条重复定义的结构（E3）

- 结论：331/331 通用行 Category 令牌集两两不同；ID 段 <10000:15、10000–99999:273、1e6–5e7:43；18 个涉货币/钱袋令牌（2000 段 `/money/not_given/` vs `/money/not_given/temp_money/` 等）；208 个差异令牌不含常用行为令牌。
- 复核：`python WORK\g393_a7.py`

### E3-04｜85028 无适用行 + 有发放点（E3）

- 结论：85028 仅 korea/japan/taiwan/usa 行，无通用行无 china 行；脚本发放点 3 处：
  - `data\script\Event\game_event.mint` L14364 `additemex(id:85028 expire:10080 ...)`
  - `data\script\Event\pc_event.mint` L17638 / L17659（礼包）
  - `data\script\Korea\NPC\Variable\devilcat.mint` L127（商店 5 个）
- 复核命令：
  ```powershell
  Select-String -Path 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script\Event\game_event.mint' -Pattern '85028'
  Select-String -Path '...\data\script\Event\pc_event.mint' -Pattern '85028'
  Select-String -Path '...\data\script\Korea\NPC\Variable\devilcat.mint' -Pattern '85028'
  ```

### E3-05｜85028 / 86086 客户端名称表缺失（E3）

- 结论：`D:\G22_CENTER\02_Client\Client\data\local\xml\ItemDB.china.txt`（8,593,169 B，格式 `id⇥名称`，无属性）中 **85028、86086、91287 均查无**；同类同源文本 `05_Tools\_temp\pack_itemdb.china.txt`、`pack1_xml_itemdb.txt`、`pack1_root_itemdb.txt` 亦无。
- 意义：说明这两个 ID 在中国服**服务端无定义、客户端无名称**，属数据裁剪后的孤儿；补服务端行只能解决「认得 ID」，不能解决「显示名称」。

### E3-06｜91287 大写 Locale 行无实际影响（E3）

- 结论：91287 的 5 条大写 Locale 行 Category 与 korea 行**完全相同**，仅 `Text_Name1` / `Text_Desc1` 语言键不同 → 无论解析层大小写敏感与否，语义结果不变。
- 证据文件：`EVIDENCE\08_locale_invariants.txt`

### E1-08｜`.pdata` 定函数边界不可靠（E1，否证路径）

- 结论：Exception 目录（rva `0x14A2000`，51,918 条）不覆盖 `0x38D2F` 等函数，不能作为函数边界依据。
- 证据文件：`EVIDENCE\07_itemdb_load_impl.txt`（120,196 B，**边界错误产物，采信度低**，仅作否证记录）

### E1-09｜Mabi_Item 回调未追到真实实现（E1，否证路径）

- 结论：`Mabi_Item` UTF-16 串文件 `0xE0C668`（VA `0x180E0D868`）唯一 `lea` 引用 `rva=0x448B47`，注册函数 `0x180448B20` 的 `r8/r9` 指向 `0x180031688` 与 `0x18005F94E`，后者落在 jmp thunk 表内（非函数体）。
- 证据文件：`EVIDENCE\10_mabiitem_handler.txt`、`EVIDENCE\11_row_callback.txt`
- SHA256：`35FE680DEC453ECBE9B05A2A18D3B8E358C952324D3AC105E8A834BF8D69B9B2` / `0880E214B63C9146F2B24D81C82F09071C01189D4B6128112390BC525BD2399A`

### E3-07｜运行期日志无 locale 冲突告警（E3，负证据）

- 结论：对 `Production` 下 606 个日志文件全量检索 `CheckItemByLocale` / `Item - ID[` / `Invalid Item ID` → **0 命中**；`CH1.log`、`HOUSE.log` 关于 itemdb 只有 `Loading ItemDB...` 一行（前后为 `Loading Ruin Information...` / `Caching Script files...`）。
- 意义：只能说明加载期未把同 locale 冲突打进该级日志，**不能反推首/末行取舍**（列入残余不确定）。
- 复核：
  ```powershell
  Get-ChildItem 'D:\G22_CENTER\01_Server\Production' -Recurse -Include *.log,*.txt -File |
    Select-String -Pattern 'CheckItemByLocale|Item - ID\[|Invalid Item ID'
  ```

---

## 2. B 段证据

### E4-01｜89 行差异与四态指纹（E3）

- 结论：生产与母本行数同为 40,647，差异 89 行，起始 L25340；四态 SHA256 见 `ITEMDB_BASELINE.md` §0。
- 证据文件：`EVIDENCE\13_baseline_diff.txt`（人读版，按 ID 分组）
- SHA256：`75D9EB2CC9619B200A074B3320098A441D907CC66F45183B0C1F22D9AB2D0091`
- 复核：`python WORK\g393_b.py`

### E4-02｜四态链路归因（E3，核心）

- 结论：89 行 = 8 条道具行 + 81 行注释行；归因分布 = 「母本→itemfix 前」2 行（93848、60010031 的 `Inv 1→2`）+「itemfix 生效」6 行（其余语义字段）+「commentfix 生效」81 行（注释规范化，净 −93 B）。
- 证据文件：`EVIDENCE\14_four_state_chain.txt`、`WORK\g393_b_chain.csv`（逐行 × 四态标记）
- SHA256：`C4BD2DE3594B9A37379EA7D6DA8716D4DC949CB24D3D0A2BACBCB01B7D822898`
- 复核：`python WORK\g393_b2.py`

### E4-03｜8 件道具字段级对照（E3）

- 结论：8 个 ID 全部「官方 `Pawn` 金币占位 → 客户端真值」；逐字段值见 `ITEMDB_BASELINE.md` §3。
- 证据文件：`EVIDENCE\15_b_diff8_table.txt`
- SHA256：`3D2ED4F3BBB0B96EA0FC24F36AC7BBACFD4CDC366A4EAF787C269D95766E186F`
- 复核：`python WORK\g393_b5.py`

### E4-04｜81 行注释逐行对照（E3）

- 结论：81 行全部为 XML 注释格式规范化（`<!------X------>` / `<!--X-->` → `<!-- X -->`），不参与 `Mabi_Item` 解析。
- 证据文件：`EVIDENCE\16_b_comment81_table.txt`
- SHA256：`3548593708AE9B27BCC6F43CB75C64438E2DB8AB30D284CE8C4E6D7F81A04E57`
- 复核：`python WORK\g393_b6.py`

### E5-01｜G22-259 既有裁定一致性（E0/E3，台账交叉）

- 结论：G22-259《全物品系统官方基线对照》已记「ID 集合零增零删、属性差异 8 个 ID 均为 2026-12-14 `TOOL-20261214-038` 的已完成修复、回滚会使箱子退回 1x1 金币袋」；本轮复核 8 个 ID **完全一致**，且新增了字段级与阶段归因。
- 证据：`D:\G22_CENTER\03_Project_Memory\技术知识库\服务端业务链路\G22-259_全物品系统官方基线对照_20261223.md`

---

## 3. 证据分级与结论强度

| 结论 | 支撑证据级别 | 是否足以单独立论 |
|---|---|---|
| locale 是逐行字段、有类型化 Get/Set | E1 | 是 |
| locale 感知重复校验存在（0/1/2 三态） | E1 | 是 |
| G22 现役 locale = china | E2（bat + features.mint） | 是 |
| 中国服「无 china 行 + 无通用行 → 无定义」 | E1+E2+E3 | 是 |
| 557 拆分与 331 重复定义性质 | E3 | 是（官方数据自身现象） |
| 多通用行首/末行取舍 | 无（E4 上限） | **否 → 明确标未定** |
| 89 行归因闭合 | E3（四态串联） | 是 |

## 4. 未采信 / 已否证 / 未覆盖

| 项 | 状态 |
|---|---|
| 用 XML 行顺序推断生效顺序 | **否证，禁止采用**（任务明令，且与 `CheckItemByLocale` 语义冲突） |
| `.pdata` 作为函数边界 | 否证（E1-08） |
| `0x5F94E` 作为解析回调实现 | 否证（落在 thunk 表，E1-09） |
| `07_itemdb_load_impl.txt` 的函数边界 | 采信度低，仅作否证记录 |
| `package\470_SQ.pack` 内部 itemdb | **未覆盖**（未获解包授权，413.5 MB） |
| `features.xml` 明文 | **未覆盖**（磁盘只有 `features.xml.compiled`，CP949 编码不可直接检索；`China` 由 bat 参数与 `features.mint` 反推） |
| 85028 活动开关是否在中国服打开 | **未覆盖**（超出本轮只读边界） |
