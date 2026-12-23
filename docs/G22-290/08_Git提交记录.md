# G22-290｜08 Git 提交记录

- 仓库：`D:\G22_CENTER\04_Repository\g22-ops`（main）
- 远程：`http://192.168.1.2:3000/wenwen/g22-ops.git`

## 提交 1

```
3035ce3  [G22-290] 私服内容来源审计与官方恢复专项：A/B/C/D 四类清单 + 41 个私服副本面板入口可逆隐藏部署包（正式环境零写入）
父提交   d02c496  [G22-289] 补交付文档 07_Git提交记录
推送     d02c496..3035ce3  main -> main  （成功）
```

入库内容：

| 路径 | 文件数 | 说明 |
|---|---|---|
| `deploy/G22-290/stage/GameServer64_ch1/` | 41 | 改后模板（activeness="false"） |
| `deploy/G22-290/stage/GameServer64_house/` | 41 | 同 |
| `deploy/G22-290/backup/GameServer64_ch1/` | 41 | 逐字节原件 |
| `deploy/G22-290/backup/GameServer64_house/` | 41 | 同 |
| `deploy/G22-290/SHA256-改前改后.csv` | 1 | 82 行 |
| `deploy/G22-290/apply.ps1` / `verify.ps1` / `rollback.ps1` | 3 | 部署/校验/回滚 |
| `docs/G22-290/` | 8 | 本目录文档副本 |

未入库（临时产物，按 §53 在本地目录保留、不入库）：`apply.log.20261223_184900`、`rollback.log.20261223_184900`。

## 提交 2（补本文件）

见 `git log` 第二条 `[G22-290] 补交付文档 08_Git提交记录`。

## 工作区

推送后 `git status --short` 应无输出（干净）。

## 回滚 Git 侧

```
git revert 3035ce3      # 或 git reset --hard d02c496（仅本地，不 --force 推）
```

注意：Git 回滚只影响受控副本；正式环境恢复必须走 `deploy\G22-290\rollback.ps1`。
