# G22-373 部署就绪评估（针对 v3 修复包）

- 评估对象：`D:\G22_CENTER\07_Deploy\G22-373\fix_v3\payload\gm\` 3 件
- 当前生产：372 v2 已上线（口令已外置、ACL 已收紧、审计可用），但 `default.aspx` 500、`127.0.0.1` 404
- 结论：**v3 具备可部署条件，但须幽幽明确授权**；本任务停在"复核材料已就绪"

## 一、就绪项（17 项）

| # | 检查项 | 结果 | 证据 |
|---|---|---|---|
| 1 | 应用池身份 = `IIS APPPOOL\DefaultAppPool` | PASS | 编译目录属主；SID `S-1-5-82-3006700770-…` |
| 2 | 生产 3 件哈希 = v2 基线（无漂移） | PASS | apply_v3 DRY-RUN 逐件打印 |
| 3 | v3 候选 3 件哈希 = 登记值 | PASS | `FACE111B…` / `4F7A2D3D…` / `589DB609…` |
| 4 | v3 候选不含旧硬编码口令 | PASS（布尔比对 0 命中） | apply_v3 DRY-RUN |
| 5 | 语法编译（script 块） | PASS 3/3 | `09b-compile-check-v3.txt` |
| 6 | 渲染块编译（`<% %>`） | PASS 58/1/0 块 | 同上 |
| 7 | `AllowClean` 语义 | PASS（127.0.0.1 / <LAN-HOST> 命中，8.8.8.8 拒绝，全注释→拒绝） | `10-allowclean-test.txt` |
| 8 | `F()` 空安全 | PASS（`?? ""`，全文件 32 处 `F("…")` 调用受益，第 322 行原有守卫仍有效） | 代码 diff |
| 9 | 密钥目录是否需改 | 否（v3 不动 `server_gmsecret`） | apply_v3 只写 3 页 |
| 10 | ACL 是否需改 | 否（沿用已生效的目录/日志 ACL） | 07-authlog-read |
| 11 | web.config 是否需改 | 否 | 范围声明 |
| 12 | Launcher / updates / 下载链路 | 不动 | 范围声明 |
| 13 | 数据库 | 不动 | 范围声明 |
| 14 | 服务启停 | 不需要（页面自动重编译） | apply_v3 尾部提示 |
| 15 | 备份 | apply_v3 自动备份 3 件到 `rollback\v2_<stamp>\gm` | 脚本实现 |
| 16 | 回滚 | `rollback_v3.ps1 -Restore <stamp>`（DRY-RUN 已验） | 脚本 + DRY-RUN |
| 17 | 当前会话管理员 | **BLOCKED**（日常令牌 IsAdmin=False，需 UAC 提权） | `01-preflight.txt` |

## 二、执行顺序（授权后）

```
① 提权执行 apply_v3.ps1 -Commit      → 期望 exit 0
② 只读 GET http://<LAN-HOST>:18085/gm/default.aspx → 期望 200 + 登录页
③ 只读 GET http://127.0.0.1:18085/gm/default.aspx   → 期望 200（F2 已修）
④ 只读 GET /gm/dl.aspx、/gm/dlzip.aspx（无 cookie） → 期望 200 登录页 / 403 无认证
⑤ 读 `_gm_auth.log` 增量，确认不再出现 deny-ip（127.0.0.1）
⑥ 人工用新口令登录（幽幽手动，助手不参与、不记录）
⑦ 服务状态前后对照 + 生产哈希对照 → 出验收表
```

## 三、脚本退出码

| 码 | 含义 |
|---|---|
| 0 | 成功（DRY-RUN 亦为 0） |
| 2 | 前置校验失败（生产基线漂移 / 候选哈希不符 / 候选含旧口令） |
| 3 | 写后校验失败（哈希不符或含旧口令） |
| 4 | 非管理员会话（COMMIT 拒绝） |
| 6 | 应用池身份不符（非 DefaultAppPool） |

## 四、部署前必须确认（给幽幽的批准清单）

1. 授权执行 `apply_v3.ps1 -Commit`（会覆盖 3 个生产页面）。
2. 确认 v3 的改动就是这两处（`F()` 空安全 + 白名单去注释），不接受额外改动。
3. 确认部署后由幽幽人工登录验证（新口令在 `server_gmsecret\gm.pass`，助手不读取不输出）。
4. 确认五个 `.bak_*` 继续保留在生产（本轮只做了隔离副本）。
