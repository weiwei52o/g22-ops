# G22-291｜08 Git 提交记录

- 仓库：`D:\G22_CENTER\04_Repository\g22-ops`（main）
- 远程：`http://192.168.1.2:3000/wenwen/g22-ops.git`

## 提交 1

```
0703f8d  [G22-291] 14 个私服原创副本 NPC 入口关闭包 + 82 文件面板包核验 + 2019 官服服务端来源判定（正式环境零写入）
父提交   ab03715  [G22-290] 补交付文档 08_Git提交记录
推送     ab03715..0703f8d  main -> main（成功）
```

入库内容：

| 路径 | 文件数 | 说明 |
|---|---|---|
| `deploy/G22-291/stage/{ch1,house}/` | 4 | 改后脚本（daiyi2 / kanna4） |
| `deploy/G22-291/backup/{ch1,house}/` | 4 | 逐字节原件 |
| `deploy/G22-291/SHA256-改前改后.csv` | 1 | 4 行，含字节与行数 |
| `deploy/G22-291/g291_stage.ps1` | 1 | 可复现生成脚本（含断言） |
| `deploy/G22-291/apply.ps1` / `verify.ps1` / `rollback.ps1` | 3 | 部署 / 只读核验 / 回滚 |
| `docs/G22-291/` | 8 | README + 01–07（含 06 CSV） |

未入库（临时产物，本地保留）：`deploy/G22-291/apply.log.*`、`rollback.log.*`。

## 提交 2（补本文件）

见 `git log` 第二条 `[G22-291] 补交付文档 08_Git提交记录`。

## Git 侧回滚

```
git revert 0703f8d        # 安全
# 或 git reset --hard ab03715（仅本地，不 --force 推）
```

注意：Git 回滚只影响受控副本；正式环境恢复必须走 `deploy\G22-291\rollback.ps1` 与 `deploy\G22-290\rollback.ps1`。
