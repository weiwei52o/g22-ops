# G22 凭据与配置外置说明（G22-250）

> 本文件只记录**机制与位置**，**不包含任何口令、令牌的真实值**。真实值只存在于
> `D:\g22\_secrets\g22.secrets.json`（DPAPI 按用户加密，永不入库）。

## 1. 机制总览

| 环节 | 位置 | 是否入库 |
| --- | --- | --- |
| 凭据库（密文） | `D:\g22\_secrets\g22.secrets.json` | 否（`.gitignore` 已封） |
| 凭据加载器 | `tools/g22_secrets.ps1` | 是 |
| 凭据维护工具 | `tools/g22_secrets_admin.ps1` | 是 |
| 站点连接串/令牌 | `wwwroot/web/**/secrets/*.config`（生产机生成） | 否（`.gitignore` 已封） |
| 站点 Web.config | 仅保留 `configSource` / `<appSettings file=...>` 引用 | 是 |
| 受控副本内的模板 | `tools/g22_secrets_admin.ps1` 内的 `$webTemplates` | 是（占位符 `{SqlSaPassword}` 等） |

- 加密方式：Windows DPAPI，**CurrentUser**（计划任务运行账户均为 `youyou`，已实测 PS 5.1 / PS 7 双解释器解密成功）。
- 换账户/换机器必须 `g22_secrets_admin.ps1 -Reencrypt` 重加密，否则解密抛明确异常（不会静默返回空口令）。
- ACL：`D:\g22\_secrets` 已 `icacls /inheritance:r`，仅授予 Administrators / SYSTEM / `DESKTOP-IAI62H7\youyou`。

## 2. 凭据键位（仅名称与用途）

| 键 | 用途 | 消费方 |
| --- | --- | --- |
| `SqlSaPassword` | SQL Server sa 口令 | 站点 configSource、`_tools` 各脚本、计划任务 |
| `RedisPassword` | Redis 口令 | 站点 webshop appSettings |
| `NpcAccountPassword` | NPC 机器人账号游戏登录口令 | NPCClient 侧（本轮未改，见 EXCLUDED.md） |
| `GmSignSalt` | GM 后台 Cookie 签名盐 | 根站点 appSettings → `gm/default.aspx` |
| `DlToken` | 下载授权令牌 | 根站点 appSettings → `gm/dl.aspx`、`gm/dlzip.aspx` |
| `PayToken` | 支付回调令牌 | webshop appSettings → `PayNotify.aspx.cs` |
| `QcToken` | 快速确认令牌 | webshop appSettings → `QuickConfirm.aspx.cs` |

## 3. PowerShell 侧调用约定

```powershell
. 'D:\g22\_tools\g22_secrets.ps1'
$pwd = Get-G22Secret -Name SqlSaPassword     # 取单个
$cs  = New-G22ConnectionString -Database mabinogi   # 拼连接串
```

- 脚本头部的 `param()` 默认口令统一改为 `''`，并在 param 块后自动补齐：
  `if ([string]::IsNullOrEmpty($Password)) { $Password = $g22SqlPwd }`
- 因此**老的显式传参调用方式仍然有效**，不传则自动从凭据库取。

## 4. 站点侧调用约定

- `web.config`：`<connectionStrings configSource="secrets\connections.config" />`、`<appSettings file="secrets\appsettings.config" />`
- 站点代码统一走 `ConfigurationManager.ConnectionStrings["MabiDB" | "MabiChronicle" | "MabiWebShop"]` 与 `ConfigurationManager.AppSettings["DlToken" | "GmSignSalt" | "PayToken" | "QcToken"]`。
- `secrets/*.config` 由 `g22_secrets_admin.ps1 -SyncWebSecrets` 生成；**改模板后必须重跑该命令**，不要手改生成物。
- `.config` 后缀在 IIS 侧被拒（实测 404），因此 secrets 文件不可被外部下载。

## 5. 运维须知

- 轮换口令：`g22_secrets_admin.ps1 -Rotate -Name SqlSaPassword` → 再 `-SyncWebSecrets` → 重启依赖进程（用户手动）。
- 自检：`g22_secrets_admin.ps1 -Verify`（只列长度与解密结果，不打印明文）。
- 备份：`_secrets` 目录**必须**随系统一起备份，但它**不能进 Git**；DPAPI 密文离开本机/本账户即失效。
