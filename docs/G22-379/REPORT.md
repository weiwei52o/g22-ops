# G22-379 报告：GM 登录防暴力锁定（A 方案候选包，**未部署**）

状态：**候选包已构建并通过离线校验 + 沙箱往返演练；生产零写入，等待幽幽批准部署。**

## 一、问题（三入口现状，只读取证）

| 入口 | 现役哈希 | 口令校验位置 | 原锁定 | 缺陷 |
| --- | --- | --- | --- | --- |
| `gm/default.aspx` | 174,339 B / `7895EE5C…` | 表单 `pw` | 进程内 `static Dictionary LOGIN_FAIL`，5 次锁 5 分钟 | **应用池回收即清零**，退避不递增，IP 未归一（`::1` 与 `<LOOPBACK>` 分别计数） |
| `gm/dl.aspx` | 33,226 B / `4F7A2D3D…` | 第 338–353 行 `Request.Form["pw"]` | **无** | 零计数，可无限尝试 |
| `gm/dlzip.aspx` | 10,369 B / `589DB609…` | 只认 `g22dl` Cookie（`Authed()`） | **无** | 无口令入口，但穷举/伪造 Cookie 无代价 |

结论：三入口口径不一致，且主入口锁定状态不跨进程生命周期，属低成本可绕过的防护。

## 二、A 方案设计（已实现）

- **状态持久化**：`<JUNCTION-SERVER>\server_gmsecret\_gmfail\state.tsv`，行格式 `ip \t 失败数 \t 锁定级别 \t 到期UTC_Ticks`
  - 放**独立子目录** `_gmfail` 而非密钥目录本身：原子替换需在同目录建临时文件，而 G22-372 已定「密钥目录本身不给写权限」
- **并发安全**：命名互斥体 `G22_GM_FAIL_MUTEX`（`WaitOne` 超时降级为“不落盘但不放行”）+ 临时文件 + `File.Replace`（同卷、保留目标 ACL、原子替换）
- **阈值与退避**：失败 5 次触发；首次 5 分钟，之后按锁定级别倍增 5 → 10 → 20 → 30 分钟封顶；成功登录清零（连锁定级别一起清）
- **IP 归一**：`::1`、`::ffff:<LOOPBACK>`、`::ffff:a.b.c.d` 统一成 IPv4 形态，避免换写法绕过
- **fail-closed**：状态文件解析失败 / 状态目录缺失 → 非本机 IP 一律拒绝（`why=fail-corrupt:…` 进审计）；**仅本机回环永久豁免**（管理员恢复通道）
- **三入口统一**：`default.aspx`（锁定判断 / 成功清零 / 失败计数三处整体替换）、`dl.aspx`（口令前加锁定、下发 Cookie 后清零、`login-fail` 前计数）、`dlzip.aspx`（`IpAllowed` 后加锁定；**带错 Cookie 才算无效凭据计数，无 Cookie 属未登录不计数**）
- **可运维**：条目上限 200、过期 24h 顺手回收；`clear_gm_fail.ps1` 提供 `-List` / `-ClearIp` / `-ResetAll`（默认只读，改动前备份 `state.tsv.bak_<时间戳>`，非管理员 `exit 3`）
- **不引入 App_Code**：站点 `App_Code` 已有 `DataBase.cs`(62,708 B) 等 4 文件，新增类一旦编译失败会 **全站 500**；故三页各自内联一份**逐字相同**的锁定核心（与既有 `AllowClean`/`GmAuthLog` 复制风格一致），核心 8,120 字符

## 三、候选件

| 文件 | 基线 | 候选 | 体积 | 增/删行 |
| --- | --- | --- | --- | --- |
| `default.aspx` | `7895EE5C（前 8 位；完整值仅本地保留）` | `1FB1F854（前 8 位；完整值仅本地保留）` | 174,339 → 183,134 B | +185 / −24 |
| `dl.aspx` | `4F7A2D3D（前 8 位；完整值仅本地保留）` | `6DC589E5（前 8 位；完整值仅本地保留）` | 33,226 → 43,010 B | +187 / −1 |
| `dlzip.aspx` | `589DB609（前 8 位；完整值仅本地保留）` | `081C776F（前 8 位；完整值仅本地保留）` | 10,369 → 20,239 B | +194 / −1 |

完整差异见 `DIFF.txt`（676 行），逐文件哈希见 `HASHES.txt` / `SHA256SUMS.txt`。

## 四、校验结果（全部实测）

**A 段 三页离线编译**（`csc /langversion:5` + `System.Web.dll` 等 6 引用）：三页均 0 error 0 warning。

**B 段 18 项单测**（真实编译核心 + 独立测试宿主，状态落临时目录）：

| 用例 | 内容 | 结果 |
| --- | --- | --- |
| T1 | 阈值 5、成功归零、锁定级别递增 | PASS |
| T2 | 退避 5/10/20/30/30 分钟（±1 秒容差） | PASS |
| T3 | 成功登录清零（含级别） | PASS |
| T4 | 状态文件损坏 → fail-closed，但回环仍放行 | PASS |
| T5 | **12 线程并发无丢失**（末态 级别=2 余数=2，无 `.tmp` 残留） | PASS |
| T6 | IP 归一化 + 仅回环豁免 | PASS |
| T7 | 回环连错 10 次不落盘 | PASS |
| T8 | 条目上限 ≤200 | PASS |
| T9 | 过期记录回收 | PASS |
| T10 | 空文件不误判为损坏 | PASS |
| T11 | 状态目录缺失 → fail-closed | PASS |

**C 段 静态断言**：`AllowClean` 未改动、`IpAllowed`/`GmAuthLog` 仍各 1 处唯一、无硬编码口令、无明文账号、白名单仍走 `AllowClean`、三页锁定核心逐字一致（8,120 字符）——全 PASS。

**沙箱往返演练**（`work\sandbox\`，不触碰生产）：
- `apply_379.ps1 -Commit -TargetRoot work\sandbox` → exit 0：备份哈希=基线、写后哈希=候选、逐字节一致、FAIL=0（`EVIDENCE\04-apply-sandbox.txt`）
- `rollback_379.ps1 -Last -Commit -TargetRoot <同路径>` → exit 0：三页恢复基线（`EVIDENCE\05-rollback-sandbox.txt`）
- 演练后沙箱三页哈希 = 生产三页哈希（一致）→ 生产全程未被触碰
- 沙箱备份集已移到 `work\sandbox_backup\`，**不在** `backup\` 真实回滚根里，避免误用

**正式路径 DRY-RUN（预期被拒，门禁有效）**：`apply_379.ps1` 无参数运行 → `FAIL=3`、exit 1，三项为 `IsAdmin=False`、`appcmd` 读配置权限不足、密钥目录 ACL 未含 DefaultAppPool。这是设计预期：**正式部署必须在管理员会话执行**，普通会话不会写任何东西。

## 五、过程中修掉的自身缺陷（如实记录）

1. `apply_379.ps1` 中 `"IIS APPPOOL\$AppPool:(OI)(CI)M"` 被解析成作用域变量 → 整脚本 ParserError（沙箱分支虽不执行，但解析全文即失败）。已改为 `${AppPool}:`，`Parser.ParseFile` 验证 **PARSE_OK**。
2. `build_379.ps1` 静态断言 `-notmatch 'App_Code'` 被我自己写在核心注释里的“不用 App_Code 是为了避免全站重编译”误命中。已改为断言“读写实现自带（`GmFailWrite`/`GmFailRead` 各 1 处）”。

## 六、部署时会做什么（`apply_379.ps1 -Commit` 计划）

1. 前置 6 项：三页哈希=基线、应用池=DefaultAppPool、密钥目录存在、密钥目录 ACL 含 DefaultAppPool 读、`IsAdmin=True`、候选哈希=登记值
2. 备份三页到 `backup\<时间戳>\`
3. 建 `server_gmsecret\_gmfail\`：`/inheritance:r` + `SYSTEM`/`Administrators` 完全控制、`IIS APPPOOL\DefaultAppPool` 修改、`IIS_IUSRS` 只读 —— **只给该子目录写权限，密钥目录本身不加写**
4. 预建空 `state.tsv`（继承上述 ACL，供 `File.Replace` 保留）
5. 覆盖三页 + 写后哈希 + 逐字节校验
6. 不启停 IIS、不回收应用池、不碰 `gm.pass` / `gm.allow.txt` / `web.config` / 五个 `.bak_*`

## 七、部署后需人工确认的点

- 本机回环连错 10 次**不应**被锁（管理员恢复通道），审计应有 `login-fail` 但无锁定
- 局域网另一台机器连错 5 次应被锁 5 分钟，第 6 次提示剩余时间；继续连错进入 10 分钟档
- **应用池回收后锁定状态仍在**（本方案与旧实现的本质区别，必须实测一次）
- `clear_gm_fail.ps1 -List` 能看到该 IP，`-ClearIp <ip> -Commit` 能解锁

## 八、未做 / 不能做

- **未部署**（任务卡明示只做候选包），生产三页哈希与部署前一致
- 未改 `gm.pass`、未轮换口令、未生成随机密码；本报告与全部日志不含任何口令明文
- 未改 NAS / Gitea 服务配置 / GitHub 镜像策略；未强推、未改历史
- 未处理五个 `.bak_*`（原位未动）
- 未处理 G22-368 遗留项

## 九、待拍板的三个口径

1. `dlzip.aspx` 的“带错 Cookie 才计数、无 Cookie 不计数”是否满足“三入口统一计数”的字面要求？
2. `server_gmsecret\_gmfail\` 子目录给 DefaultAppPool 修改权限是否可接受（密钥目录本身不加写）？
3. 部署时机（需管理员会话，建议与下次维护窗口合并）。
