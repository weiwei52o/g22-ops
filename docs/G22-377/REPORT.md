# G22-377 REPORT —— 充值页白名单注释解析缺陷修复（候选包，未部署）

任务：G22-377（P0）。修复 `RechargeAdmin.aspx.cs` 的 `GmIpAllowed()` 与 `default.aspx` / `dl.aspx` / `dlzip.aspx` 三页同源的白名单注释解析缺陷。
状态：**候选包已完成全部离线验证；生产未改动；等幽幽复核与部署授权。**

---

## 1. 缺陷是什么（根因）

`gm.allow.txt` 是"注释 + 数据"混排的纯文本：

```
# 开头为注释行，不参与匹配；文件缺失/为空/全为注释=拒绝全部访问
# 20261225 G22-370：仅本机 + 局域网；不开放公网 GM 入口（要开需单独授权并追加出口 IP）
<LOOPBACK>,::1,<LAN-SUBNET>.*
```

`default.aspx`、`dl.aspx`、`dlzip.aspx` 三页都有 `AllowClean()`：先按行过滤掉 `#` 开头的注释行与空行，再拼成 CSV 去做匹配。
**只有 `RechargeAdmin.aspx.cs` 缺这一步**——它把整份文件内容（含两行中文注释里的逗号）直接 `Split(',')`。

后果（由语义矩阵实测复现，不是推测）：

| 项 | 旧实现（生产现状） | 说明 |
|---|---|---|
| 首个 token 长度 | **142 字符** | 两行 `#` 注释 + `<LOOPBACK>` 被粘成一个 token |
| `<LOOPBACK>` | **False（拒绝）** | 被注释文字吞掉 → 本机访问充值页拿到 `404 Not Found` |
| `::1` | True | 幸运地仍是独立 token |
| `<LAN-HOST-B>` | True | `<LAN-SUBNET>.*` 通配段未受影响 |

所以现役表现是：**局域网机器能进充值页，服务器本机打不开**（第 30 行 `if (!GmIpAllowed()) { GmAuthLog("deny-ip"); Response.StatusCode = 404; ... }` 直接 404），这就是 G22-373 记录里 F2 现象的同源缺陷。

---

## 2. 怎么改的（最小改动）

只改一个文件、只加一个方法、只改一行调用：

1. 在 `GmSecret(...)` 之后插入 `private static string AllowClean(string s)`——**与 `default.aspx` 第 63–77 行逐字一致**（`\r` 归一 → 按 `\n` 切行 → 去空行 → 跳 `#` 行 → 逗号拼接）。
2. `GmIpAllowed()` 第一行：
   - 改前 `string allow = GmSecret("gm.allow.txt");`
   - 改后 `string allow = AllowClean(GmSecret("gm.allow.txt"));`

`gm.allow.txt` 的 IP 规则一个字都没动（仍是 `<LOOPBACK>,::1,<LAN-SUBNET>.*`），`fail-closed` 判断 `if (allow.Length == 0) { GmAuthLog("deny-noallow"); return false; }` 原样保留，IP 归一（`::1`→`<LOOPBACK>`、`::ffff:` 前缀剥离）与前缀通配逻辑原样保留，`act=login/reject/void/gen/csv/batch` 全部业务分支、CSRF 双提交均未触碰。

差异规模：`1 file changed, 18 insertions(+), 1 deletion(-)`（见 `DIFF.txt`）。

---

## 3. 验证证据（全部离线，无副作用）

| 验证项 | 方法 | 结果 |
|---|---|---|
| 生产件整份编译 | `csc /target:library /langversion:5` 编 `RechargeAdmin.aspx.cs` 原件 | **PASS**（无警告无错误） |
| 候选件整份编译 | 同法编候选件 | **PASS**（无警告无错误） |
| 结构断言 | `build_377.ps1` 9 条（AllowClean 存在、GmIpAllowed 已接入、裸调用消失、fail-closed 在、归一未改、login 分支未改、CSRF 未改…） | **9/9 PASS** |
| 白名单语义矩阵 | 从候选件原样抽出 `AllowClean` + `GmIpAllowed` 匹配段编成 exe，喂**真实白名单副本**（314 B，哈希与生产件一致）+ 6 组合成边界 | **12/12 PASS**（详见 `EVIDENCE\03-allow-matrix.txt`） |
| apply 前置检查 | `apply_377.ps1`（DRY-RUN） | **FAIL=0**，明确写出"未写入任何生产文件" |
| apply 全流程演练 | 把生产件复制到 `work\sandbox`，`apply_377.ps1 -Commit -TargetPath 沙箱路径` 走完整实写分支 | **PASS**（备份哈希=基线、写后哈希=候选） |
| rollback 全流程演练 | `rollback_377.ps1 -Last -Commit -TargetPath 沙箱路径` | **PASS**（回滚后 = `B87EC578…` 基线） |
| 生产零写入 | 演练前后 `Get-FileHash` 对照 | **生产件仍 `B87EC578（前 8 位；完整值仅本地保留）`，mtime 未变** |

白名单矩阵实测值（真实白名单）：

```
AllowClean 后 = [<LOOPBACK>,::1,<LAN-SUBNET>.*]
<LOOPBACK>         旧=False 新=True     ← 缺陷修复点
::1               旧=True  新=True
::ffff:<LOOPBACK>  旧=False 新=True
<LAN-HOST-B>      旧=True  新=True
8.8.8.8           旧=False 新=False    ← 非白名单仍拒绝
10.0.0.1          旧=False 新=False
192.168.2.5       旧=False 新=False    ← 同网段外不误放行
```

fail-closed 边界：空文件 / 全注释 / 全空白 → `AllowClean` 返回空串 → 拒绝全部；「仅逗号」→ 返回 `,,,,,,`（长度>0）但切分后全是空 token → 任何 IP 都不命中 → **事实上仍拒绝全部，且行为与另外三页完全一致**（一致性优先于"长度必须为 0"的表象，不改逻辑）。

---

## 4. 与充值业务的关系

- 本改动**只影响"谁来得了这个页面"**，不进入任何 `act=` 分支；登录、重置、充值、发货、CSV 导出、批量操作的代码路径零改动。
- 现役状态下 `<LOOPBACK>` 访问是 404，修复后放行；局域网访问行为不变（仍 `<LAN-SUBNET>.*`）。
- 未新增任何权限、未放开公网、未扩大 IP 白名单。

---

## 5. 部署方式（未执行，等授权）

```powershell
# 管理员会话
pwsh -NoProfile -ExecutionPolicy Bypass -File <DEPLOY-ROOT>\G22-377\apply_377.ps1            # 先 DRY-RUN 看前置检查
pwsh -NoProfile -ExecutionPolicy Bypass -File <DEPLOY-ROOT>\G22-377\apply_377.ps1 -Commit    # 授权后才跑
```

- 只覆盖 `RechargeAdmin.aspx.cs` 一个文件；写前自动备份到 `rollback\`，写后核对 SHA256 == 候选值。
- **不启停 IIS / W3SVC / WAS，不回收应用池**（`.cs` 改动由 ASP.NET 编译依赖自动感知）。
- 部署后**只做无副作用验证**：`GET /gm/RechargeAdmin.aspx` 不带任何参数，确认从本机访问不再 404、且不出现 500；不执行登录 POST、不做充值/重置/发货等业务动作。

---

## 6. 明确未做的事

- 未部署（生产件哈希仍为改动前值）。
- 未修改 `gm.allow.txt`、未扩大白名单、未开放公网。
- 未启停服务、未回收应用池、未写数据库。
- 未改 NAS / Gitea / GitHub 配置。
- 未删除或移动五个 `.bak_*`。
- `G22-378`（登录审计）、`G22-379`（锁定机制）另见各自目录。
