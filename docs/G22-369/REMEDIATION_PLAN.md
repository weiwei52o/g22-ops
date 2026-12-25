# G22-369｜整改执行方案（REMEDIATION_PLAN）

> 本文件是「授权后怎么办」的执行手册。**当前未执行**：生产零写入，等待幽幽授权。

## 一、一句话方案

把 GM 口令从 4 个源码文件里拿掉，改读服务器本地文件 `D:\g22\_newshop\server\_gmsecret\gm.pass`；给 `/gm` 加 IP 白名单；登录留痕；改完**不需要重启站点、不需要回收应用池**。

## 二、改动清单（只这 6 项）

| # | 动作 | 目标 | 类型 |
|---|---|---|---|
| M1 | 覆盖 `gm\dl.aspx` | 生产 | 文件替换（payload 版） |
| M2 | 覆盖 `gm\dlzip.aspx` | 生产 | 文件替换 |
| M3 | 覆盖 `gm\default.aspx` | 生产 | 文件替换 |
| M4 | 覆盖 `gm\RechargeAdmin.aspx.cs` | 生产 | 文件替换（`CodeFile` 动态编译，无 bin 重编） |
| M5 | 新建 `_gmsecret\gm.pass`（24 位新口令） | 生产脚本目录（web 根外） | 新建 |
| M6 | 新建 `_gmsecret\gm.allow.txt`（IP 白名单） | 同上 | 新建 |

**明确不做**：不改 `web.config`；不改 `secrets\appsettings.config`；不改 `Launcher`/`Launcher_dev`/`Launcher_pub`/`updates*`；不删不改 `.bak_*`（另案授权）；不动数据库结构；不动 IIS 绑定。

## 三、执行前检查（apply.ps1 自动做）

1. payload 4 件 + `gm.pass` + `gm.allow.txt` 齐备；
2. 生产 4 件当前哈希 == `rollback\gm\*.BEFORE`（现场未漂移，否则中止）；
3. 打印 4 件 BEFORE/AFTER 哈希前 16 位供人工对照。

任一项不过 → 立即退出码 2，不写半个文件。

## 四、执行步骤（需授权）

```powershell
# 第 1 步：演练（零写入，随时可跑）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-369\apply.ps1

# 第 2 步：真部署（需幽幽明确说「授权执行」）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-369\apply.ps1 -Commit

# 第 3 步：只读验收（含 HTTP 探活）
pwsh -NoProfile -File D:\G22_CENTER\07_Deploy\G22-369\verify.ps1 -Probe
```

`apply.ps1 -Commit` 内部顺序（fail-closed）：

1. 再次校验 6 件齐备与 4 件现场一致性；
2. 备份现场 4 件 → `rollback\at_<时间戳>\gm\`；
3. 建 `_gmsecret\` → 写 `gm.pass`、`gm.allow.txt`；
4. 覆盖 4 个页面；
5. 写后哈希比对（4 件 payload == 生产；`gm.pass` 长度 ≥16）；
6. 输出 deployment log → `apply_<时间戳>.log`；失败返回 3，提示立即回滚。

## 五、口令轮换规程

- **不重复用旧口令**：新口令 24 位随机，与旧值长度即不同（旧 8 位）。
- **旧口令失效机制**：`Token() = SHA256(SALT|口令)`，口令变 → 旧口令进不来、所有旧 Cookie 同时作废。四种页面的盐不同（`DlToken` / `GmSignSalt` / 无），但都随口令变。
- **口令保管**：
  - 唯一副本 `D:\g22\_newshop\server\_gmsecret\gm.pass`（部署后请幽幽抄进自己的密码管理器，然后**不要**再写回任何文档/仓库/聊天）；
  - 交付包里 `payload\secrets\gm.pass` 是同一份，部署完成后可删除；
  - 证据与报告只登记其 SHA256（`c57015ca…`），不登记内容。
- **日常改口令**：直接改 `gm.pass` 一行 → 立即生效，无需任何重启。改完请把 `_gm_auth.log` 里对应时段的 `login-ok` 记一下，确认是自己。

## 六、IP 白名单策略

| 场景 | 建议配置 |
|---|---|
| 只在服务器本机/局域网用 | `127.0.0.1,::1,192.168.1.*,10.*`（交付包默认） |
| 需要从家里公网直连 | 追加固定出口 IP，如 `...,203.0.113.7` |
| 临时放开 | 把整行清空（= 不限制，只靠口令）→ 不建议长期 |

- 支持 `1.2.3.*` 前缀通配；IPv6 回环自动折算 `::1 → 127.0.0.1`。
- 被拦时返回 **404**（不暴露页面存在），同时写 `_gm_auth.log` 的 `deny-ip`，便于自查「是不是自己把 IP 挡了」。

## 七、部署后观察（T+0 ~ T+7）

1. `_gm_auth.log`：出现非本人 IP 的 `login-fail` 连续 ≥5 次 → 说明有人还在试旧口令（大概率是脚本/爬虫拿到过镜像），此时**必须**保持新口令不弱、并考虑把 `/gm` 从公网彻底摘掉。
2. `gm_ops_log`：仍应为 0 新增（除本人操作）。
3. 玩家侧：`dl.ashx` 下载量无明显异常下降（证明没误伤下载链路）。

## 八、后续可选强化（各自另立任务，不在本轮）

| 编号 | 事项 | 价值 |
|---|---|---|
| N1 | 把 `gm\*.bak_*` 移出 web 根到 `quarantine\` | 去掉磁盘上的旧口令副本 |
| N2 | 在 NAS/路由器层把 `/gm` 与玩家下载面（`/dl.ashx`、`/updates`、`/Launcher`）分离，或只放行必要路径 | 从网络层收口，比 IP 白名单更硬 |
| N3 | `/gm` 全部动作加 anti-CSRF token；`RechargeAdmin` 去掉 `?k=口令` | 防钓鱼/防日志泄口令 |
| N4 | `icacls` 收紧 `_gmsecret` 到 `IIS_IUSRS:(R)` + Administrators | 防本机其它账户读口令 |
| N5 | 轮换 `GmSignSalt` / `DlToken`（会让所有 GM Cookie 失效一次） | 若怀疑盐也曾外泄 |
| N6 | Git 侧：新提交删除历史字面量（**不重写历史**），并在 `docs/` 留整改说明 | 让后来 clone 的人拿到干净版本 |

## 九、授权口令（幽幽只需回一句）

> 「G22-369 授权执行 apply -Commit」

或

> 「G22-369 先不动，只保留候选包」

未收到前：一切停留在 DRY-RUN。
