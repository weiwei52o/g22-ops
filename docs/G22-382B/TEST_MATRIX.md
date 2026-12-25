# G22-382 测试覆盖矩阵（实测 / 静态 / 禁止 / 缺陷）

证据级别定义：
- **E1** 生产源码逐行审查（静态）——`EVIDENCE\05-code-review.txt`
- **E2** 离线实机（`G22-379\work\guardtest.exe`，与生产同一份锁定核心）——`G22-382\EVIDENCE\05-post-deploy-verify_20261225_220022.txt`
- **E3** 生产实机只读证据（哈希/ACL/状态/日志）——本目录 `EVIDENCE\01/02/03/04/06`
- **E4** 生产实机主动测试（本轮禁止）

| # | 检查点 | 级别 | 结果 | 证据 |
|---|---|---|---|---|
| A1 | 生产 default.aspx 哈希 = 部署值 | E3 | PASS | 04-prod-snapshot |
| A2 | 生产 dl.aspx 哈希 = 部署值 | E3 | PASS | 04-prod-snapshot |
| A3 | 生产 dlzip.aspx 哈希 = 部署值 | E3 | PASS | 04-prod-snapshot |
| A4 | `_gmfail` 存在且 ACL = 批准方案 | E3 | PASS | 01-gm-secret-state |
| A5 | `server_gmsecret` 本层应用池只读 | E3 | PASS | 01-gm-secret-state |
| A6 | `state.tsv` 无残留锁定（0 行） | E3 | PASS | 01-gm-secret-state |
| A7 | 应用池归属 = DefaultAppPool（实测取到） | E3 | PASS | 04-prod-snapshot |
| A8 | W3SVC/WAS Running、w3wp 未换进程 | E3 | PASS | 04-prod-snapshot |
| A9 | 白名单仅本机+局域网、含不开放公网声明 | E3 | PASS | 01-gm-secret-state |
| B1 | 登录成功清空计数与锁定 | E2 | PASS | T3 |
| B2 | 登录失败计数累加、第 5 次不锁定 | E2 | PASS | T1 |
| B3 | 第 5 次失败触发 5 分钟锁定 | E2 | PASS | T1 |
| B4 | 锁定期间口令正确也拒绝 | E1 | PASS（顺序：锁判定先于比较） | 05-code-review |
| B5 | 退避 5/10/20/30 分钟 | E2 | PASS | T2（300/600/1200/1800/1799 秒） |
| B6 | 第 5 次起封顶 30 分钟 | E2 | PASS | T2 |
| B7 | 锁定成功清零后恢复可用 | E2 | PASS | T3 |
| C1 | IPv4-mapped 归一 | E2 | PASS | T6 |
| C2 | `<LOOPBACK-V6>` 归一为 <LOOPBACK> | E2 | PASS | T6 |
| C3 | IPv6 zone-id 剥离并小写 | E2 | PASS | T6 |
| C4 | 仅回环豁免锁定 | E2 | PASS | T6 |
| C5 | 回环失败不计数不落盘 | E2 | PASS | T7 |
| C6 | 代理头 `X-Forwarded-For` 未使用 | E1 | 已知边界（当前直连，可接受） | 05-code-review |
| D1 | 12 线程并发失败无丢失 | E2 | PASS | T5 |
| D2 | 并发后无临时文件残留 | E2 | PASS | T5 |
| D3 | 写临时文件 + Replace 原子替换 | E1 | PASS | 05-code-review |
| D4 | 字段非法 → fail-closed | E2 | PASS | T4（fail-corrupt:badfields） |
| D5 | 状态目录缺失 → fail-closed | E2 | PASS | T11 |
| D6 | 损坏时回环仍放行（恢复通道） | E2 | PASS | T4 |
| D7 | 空文件视为空状态不误判 | E2 | PASS | T10 |
| D8 | 应用池回收后锁定仍保留 | E4→禁止 | **NOT TESTED** | 代码级可信（磁盘态、无内存态） |
| D9 | 生产实机连错 5 次触发锁定 | E4→禁止 | **NOT TESTED** | 同一代码 E2 T1 已过 |
| E1 | 审计日志落 `_gm_auth.log` | E3 | PASS（34 行、含 login-bad/login-ok） | 01/02 |
| E2 | 日志无口令/Cookie/Token | E3 | PASS（3 类形状 0 命中） | 02-authlog-secret-scan |
| E3 | 日志字段防伪造（去 CR/LF、`|`→`/`、限长） | E1 | PASS | 05-code-review |
| E4 | 审计写失败双兜底 + 页面红条提示 | E1 | PASS（CodegenDir 兜底、AUTHLOG_ERR） | 05-code-review |
| E5 | 日志 ip 字段归一 | E1 | 未归一（原始地址），P4 | 05-code-review |
| F1 | 白名单空/全注释/读失败 → 拒绝 | E1 | PASS（deny-noallow） | 05-code-review |
| F2 | 白名单注释行不参与匹配 | E1 | PASS（AllowClean 去注释） | 05-code-review |
| F3 | 非白名单来源被拦 | E3 | PASS（7 条 deny-ip） | 02 |
| G1 | 会话 Cookie HttpOnly / SameSite / Path | E1 | PASS | 05-code-review |
| G2 | Cookie `Secure` 标记 | E1 | 无（站点 HTTP，白名单限内网）→ P3 | 05-code-review |
| G3 | Token 静态派生、无每次登录 nonce | E1 | 已知设计边界 → P3 | 05-code-review |
| G4 | 口令比较为常量时间 | E1 | 否（string ==）→ P4 | 05-code-review |
| H1 | 状态表 200 条上限生效 | E2 | PASS（≤200 行） | T8 |
| H2 | 满额时新增 IP 仍能计数 | E1+推理 | **不保证 → D1** | 05-code-review（GmFailWrite 枚举 break） |
| H3 | `Fails>0` 陈旧记录可回收 | E1 | 否（仅清 `Fails==0`）→ 并入 D1 | 05-code-review |
| H4 | 状态写失败 → fail-closed | E1 | 否（仅记 persist-err）→ **D2** | 05-code-review |
| I1 | 死代码 LOGIN_FAIL/LOGIN_LOCK 已清 | E1 | 未清 → P4 | 05-code-review |

统计：PASS **33**、NOT TESTED **2**、已知边界/低风险 **4**（C6/G2/G3/G4）、真实缺陷 **2**（H2=H3→D1，H4→D2）、清理项 **2**（E5、I1）。
