# G22-376 备份与回滚说明

## 一、备份件位置与哈希

目录：`<DEPLOY-ROOT>\G22-376\backup\`

| 文件 | 大小 | SHA256 | 内容 |
| --- | --- | --- | --- |
| `gm.pass.bak_20261225_201035` | 24 B | `C754FC9A（前 8 位；完整值仅本地保留）` | 轮换前的生产口令文件（G22-370 期 24 位随机串，UTF-8 无 BOM 无换行） |
| `gm.allow.txt.bak_20261225_201152` | 243 B | `E54FFEC851D8F623887269D579FF1853BAB87E51952BA3B2A245C5C7B2766711` | G22-375 注释修正前的原件（4 行，CRLF，无 BOM） |

- 备份件为**必要备份**类别（§53.1），保留至下一次口令轮换确认后由用户裁定是否归档；
- 备份文件 ACL 沿用源目录权限（仅 Administrators/SYSTEM 完全控制、IIS 侧只读），与生产件同权限水平；
- **备份文件含口令明文**：不得复制进仓库、不得上传、不得截图。

## 二、回滚触发条件

出现下列任一情况，立即回滚，不在坏状态上继续叠加：

1. GM 后台登录用新口令失败（而轮换前可用）；
2. 后台出现 500 / 页面报错 / CSRF 或白名单异常；
3. 下载授权页 `dl.aspx` 或打包页 `dlzip.aspx` 认证异常；
4. 审计日志出现双落点失败红条（`审计日志异常`）。

## 三、回滚步骤（口令）

```powershell
# 1) 管理员 PowerShell（IsAdmin=True）
# 2) 还原口令文件（覆盖写，保持原字节）
Copy-Item -LiteralPath '<DEPLOY-ROOT>\G22-376\backup\gm.pass.bak_20261225_201035' `
          -Destination '<JUNCTION-SERVER>\server_gmsecret\gm.pass' -Force
# 3) 校验哈希（必须等于 C754FC9A（前 8 位；完整值仅本地保留））
Get-FileHash -LiteralPath '<JUNCTION-SERVER>\server_gmsecret\gm.pass' -Algorithm SHA256
```

- **不需要**回收应用池、不需要启停服务（`GmSecret` 逐请求读文件，本轮已 E3 印证）；
- 回滚后必须重做一次"能否登录"验证（旧口令应恢复有效，新口令应被拒）；
- 回滚本身会再次作废所有现有 `gm_auth` / `g22dl` 会话（`Token()` 依赖口令）。

## 四、回滚步骤（G22-375 注释）

```powershell
Copy-Item -LiteralPath '<DEPLOY-ROOT>\G22-376\backup\gm.allow.txt.bak_20261225_201152' `
          -Destination '<JUNCTION-SERVER>\server_gmsecret\gm.allow.txt' -Force
# 期望哈希：E54FFEC851D8F623887269D579FF1853BAB87E51952BA3B2A245C5C7B2766711
```

注释行不参与解析，回滚不会改变任何放行结果（仅恢复文案）。

## 五、不需要回滚的部分

| 项 | 原因 |
| --- | --- |
| 四个 GM 页面、`web.config`、`secrets\appsettings.config` | 本轮零改动（哈希与外部登记一致） |
| 五个 `.bak_*` | 未移动、未删除、未改名 |
| 数据库 | 本轮零 SQL |
| 服务 | 未启停 |

## 六、回滚的边界（不要做的事）

1. **不要**把口令回滚成"更早的 8 位硬编码旧口令"——该值已在 G22-368 确认泄露进过公开镜像，恢复它等于主动重新引入已知风险；
2. **不要**为了回滚去回收应用池、重启站点或重启游戏服务（无必要，且有 5 分钟锁定计数被清零等副作用）；
3. **不要**改动 `gm.allow.txt` 的规则行（第 3 行）来做"回滚"，两者的作用域不同；
4. 回滚后**不要**保留"半套"状态（例如只回滚口令不回滚注释）：两项各自独立回滚、独立验证，并把结果记进台账。
