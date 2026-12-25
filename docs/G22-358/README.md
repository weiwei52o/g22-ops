# G22-358｜幽幽商店「伊维卡的结晶珠」道具说明乱码修复（staged，未部署）

一句话：该道具（ItemID `92392`）的说明键 `xml.itemdb.48640` 在所有现存文本表里**都是韩文**，中文客户端没有谚文字形，
于是整段说明逐字渲染成 `?`。修复 = 只把这一行的值换成**按官方韩文原文的忠实译文**（1 行、−36 字节），
其余 98,338 行字节级不动，`itemdb.xml` / `youyou.mint` 一个字节没改。

- 状态：**staged 完成，未部署**；`apply.ps1` 从未 `-Commit`，生产写入 0 字节
- 根因等级：**E1**（数据 + 全盘副本清点闭合）；实机效果 **E4**（需用户在实机开客户端看 tooltip）
- 沙箱：**20/20 PASS**（正向 15 + 反向 5，全部写入只发生在 `_sandbox\replica`）

## 先看这三份

1. [`REVIEW-INDEX.md`](REVIEW-INDEX.md) —— 全部材料 GitHub 直达链接
2. [`G22-358-REPORT.md`](G22-358-REPORT.md) —— 结论、事实链、沙箱结果、风险与未决
3. [`358-DIFF.md`](358-DIFF.md) —— 改前/改后单行 diff 与翻译依据

## 目录内容

| 文件 | 说明 |
|---|---|
| `G22-358-REPORT.md` | 主报告 |
| `358-DIFF.md` / `ItemDB.china.txt.line48640.diff` | 修改前后对照 |
| `358-APPLY-TARGETS.md` | apply 目标清单与 10 步执行顺序 |
| `358-ROLLBACK.md` | 回滚方式与应有哈希 |
| `358-RISK-ANALYSIS.md` | 失败路径 + WARNING W1–W9 |
| `scripts/` | apply / rollback / verify / build / sandbox / evidence 脚本（`.txt` 后缀保持字节原样） |
| `evidence/` | 4 份只读取证 + 沙箱 transcript + 全树哈希 |
| `HASHES.txt` | 全部交付件字节数与 SHA256 |
| `SENSITIVE-CHECK.txt` | 敏感信息扫描结果 |

## 与 G22-357 系列的关系

**无关**。358 只处理客户端文本表一行文本；357 系列（三项 `.mint` 修复 + 部署脚本补强）依旧未部署、
`TODO-20261225-014` 依旧挂起，本任务按任务书要求**没有扩展 357 的部署脚本工程**。

## 生效前提（重要）

修复要真正到玩家端，必须执行 `apply.ps1 -Commit`（写两处松散文本副本 + 更新 `files.txt` 该行 + 重签 `files.txt.sig` + 抬 `version.txt` 1.5.98→1.5.99），
这一步会全网下发，属于"部署"，**须用户单独批准**。若实机仍显示问号，说明客户端读的是 pack 层，
需另批"pack 等长原地补丁"方案（技术难点见 `358-RISK-ANALYSIS.md` W1）。
