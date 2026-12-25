# G22-359 ｜ GitHub 在线复核直达索引

镜像：`https://github.com/weiwei52o/g22-ops`（public 只读，由 Gitea Push Mirror 单向同步）
分支：`main`

## 1. 主报告与审计

- 主报告：[G22-359-REPORT.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-359/G22-359-REPORT.md)
- 五包审计明细：[PACK-AUDIT.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-359/PACK-AUDIT.md)
- 五包机器可读统计：[pack-audit.csv](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-359/pack-audit.csv)
- 跨包同路径 21 条：[cross-pack-collisions.csv](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-359/cross-pack-collisions.csv)

## 2. 清理证据

- 清理执行记录与回滚步骤：[CLEANUP.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-359/CLEANUP.md)
- 客户端 53 行清单（逐项 SHA256）：[CLEANUP-MANIFEST.client.csv](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-359/CLEANUP-MANIFEST.client.csv)
- 分发目录 37 件清单：[CLEANUP-MANIFEST.server.csv](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-359/CLEANUP-MANIFEST.server.csv)
- 哈希/体积/chunk 对照：[HASHES.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-359/HASHES.txt)
- 敏感扫描结论：[SENSITIVE-CHECK.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-359/SENSITIVE-CHECK.txt)

## 3. 阶段一（G22-358 正式发布）材料

- 发布记录：[docs/G22-358/PUBLISH-20261225.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/PUBLISH-20261225.md)
- 358 完整报告（staged 阶段）：[G22-358-REPORT.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/G22-358-REPORT.md)
- 358 复核索引：[REVIEW-INDEX.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/REVIEW-INDEX.md)
- 目标文件与顺序：[358-APPLY-TARGETS.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/358-APPLY-TARGETS.md)
- 风险与 WARNING：[358-RISK-ANALYSIS.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/358-RISK-ANALYSIS.md)
- 回滚说明：[358-ROLLBACK.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/358-ROLLBACK.md)
- unified diff：[358-DIFF.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/358-DIFF.md) / [ItemDB.china.txt.line48640.diff](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/ItemDB.china.txt.line48640.diff)
- 部署/回滚脚本：`docs/G22-358/scripts/` 下 [apply.ps1](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/scripts/apply.ps1)、[rollback.ps1](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/scripts/rollback.ps1)、[verify358.ps1](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/scripts/verify358.ps1)

## 4. 357 系列（部署脚本工程，仍为"未部署"状态）

- 357A 复核索引：[docs/G22-357A/REVIEW-INDEX.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/REVIEW-INDEX.md)
- 357D 复核索引：[docs/G22-357D/REVIEW-INDEX.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357D/REVIEW-INDEX.md)
- 357F 复核索引：[docs/G22-357F/REVIEW-INDEX.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357F/REVIEW-INDEX.md)

## 5. 复核入口建议

1. 先读 `G22-359-REPORT.md` 第五节的 R1/R2 两条遗留风险（这是本轮唯一未闭合项）。
2. 用 `HASHES.txt` 复算现役五包哈希，比对 `_master\Launcher\files.txt` 的 5 行。
3. 用 `CLEANUP-MANIFEST.*.csv` 的 `To` 列核对隔离区文件齐全（88 件），确认没有"移到别处"。
4. 独立判断 R2：`pack20250523.pack1` 本地 203 B 差异要不要修、按哪种方式修。
