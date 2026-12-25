# G22-377 修改文件清单

## 生产影响面：1 个文件

| # | 生产路径 | 改动前 SHA256 | 改动后 SHA256 | 大小 | 改动性质 |
|---|---|---|---|---|---|
| 1 | `<SERVER-ROOT>\wwwroot\web\gm\RechargeAdmin.aspx.cs` | `B87EC578（前 8 位；完整值仅本地保留）` | `8722CF95（前 8 位；完整值仅本地保留）` | 26,812 → 27,747 B | 新增 1 个私有静态方法 + 改 1 行调用（+18 / −1） |

## 新增/修改的代码点

| 位置 | 内容 |
|---|---|
| 新增 `private static string AllowClean(string s)` | 逐字取自 `default.aspx` 第 63–77 行：`\r` 归一、按行切分、去空行、跳 `#` 注释行、逗号拼接 |
| `GmIpAllowed()` 第 1 行 | `GmSecret("gm.allow.txt")` → `AllowClean(GmSecret("gm.allow.txt"))`，加注释说明 20261225 G22-377 |

## 完全没有碰的东西

- `gm.allow.txt`（IP 规则一字未改，未扩白名单、未开公网）
- `gm.pass`（未轮换、未读取明文）
- `web.config` / `secrets\appsettings.config`
- `default.aspx` / `dl.aspx` / `dlzip.aspx` / `RechargeAdmin.aspx`（.aspx 页面本体）
- 五个 `.bak_*` 历史备份（原位未动）
- 任何 `act=` 业务分支、CSRF 逻辑、登录逻辑
- 数据库、NAS、Gitea、GitHub 配置
- IIS 站点、应用池、服务状态

## 交付包内文件

| 文件 | 作用 |
|---|---|
| `payload\gm\RechargeAdmin.aspx.cs` | 候选件（唯一要部署的文件），27,747 B / `8722CF95…` |
| `work\RechargeAdmin.aspx.cs.ORIG` | 改动前基线副本，26,812 B / `B87EC578…` |
| `build_377.ps1` | 从基线生成候选件 + 9 条结构断言 |
| `check_377.ps1` | 双份整份编译 + 白名单语义矩阵 + 12 条断言 |
| `copy_allow.ps1` | 提权把真实白名单复制成只读测试副本（不改原件） |
| `apply_377.ps1` | 默认 DRY-RUN；`-Commit` 才写；带备份与写后哈希核对；支持 `-TargetPath` 沙箱演练 |
| `rollback_377.ps1` | 只认哈希等于基线的备份；默认 DRY-RUN |
| `DIFF.txt` | 统一差异（18 增 1 删） |
| `EVIDENCE\*.txt` | 构建、复制、检查矩阵、DRY-RUN、沙箱演练原始输出 |
