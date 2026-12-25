# G22-378 修改文件清单

## 生产影响面：1 个文件

| # | 生产路径 | 改动前 SHA256 | 改动后 SHA256 | 大小 | 改动量 |
|---|---|---|---|---|---|
| 1 | `<SERVER-ROOT>\wwwroot\web\gm\default.aspx` | `FACE111B（前 8 位；完整值仅本地保留）` | `7895EE5C（前 8 位；完整值仅本地保留）` | 173,461 → 174,339 B | +12 / −2 行 |

## 具体改动点

| 位置 | 类型 | 内容 |
|---|---|---|
| 约第 105 行（`AUTHLOG_ERR` 之后） | 新增 | `static string LogSafe(string s, int max)`：去 CR/LF、`\|`→`/`、限长截断加 `~` |
| 约第 115 行 | 修改 | `GmAuthLog` 拼行时三个字段全部传 `LogSafe(...)` |
| 约第 277 行 | 修改 | 锁定分支前插 `GmAuthLog("login-locked","default")` |
| 约第 281 行 | 新增 | 清计数之后 `GmAuthLog("login-ok","default")` |
| 约第 296 行 | 新增 | 失败分支 `GmAuthLog("login-bad","default")` |

## 没有碰的东西

- 登录判定 `Same(F("pw"), GMPASS)`、锁定阈值/时长、`LOGIN_FAIL` 结构与并发锁
- Cookie 下发参数（`gm_auth`、12h、`Path=/gm`、HttpOnly、SameSite=Lax）、`Redirect`
- `GmAuthLog` 的三级失败回落链路（`server_gmsecret` → `CodegenDir` → `AUTHLOG_ERR`+Trace）
- `gm.pass`、`gm.allow.txt`、`web.config`、`secrets\appsettings.config`
- `RechargeAdmin.*`、`dl.aspx`、`dlzip.aspx`、五个 `.bak_*`
- 数据库、IIS 配置、服务状态、NAS / Gitea / GitHub

## 交付包内文件

| 文件 | 作用 |
|---|---|
| `payload\gm\default.aspx` | 候选件（唯一部署文件），174,339 B |
| `work\default.aspx.ORIG` | 基线副本，173,461 B |
| `build_378.ps1` | 生成候选件 + 12 条结构断言 |
| `check_378.ps1` | script 块/渲染块双份编译 + `LogSafe` 语义实测 + 断言 |
| `apply_378.ps1` | 默认 DRY-RUN；`-Commit` 写；备份 + 写后哈希；支持 `-TargetPath` 沙箱 |
| `rollback_378.ps1` | 只认哈希等于基线的备份；默认 DRY-RUN |
| `DIFF.txt` | 统一差异（12 增 2 删） |
| `EVIDENCE\*.txt` | 构建、编译/清洗矩阵、DRY-RUN、沙箱日志 |
