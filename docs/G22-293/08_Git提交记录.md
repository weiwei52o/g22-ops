# 08｜Git 提交记录

仓库：`D:\G22_CENTER\04_Repository\g22-ops`（远程 `http://192.168.1.2:3000/wenwen/g22-ops.git`，分支 main）

## 提交 1（本轮主提交）

```
0059a52  [G22-293] 5本缺口逐本审查：仅木桩2本可隐藏；Kraken判B；可逆补充包制作完成（未部署）
```

内容：
- `deploy/G22-293/` 13 个文件 —— `g293_stage.ps1`、`apply.ps1`、`verify.ps1`、`rollback.ps1`、`SHA256-改前改后.csv`，`stage/`+`backup/` 各 4 个模板（`GameServer64_ch1`/`GameServer64_house` × `2309141Stake1.xml`/`2309142Stake2.xml`）。
- `docs/G22-293/` 9 个文件 —— README、01 遗漏 5 本逐本审查、02 Kraken 来源溯源、03 共享依赖分析、04 82 加 5 覆盖完整性、04 覆盖总表.csv、05 新增隐藏包说明、06 回滚与验证说明、07 证据哈希清单.sha256。

## 提交 2（本文件补录）

```
fb1e726  [G22-293] 补 08_Git提交记录
```

内容：`docs/G22-293/08_Git提交记录.md` 本份文档。

## 本轮未入库的内容

| 内容 | 原因 |
|---|---|
| `D:\G22_CENTER\01_Server\Production\**` 的 5 本模板与关联脚本 | 只读审查 + 包制作，正式环境零写入、零启停，无改动可提交 |
| `deploy\G22-290\`、`deploy\G22-291\` | 已在 G22-290/291 轮次入库，本轮原样保留未动，等待维护窗口部署 |
| `D:\G22_CENTER\03_Project_Memory\` 台账（D-037／CHG-032／TEST-042／TODO-044） | 项目记忆为本机唯一事实来源，按规范不入 Git（`docs/` 只放交付副本） |
| `D:\g20s2\docs\G20魔改知识档案.md` | 跨项目档案，位于 G20 目录，不属本仓库；已追加 G22-293 节并重新登记指纹 |

## 提交后校验

- `check`：PASS（0）
- `selfcheck`：PASS（0）
- 工作区：干净
