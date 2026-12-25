# G22-368｜367 遗留项收口与 GitHub 镜像恢复调查

- 任务性质：**只读调查 + 证据补齐 + 报告**；不部署、不启停、不改库、不改名/归档/删除任何分发目录、不改 NAS 配置。
- 执行时间：2026-12-25 17:05–17:15（本机 Windows / PowerShell 7.6.4），执行环境 `client:582478:4316053213289242`。
- **一句话结论**：364 包复核全绿、可部署（待授权）；`dev`/`pub` 两条通道**不是可归档的垃圾，而是 GM 发版页 `gm/dl.aspx` 的活零件**（dev=内网版本源、pub=最后发布快照+一键退回源），**367 的"pub 完全不可达"只在下载面成立、在运维面不成立**；NAS 侧 Gitea 同步 GitHub 失败**未能在无凭据条件下定论**（SSH/SMB 均不可达，DNS/hosts/app.ini 三项 UNKNOWN），已给出可执行的三步诊断与两套修复方案，**待授权后在 NAS 上做**。另发现一处 **P0 安全问题：GM 页口令以明文形式存在于已推送到 GitHub 公共镜像的源码文件里**。

---

## 0 结论速览

| 段 | 内容 | 判定 |
|---|---|---|
| A（364） | 六件 + 五脚本 + 12 项行为断言（独立重跑 367 只读审计脚本） | **PASS**（FAIL=0，六件与 365/367 记录逐字节一致，回滚件=现役） |
| B（dev） | `dbo.g22_dl.dev_channel` 只读查询 | **1 个码**（`c4f8****2c`「服主本机-新」，604 次 / 12.27 GB / 最近 2026-12-23 21:26:24）→ **退役前必须先处置它** |
| C（pub） | 全局引用搜索 + 目录清单 | **有活消费者**：`gm/dl.aspx` 的「暂停推送/发版/只记快照」三条动作都以 pub 为快照与退回源 → **不能按 367 建议直接归档** |
| D（NAS） | Gitea 同步 GitHub 故障 | **BLOCKED-UNKNOWN**：连续 422 + `remote address is not allowed`；无 SSH/SMB 凭据，DNS/hosts/`ALLOWED_HOST_LIST` 无法在 NAS 侧取证；**未修改任何 NAS 配置** |
| E（安全） | 公开面凭据 | **P0 发现**：`wwwroot/web/gm/dl.aspx` 内 `GMPASS` 明文，且已存在于 GitHub 公共镜像（`contents` API 校验 size 25,950 / 同内容） |
| F（Git） | 三方 HEAD | 本地 = Gitea = `efcbd2e`（368 提交后见 §8 回填）；**GitHub 仍 `27e2331`，镜像仍 BLOCKED** |

生产分发目录（`_master\Launcher`、`Launcher_dev`、`Launcher_pub`、`updates`、`updates_dev`）本轮**零写入**；服务器启停 **0 次**；数据库**仅 SELECT**；NAS **零改动**。

---

## 1 范围与硬性边界（本轮的自我约束）

- 只读对象：`_master\{Launcher,Launcher_dev,Launcher_pub,updates,updates_dev}`、`wwwroot\web\dl.ashx`、`wwwroot\web\gm\dl.aspx`、`D:\G22_CENTER\07_Deploy\G22-364\*`、`dbo.g22_dl`（只读）、Gitea API（只读 + 一次同步触发）。
- 写入仅限：`D:\G22_CENTER\07_Deploy\G22-368\`、`docs/G22-368/`（仓库内）、记忆台账与知识档案。
- 未做：`apply.ps1 -Commit`、`rollback.ps1`、任何 `UPDATE/INSERT/DELETE`、任何目录改名/移动/删除、任何 NAS 配置修改、任何 force push。
- 受保护账号 `1111`/角色「幽幽宝宝」未触碰（本轮 DB 查询只读 `dbo.g22_dl`，未查角色表）。

---

## 2 A 段：G22-364 部署前复核（独立重跑，不复用旧数值）

复核方式：直接用 **G22-367 的只读审计脚本** `audit367.ps1` 重跑一遍（脚本本身只读、输出全新），证据 `EVIDENCE/364-preflight-reexec-367audit.txt`，退出码 0，`FAIL 项 = 0`。

### 2.1 六件部署材料（全部 PASS，与 365/367 记录逐字节一致）

| 件 | 字节 | SHA256 | 角色 |
|---|---|---|---|
| `payload\files.txt` | 177,797 | `7B2639660FC6F0A1A6CE3F35E2331E7E47730D9B49E474BE29EEED2984523EDA` | AFTER 清单（含 npcinfo 新哈希） |
| `payload\files.txt.sig` | 344 | `4DD3B44F0AC081013C03790419FCD50C8D0603B31F79DA55C6AA6F434972CAA9` | AFTER 签名（对 payload 清单 + 1.5.99 验签 True） |
| `payload\npcinfo.china.txt` | 71,648 | `C9ACBFF1F304DC0BBA4E5319F1F0C0B7682E22CE1A20F2D247D2E5EC9D746D59` | AFTER 实体（UTF-16LE+BOM，3,289 行） |
| `payload_rollback\files.txt.BEFORE` | 177,797 | `EB1B95FD958AB6D0E1D9B920AB22428C4FEB7E1E727265EC43CB0268D7492885` | 回滚件（= 现役，same=True） |
| `payload_rollback\files.txt.sig.BEFORE` | 344 | `3AE03D0C09DB478C272C3B2F5540D4F7A2A1011ACDA8324504F684EDE3CE881B` | 回滚件（= 现役） |
| `payload_rollback\npcinfo.china.txt.BEFORE` | 71,648 | `06E8EFEC6DBEB44ED3C28737F31929D1B67B15D82299F9160B3EA498C73DE3D0` | 回滚件（= 现役） |

### 2.2 五脚本（哈希全 PASS）

| 脚本 | 字节 | SHA256 |
|---|---|---|
| `apply.ps1` | 8,874 | `ECF772843032DC5969D790F2C098EE040078EE0A74F31BC0EAC402B93D2D3FE0` |
| `rollback.ps1` | 6,437 | `704D7E6DDDDF220327BA81E5BB820C11D8B7F99B5CD2DFAF11666A9815BA7DF6` |
| `verify.ps1` | 5,192 | `3B0AD4B11ED7A494A9657958ABB9BC367A3AD8500FCA3B3E66F34BE55DC75EF0` |
| `run_sandbox_tests.ps1` | 12,172 | `E20CE8DFA7A1B8D773EC99EC2A4D83CEAD72117C9CD28FA5D88E84E1B52C12E3` |
| `work\check_manifest.ps1` | 1,953 | `32687682B0D46C9C6CE23D881DF2F683E22707870608204C1AA209C6D32717D2` |

### 2.3 12 项行为静态断言（全 PASS）

正式路径禁 `-NoAtomic`（apply/rollback 各 1 条）、预检强制 `version.txt`=1.5.99、目标必须 BEFORE/AFTER 二态、写前备份并校验备份哈希、`[IO.File]::Replace` 原子替换、异常即停、存在 UNKNOWN 时退出码 2、回滚源哈希必须等于 BEFORE、verify 内含签名篡改负例、写入顺序 npcinfo→files→sig、回滚顺序与 apply 相反。

### 2.4 部署风险（不变，另加本轮新发现的风险）

| 编号 | 风险 | 等级 |
|---|---|---|
| R-01 | 302 秒级窗口内若有人手工改 `Launcher\files.txt`，apply 的"全等才动"会中止（安全，但会出现"部署没成"的假象） | 低 |
| R-02 | 部署不升版本（仍 1.5.99），客户端可能出现"看起来没更新"（`version.dat` 不变） | 中 |
| R-03 | **dev 通道仍旧清单（1.5.97）**：服主本机码 `c4f8****2c` 走 dev_channel=1，会继续拿 1.5.97 清单 → **部署完你自己那台客户端可能看不到 1.5.99** | **高（新增证据）** |
| R-04 | GM 页「暂停推送」会把对外退回 `Launcher_pub`（**1.5.70**），即 **29 个版本位降级** | **高（本轮新发现）** |
| R-05 | GM 页「发版/开启推送」以 `Launcher_dev`(1.5.97) 为源，会 **降级覆盖** prod(1.5.99) | **高（本轮新发现）** |
| R-06 | 公开镜像泄露 GM 口令（见 §7） | **P0** |
| R-07…R-12 | 见 G22-367 §4.5（原子替换失败回滚依赖人工、DB `dev_channel` 语义、缓存、签名私钥使用流程等） | 中/低 |

### 2.5 剩余验证缺口（本轮无法补齐）

- **R1 游戏内验收**（12-15 三条技能修炼语法 + 端到端更新）：仍 **NOT TESTED**，需带独显的客户端实机执行。
- 部署后的"玩家端 1.5.99 生效"未验证（受 R-03/R-04/R-05 三条 GM 页按钮影响，建议先处置通道再部署）。

---

## 3 B 段：`Launcher_dev` 退役前调查（只读 DB）

证据：`EVIDENCE/db-dev-channel.txt`、`EVIDENCE/db-dev-usage.txt`（脚本 `q_dev_channel.ps1`、`q_dev_usage.ps1`，仅 `SELECT` + `SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED`，`Application Name=G22-368-RO/RO2` 可追溯）。

### 3.1 库与表事实

- 连接：`server=127.0.0.1;database=mabinogi`（凭据取自站点 `secrets\connections.config`，**脚本不打印口令**）；`@@VERSION`=SQL Server 2025 Express 17.0.1000.7。
- `dbo.g22_dl` 结构 14 列：`code, name, enabled, bind_ip, ip, bytes, hits, last_time, created, last_ip, pending, fp, fp_time, dev_channel`。
- 全表 **5 条**授权码，`enabled=1` 5 条，`dev_channel=1` **1 条**，NULL 0 条。

### 3.2 `dev_channel=1` 的唯一一条

| 字段 | 值 |
|---|---|
| code（打码） | `c4f8****2c` |
| name | **服主本机-新** |
| enabled / bind_ip / pending | 1 / 0 / 0 |
| hits | **604** |
| bytes | **12,270,377,105**（≈11.43 GiB） |
| last_time | **2026-12-23 21:26:24** |
| fp / fp_time | 已绑（`fp_time=2026-12-04 18:47:43`） |
| created | 2026-12-04 18:47:39 |

**交叉印证**：客户端母本 `D:\G22_CENTER\02_Client\Client\launcher.log` 的 mtime = **2026-12-23 21:26**，与该码 `last_time` 同分钟；`version.dat`=1.5.85。即：**这条 dev 通道就是服主自己那台机器在用**，12-23 晚还跑过一次。

### 3.3 其余 4 条（正式通道，供对照）

| code（打码） | hits | bytes | last_time | dev |
|---|---|---|---|---|
| `5e22****b1` | 1,227 | 20,886,598,727 | 2026-12-24 19:39:52 | 否 |
| `e90c****4f` | 358 | 5,765,300,956 | 2026-12-21 07:49:07 | 否 |
| `7f73****32` | 52 | 24,555,533 | 2026-12-06 18:35:28 | 否 |
| `9ea0****07` | 35 | 15,726,981 | 2026-12-05 19:25:00 | 否 |

全表 `MAX(last_time)=2026-12-24 19:39:52`；**2026-12-25 当天下载调用 0 次**（hits_today=0）。

### 3.4 判断：是否存在"仍依赖 dev 通道的用户"

- **除服主本人外没有**。全库仅 1 条 dev 码，且名字自述"服主本机-新"；其余 4 条都是正式通道。
- **但它确实在依赖**：只要该码 `dev_channel=1`，`dl.ashx` 就会优先命中 `Launcher_dev`/`updates_dev`。当前 `Launcher_dev` 是 **1.5.97**、`updates_dev` **0 文件**（全部回落到生产实体），所以服主那台机器拿到的是 **1.5.97 的清单** + 生产实体 → 这正是"部署 364 后自己看不到更新"的成因（R-03）。
- **退役的正确前置**不是"等用户不用"，而是二选一：
  - **P1 先关通道**：GM 页表格里点该码「内测」→ 变「正式」（等价 `UPDATE dbo.g22_dl SET dev_channel=0 WHERE code='c4f8…'`，**1 行、可逆**）；
  - **P2 再退役目录**：改名 `Launcher_dev`/`updates_dev`（A2 级写操作）。
  两者**都要单独授权**，本轮一步未做。

---

## 4 C 段：`Launcher_pub` 归档前调查

### 4.1 目录实况（`EVIDENCE/launcher_pub-inventory.txt`、`EVIDENCE/launcher_pub-SHA256.csv`）

| 项 | 值 |
|---|---|
| 文件数 | **75** |
| 总字节 | **3,770,943**（3.60 MiB） |
| mtime 区间 | 2026-12-04 22:44:03 → **2026-12-07 23:17:35** |
| `version.txt` | 6 B = `1.5.70`（sha256 `F3B5E8AC…8E102`） |
| `files.txt` | 177,661 B `60B15C63EC5E2A687A2E301D3794381CAB10BBD0F9CA85F96FA8F5B09410C651` |
| `files.txt.sig` | 344 B `D3A38F09CAF53D39210F1CC1C27A53EBACD06CDFC6BA84A745ACB4A73FF1E194` |
| `cleanup.txt` / `removed.txt` / `files.boot.txt` | **全部缺失** |
| 结构 | 三件套 + 20 个 `files.txt.bak_*` + 33 个 `files.txt.sig.bak*` + 20 个 `version.txt.bak*`（无 `package\`） |

三通道三件套对照：

| 通道 | version | files.txt 字节 | files.txt SHA256 前缀 |
|---|---|---|---|
| `Launcher`（对外） | **1.5.99** | 177,797 | `EB1B95FD958AB6D0…` |
| `Launcher_dev`（内网） | **1.5.97** | 177,901 | `49984C74415A968A…` |
| `Launcher_pub`（快照） | **1.5.70** | 177,661 | `60B15C63EC5E2A68…` |

### 4.2 引用搜索（`EVIDENCE/pub-references.txt`）

在 `01_Server\Production`、`02_Client`、`04_Repository`、`05_Tools\Scripts`、`07_Deploy` 五处、排除 `_backups/_archive/_quarantine/samples/_out` 后扫描 68,008 个源码/配置/脚本文本，`Launcher_pub` 命中 **7 处活代码**，全部在同一个文件里：

`D:\G22_CENTER\01_Server\Production\wwwroot\web\gm\dl.aspx`（25,950 B，`436BA035…2448B`）

| 行 | 代码 | 语义 |
|---|---|---|
| L88-89 | `PushLive()` 比较 `Launcher` 与 `Launcher_dev` 的清单哈希与版本 | 页面判断"是否已推送" |
| L91-99 | `CopyTrio(from,to)`：只复制 `files.txt`/`files.txt.sig`/`version.txt` | 通道快照的原子单位 |
| L187-208 | `PublishPublic()`：按 dev 清单把变更实体从 `updates_dev`→`updates`，再 `CopyTrio(dev→pub)`、`CopyTrio(dev→Launcher)` | **发版主流程，pub 是快照落点** |
| L283-296 | `push_pause`：`CopyTrio(pub→Launcher)` + 写 `_push_lock.txt` | **一键退回上一版（对外降级源）** |
| L298-305 | `push_resume`：`PublishPublic()` | 开启对外推送 |
| L306-322 | `publish`：暂停时只 `CopyTrio(dev→pub)` 记快照 | 发版唯一入口 |
| L323-329 | `push_sync`：只 `CopyTrio(dev→pub)` | 只记快照不动对外 |
| L330-336 | `devon/devoff`：`UPDATE dbo.g22_dl SET dev_channel=…` | 单码切内测/正式 |
| L417-429 | 页面顶部显示 对外 / 最后发布快照 / 内网版本 三个版本号与清单哈希 | 运维可视化 |

其余命中均为**只读工具/文档**：`tools\_release_158*.py`、`_bump_manifest.py`、`_updsize.py`、`_updlist2.py`、`_devscan.py` 只是循环打印/核对三通道清单，不写 pub；`docs\G22-36x\*` 是历史报告；`签名更新清单.ps1` 里的 `LauncherPubKey` 是**公钥变量名**，与通道无关（同名不同义，属检索噪音）。

### 4.3 是否有外部依赖或人工使用流程

- **下载面（`dl.ashx`）**：无任何 `Launcher_pub` 分支 → 367 的"不可达"结论在这一层正确。
- **运维面（`gm/dl.aspx`）**：**是唯一消费者**，且是三条动作的落点。页面本身在本机可达（`http://127.0.0.1:18085/gm/dl.aspx` → HTTP 200；`netstat` 显示 IIS 监听 **0.0.0.0:18085 / [::]:18085**，即对局域网开放，公网是否映射 **UNKNOWN**）。
- **人工流程**：页面 L446 明确写着服主自己的发版命令 `POST /gm/dl.aspx a='publish'`，说明这是**在用的发版入口**（只是最近一次动作停在 12-07，`_push_state.txt`=`resume|2026-12-04 23:15|1.5.15|开启推送`，`_push_log.txt` 也止于 12-04）。

### 4.4 归档建议与恢复方案（只给方案，本轮不动）

- **不建议"直接归档 pub"**。理由：一旦 `Launcher_pub` 不在，GM 页的 `push_pause` / `publish` / `push_sync` 三个按钮都会抛 `缺少快照文件`（`CopyTrio` 的显式异常），页面变成"点了就报错"的半坏状态。
- 建议顺序（均需授权）：
  1. **先冻结**：在 GM 页停止使用 `pause/publish/resume`（人工约定），或把页面下线（改文件名 `dl.aspx` → `dl.aspx.off`），使其不再可点；
  2. **再对齐**：把 `Launcher_pub` 三件套同步成当前对外状态（1.5.99）——这样即使误点"暂停推送"也不会降级到 1.5.70（**这是收益最大的一步**）；
  3. **最后归档**：确认页面不再使用后，整目录移到 `_quarantine\g22-368_launcher_pub_<日期>\`（**移动不删**），并保留 `EVIDENCE/launcher_pub-SHA256.csv` 作为恢复清单。
- **恢复方案**：从隔离目录整目录移回 `_master\Launcher_pub`，用 CSV 逐文件核对 SHA256（75/75 一致即恢复成功），再核对 `version.txt`=原值。

---

## 5 对 G22-367 结论的更正（重要，必须写清）

| 367 的原话 | 本轮证据 | 更正 |
|---|---|---|
| "`Launcher_pub` 无任何分支引用 → **完全不可达**" | `gm/dl.aspx` 7 处引用，是暂停/发版/记快照的落点 | **只在 `dl.ashx` 下载面不可达；在 GM 运维面是核心**。归档会造成页面功能性损坏 |
| "dev 通道已实质失效，建议退役" | `updates_dev` 确实 0 文件，但 `Launcher_dev` 仍是 **1.5.97 清单**且被 `dev_channel=1` 的「服主本机-新」实际使用（604 次、12-23 仍在用） | **"实体失效"成立，"通道失效"不成立**。退役前必须先 `devoff` 那个码，否则部署 364 后服主自机看不到更新 |
| "pub 是历史残留、可归档" | pub 最后更新 12-07，之后 1.5.71→1.5.99 由 `tools\_release_*.py` 直接写 prod，未回写 pub | **"内容陈旧"成立**（落后 29 个版本位），**"可随手归档"不成立**；正确做法是"先对齐、再冻结、后归档" |

---

## 6 D 段：NAS Gitea 同步 GitHub 故障诊断

### 6.1 事实（`EVIDENCE/gitea-mirror-attempts.txt`、`EVIDENCE/nas-probe.txt`）

- 镜像配置：`remote_name=remote_mirror_aL5UO68cXV`，`remote_address=https://github.com/weiwei52o/g22-ops.git`，`interval=10m0s`（即每 10 分钟自动尝试一次）。
- 本轮 17:10:44、17:11:22 各触发一次 `POST /push_mirrors-sync`，**均 422**，`last_error` 恒为：
  `performPush(code) failed: remote address is not allowed: migration/cloning from 'github.com' is not allowed.`
- 同日 **16:50:36 曾成功**（对应 366 的 `27e2331` 那次推送），此后所有尝试（含 10 分钟定时）全部失败 → **不是 token 失效、不是仓库配置被关**（`mirrors_disabled=false`、`migrations_disabled=false`，`wenwen is_admin=true`，Gitea `28.5.0`）。
- NAS 可达性：ICMP 0 ms；**22 / 2222 / 22022 全 closed**；445、139 OPEN 但 `net view` **Access denied**（无凭据）；3000/80/443/**5666**（飞牛网页端口）OPEN。
- 本机对照（**不能等同于 NAS 视角**）：`github.com → 20.6.7.17`，`github.com:443` 与 `api.github.com:443` 均可连，`api.github.com` 返回 200（`main=27e2331…`）。

### 6.2 触发条件分析（Gitea 内部策略过滤，不是 GitHub 拒绝）

该报错来自 Gitea 的 **egress 地址策略过滤器**（`[security]`/`[migrations]` 的 `ALLOWED_HOST_LIST`、`BLOCKED_HOST_LIST`、`EGRESS_MODE`），判定发生在**连接前**：Gitea 先解析 `github.com`，再判断解析结果是否在允许集合内；**解析失败或落到被过滤的地址段**都会输出同一句 `remote address is not allowed`（社区同类案例见 §6.4 引用）。

按"最能解释 16:50 成功 → 16:52 起持续失败、且配置未变"的顺序排：

| 假设 | 内容 | 判别方法（在 NAS 上） | 先验 |
|---|---|---|---|
| **H1** | NAS（或 Gitea 容器）**DNS 解析失败/无返回**，被过滤器当成"不允许的地址" | `docker exec <gitea> nslookup github.com` / `ping -c1 github.com`；看容器 `/etc/resolv.conf` | **最高**（突变 + 无配置改动） |
| **H2** | 解析到**被过滤的地址段**（私网 / CGNAT 100.64/10 / NAT64 `64:ff9b::/96` / IPv6） | 同上，看返回的具体 IP 是否公网 IPv4 | 中（若 NAS 网络改了 DNS 或启用了 DNS64） |
| **H3** | `ALLOWED_HOST_LIST` 未含 `github.com`，或 `EGRESS_MODE=strict` | 读 NAS 上 Gitea `app.ini` 的 `[security]` 与 `[migrations]` 段 | 低（16:50 还成功过，除非刚改过配置/升级） |

**结论：根因未定（UNKNOWN），但已把范围压到"NAS 上 github.com 的解析结果"这一个变量上。** 本轮无 SSH/SMB 凭据，**没有也不应该**去改 NAS 配置。

### 6.3 修复方案（两套，**待授权**，任选其一）

- **方案 N1（最小、可立即回滚）**：在 NAS 上给 Gitea 容器的 DNS/hosts 固定 GitHub 的 IPv4，例如把 `github.com` 解析到当前公网 A 记录（本机观测 20.6.7.17；以 NAS 实际可达的地址为准）。Gitea 容器需 `--add-host` 或挂载 hosts 后重启容器。**风险：GitHub 换 IP 会失效**，需记一笔台账。
- **方案 N2（配置层）**：在 `app.ini` 显式放行，如 `[security] ALLOWED_HOST_LIST = github.com,*.github.com,172.16.0.0/12,192.168.0.0/16`（或 `[migrations]` 同名键），`EGRESS_MODE=lax`，然后重启 Gitea 并点一次 Sync。**风险：放宽出站白名单，安全面变大**，建议只加 `github.com`/`*.github.com` 与内网段。
- 两套方案都要求：**改前备份 `app.ini`**、改后先跑一次 `push_mirrors-sync` 验证、失败立即回档。
- **临时替代路径（不需要 NAS）**：由**用户本人**在本机用自己保管的 Fine-grained PAT 直接 `git push https://github.com/weiwei52o/g22-ops.git main`（助手不读取、不记录 PAT）。本轮已实测本机 `github.com:443` 可连，但 `git ls-remote` 早前出现过 `Connection was reset`，能否稳定推成功需用户实测。

### 6.4 引用

社区同类案例（Gitea 28.x 升级后出现同一句报错，结论指向"目标域名解析到被过滤的地址"，临时手段是 hosts 固定 IPv4）：`forum.gitea.com` 主题 “No longer able to mirror some Github repos: migration/cloning from 'github.com' is not allowed”（2026-11-17）。

---

## 7 E 段：新发现的安全问题（P0，**本轮不修，仅报告**）

- `D:\G22_CENTER\01_Server\Production\wwwroot\web\gm\dl.aspx` L10 硬编码 `const string GMPASS = "……";`（**明文，8 位，此处刻意打码**），同一文件又用 `DlToken` 参与 `Token()` 生成 Cookie。
- 该文件**已被 Git 跟踪并推送到 GitHub 公共镜像**：仓库内副本 `04_Repository\g22-ops\wwwroot\web\gm\dl.aspx` 与生产文件**逐字节相同**（25,950 B，`436BA03578155A454C2A026AE1E72125042F6648F8D65B72F0CD3C45E802448B`）；`api.github.com/contents` 回读该路径 **size=25,950、`GMPASS` 存在=True**（`blob sha=c06b55d4…5841`）。Git 历史首次引入为 `fd9b60f [G22-250] 凭据外置…`（那次外置了 `Web.config`/脚本，**漏了这个 .aspx 里的常量**）。
- 放大因素：IIS 在 **0.0.0.0:18085** 监听该 GM 页（局域网可达；公网映射 UNKNOWN）。一旦口令外泄且页面可达，攻击者可直接点「暂停推送」把对外**降级到 1.5.70**，或用 `devon` 把任意码切到内测通道。
- **建议（需授权，本轮不做）**：
  1. **立即改口令**（服务端一行常量 → 或迁到 `web.config` 的 `appSettings` / 站点外的 secrets），改完重启站点；
  2. 仓库侧把该常量改为读配置（**不回写**明文），并**避免再引入历史**（用户红线：不重写历史 → 旧口令靠"改口令"作废，而不是靠重写）；
  3. 顺带把 `gm` 目录加访问限制（IP 白名单/仅本机回环），或把页面绑定到 `127.0.0.1:18085`。
- **为什么不按"顺手修掉"处理**：本轮任务书禁止扩大范围、禁止改生产；且改口令会立刻让现有 Cookie 失效（影响服主当前会话），必须由用户决定时机。

---

## 8 F 段：Git 三方状态

| 位置 | HEAD | 状态 |
|---|---|---|
| 本地 `D:\G22_CENTER\04_Repository\g22-ops` | 见 `GIT_STATUS.txt`（368 提交后回填） | — |
| 内网 Gitea `wenwen/g22-ops` | 见 `GIT_STATUS.txt` | — |
| GitHub `weiwei52o/g22-ops` | `27e2331c8ca9a3124b42472c3e1726456e8c5aa7` | **滞后**，镜像 BLOCKED（§6） |

- G22-367 复核材料：已于上一轮入库并推送内网 Gitea（`efcbd2e`，含 `docs/G22-367/` 14 文件），本轮未改动其内容。
- 本轮材料：`docs/G22-368/`（本报告 + DECISION + EVIDENCE + HASHES + GIT_STATUS + 三个只读脚本）。
- 未 force、未改写历史；Gitea 保持 Private、GitHub 保持 Public 只读镜像的分工未变。

---

## 9 未完成项与 UNKNOWN（如实列出）

1. **NAS 侧 DNS / `/etc/hosts` / `app.ini [migrations]`**：**UNKNOWN**，无 SSH（22/2222/22022 closed）与 SMB 凭据，未登入、未改动。
2. **Gitea `push_mirrors-sync` 根因**：**UNKNOWN**（已缩小到"NAS 上 `github.com` 的解析结果"；H1/H2/H3 待 NAS 侧验证）。
3. **GitHub 公共镜像**：**BLOCKED**，仍停在 `27e2331`（落后 3 个提交：`d759f6b`、`efcbd2e`、本轮）。
4. **GM 口令 P0**：**未修**（需授权；改口令会影响现有会话）。
5. **R1 游戏内验收**：仍 **NOT TESTED**（需独显客户端实机）。
6. **`_master` 历史残留**（Launcher 286 / dev 62 / pub 72 件，可匿名按名下载）：**未处理**，本轮只统计未动。
7. **`updates_dev` 0 文件**是否等同"dev 通道完全无效"：**不成立**（`Launcher_dev` 仍提供清单），已在 §5 更正。

---

## 10 交付物与复现命令

| 文件 | 说明 |
|---|---|
| `REPORT.md` | 本报告 |
| `DECISION.md` | 364 部署 / dev 退役 / pub 归档 三项决策建议与前置条件 |
| `EVIDENCE\db-dev-channel.txt` | `dbo.g22_dl` 结构与 dev 分布（只读） |
| `EVIDENCE\db-dev-usage.txt` | 5 条码活跃度（code 打码） |
| `EVIDENCE\launcher_pub-inventory.txt` | pub 目录概况与三通道对照 |
| `EVIDENCE\launcher_pub-SHA256.csv` | pub 75 文件逐件 SHA256（恢复清单） |
| `EVIDENCE\pub-references.txt` | `Launcher_pub` 聚焦引用扫描（68,008 文件） |
| `EVIDENCE\364-preflight-reexec-367audit.txt` | 364 六件/五脚本/12 断言重跑（FAIL=0） |
| `EVIDENCE\gitea-mirror-attempts.txt` | 两次同步尝试 + 状态 + 版本/开关 |
| `EVIDENCE\nas-probe.txt` | NAS 端口/SMB/本机对照探测 |
| `EVIDENCE\github-mirror-exposure.txt` | 公开镜像是否暴露 GM 口令（打码） |
| `HASHES.txt` | 本目录全部证据文件 SHA256 |
| `GIT_STATUS.txt` | 三方 HEAD 与同步尝试摘要 |
| `q_dev_channel.ps1` / `q_dev_usage.ps1` / `q_pub_inventory.ps1` | 三个**只读**调查脚本（可独立复跑） |

复现：

```powershell
# 1) DB 只读调查（需本机 SQL 实例与站点 secrets）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-368\q_dev_channel.ps1
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-368\q_dev_usage.ps1
# 2) pub 盘点
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-368\q_pub_inventory.ps1
# 3) 364 复核（367 只读审计脚本，可重跑）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-367\audit367.ps1
# 4) 镜像状态与同步（只读 + 触发）
#    GET  /api/v1/repos/wenwen/g22-ops/push_mirrors
#    POST /api/v1/repos/wenwen/g22-ops/push_mirrors-sync
```

---

**结束状态：待幽幽复核。364 未部署、dev 未退役、pub 未归档、NAS 未改动、GitHub 镜像仍 BLOCKED（已如实标注，不宣称完成）。**
