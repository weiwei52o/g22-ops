# G22-444R-2 · 03 · ReadOnly 重新定级与防护能力矩阵

## 1. 本轮真实操作测试（证据：`evidence/p0_readonly_quarantine.csv` C 段）

环境：`DESKTOP-IAI62H7\youyou`（非管理员），全部在 `07_Deploy\G22-444R-2\sandbox\C*` 临时目录，未触碰正式 ACL。

| 用例 | 操作 | 结果 |
|---|---|---|
| C1 | `[IO.File]::Delete` 删除 ReadOnly 文件 | **BLOCKED**，文件仍在 |
| C2 | `Remove-Item -Force` 删除 ReadOnly 文件 | **DELETED**（先清属性再删） |
| C3 | `[IO.File]::WriteAllText` 覆盖 ReadOnly 文件 | **BLOCKED** |
| C4 | `Clear-GenReadOnly` 后 `[IO.File]::Delete` | **DELETED** |
| C5 | ReadOnly 文件 `Rename-Item` | **RENAMED**（属性不阻挡重命名/移动） |
| C6 | 当前身份与文件 Owner 比对 | 同一身份 `youyou`，可自行清属性 |

## 2. 定级结论

ReadOnly **只能定位为"防误操作/误覆盖"的措施，不能描述为安全边界**：
同一身份即可 `Remove-Item -Force`、`Rename-Item`、`Clear` 属性后删除；它能挡住的只是不显式清属性的直接写入/删除调用（C1、C3）。

## 3. 防护能力矩阵（能防什么 / 不能防什么）

| 机制 | 能防 | 不能防 | 依据 |
|---|---|---|---|
| 目录 DENY `(D,DC)` | 同身份下的删除/原子替换/清理（互斥） | 其它高权身份；新建 `.new/.ok` 不继承目录 DENY（继承=False 实测，444R） | 444R 03 文档 + 本轮未重测 |
| 文件 DENY `(D,DC)` | 该文件被删除（掩码 0x10040） | 内容改写（不含 Write）；子项不传播（`Set-Acl` 不继承） | 444R 03 文档 |
| ReadOnly 属性 | `[IO.File]::Delete`、`WriteAllText` 等未清属性的写入 | `Remove-Item -Force`、`Rename-Item`、同身份清属性 | 本轮 C1–C6 |
| 提交标记 `.ok`（schema/seq/sha256/bytes） | 数据/标记不一致时阻断读者与清理 | 有写权限者可伪造标记 | 444R 01/02 文档 |
| 清理门禁（DELETE token + ≤10s 新鲜扫描） | 未经扫描/超期的删除调用 | 绕过门禁直接 `[IO.File]::Delete` | 444R `Remove-GuardGeneration3` |

## 4. 身份分离方案与状态

设计要求：写入身份（低权、仅追加）、清理身份（仅隔离/删除）、读取身份（只读）分离，靠 ACL 而非属性形成边界。

本机限制：非管理员，不能创建专用服务账户/服务任务，也无法在验证环境中证明 Deny 对"另一个低权身份"的实际效果。

因此：
- 目录/文件 DENY 的**同身份互斥**已实测（444R）；
- **专用低权写入身份的隔离效果：BLOCKED**（未验证，不声称误删风险已解决）；
- 本轮**未修改任何正式 ACL**（`03_Project_Memory`、`g20s2\docs` 的 `(OI)(CI)(DENY)(D,DC)` 保持原样，生产文件 `(I)(DENY)(D,DC)`）。

## 5. 结论口径

误删风险**未被证明已解决**。当前可声称的只有："ReadOnly + 提交标记 + 清理门禁 + 目录/文件 DENY 共同提高误操作成本，且同身份互斥可复现"。安全边界必须等专用身份验证（BLOCKED）。
