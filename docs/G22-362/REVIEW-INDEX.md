# G22-362 在线复核直达索引（GitHub main）

> 一句话：客户端母本 pack1 已换成官方 18,633,016（备份可回滚）；两个下载残片已删（有备份）；apply/rollback 的「异常后继续」已彻底堵死（沙箱 26 用例）；Mabinogi.dll 只读审查完毕未改；**未部署、未启服、服务器分发面零写入**。

## 1. 报告与索引

- [REPORT.md（完整报告）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/REPORT.md)
- [README.md（目录说明 + 与 361 的关系）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/README.md)

## 2. 脚本全文（`.txt` 保字节）

- [apply.ps1（15,796 B / `D177BA8E…`）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/scripts/apply.ps1.txt)
- [rollback.ps1（10,540 B / `E094AF19…`）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/scripts/rollback.ps1.txt)
- [run_sandbox_tests.ps1（18,921 B / `A42FADDD…`，26 用例）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/scripts/run_sandbox_tests.ps1.txt)
- [verify.ps1（1,658 B，纯只读）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/scripts/verify.ps1.txt)
- [MabinogiDllInspect.ps1（9,185 B，自写 PE 解析，不联网不执行）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/scripts/MabinogiDllInspect.ps1.txt)
- [PRE-PUBLISH-MANIFEST.csv（803 B）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/scripts/PRE-PUBLISH-MANIFEST.csv.txt)

## 3. 相对 361 的 diff

- [DIFF-apply-361-to-362.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/test-evidence/DIFF-apply-361-to-362.txt)
- [DIFF-rollback-361-to-362.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/test-evidence/DIFF-rollback-361-to-362.txt)

## 4. 沙箱 26 用例

- [SANDBOX-TESTS.log（91,475 B：T01–T25 + T23b 的命令、退出码、汇总、状态快照、七条断言行）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/test-evidence/SANDBOX-TESTS.log)

## 5. 客户端改动证据

- [CLIENT-PACKAGE-pre.csv（替换前 package 快照）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/test-evidence/CLIENT-PACKAGE-pre.csv)
- [CLIENT-PACKAGE-post.csv（替换后快照）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/test-evidence/CLIENT-PACKAGE-post.csv)
- [RESIDUAL-MANIFEST.csv（两个 `.downloading` 的备份哈希与时间戳）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/test-evidence/RESIDUAL-MANIFEST.csv)

## 6. Mabinogi.dll 审查

- [MABINOGI-DLL-STATIC.txt（PE 头/节表熵/导入/导出/敏感 API/字符串/结论要素）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/test-evidence/MABINOGI-DLL-STATIC.txt)
- [MABINOGI-DLL-DEEP.txt（嵌入 PE 扫描、动态解析面、版本资源、manifest、Client.exe 与清单归属）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/test-evidence/MABINOGI-DLL-DEEP.txt)

## 7. 生产状态与哈希

- [SCRIPT-SHA256.csv（脚本 + payload 四件 + 客户端母本 pack1）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/SCRIPT-SHA256.csv)
- [prod-state.txt（服务器双根四件只读状态，证明零写入）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-362/test-evidence/prod-state.txt)

## 8. 待批事项

1. §2.3 新发现：`SkillLevelDescription.china.txt` 清单 3,602,560 vs 实体 3,602,558 → 需决定「按实体重算清单并重签」还是「补回正确实体」（属服务器分发面改动）。
2. R1（itemdb 48639/48640 pack 层韩文）实机 tooltip 取证。
3. Mabinogi.dll 的离线行为审查（脱壳/沙箱，不在正式环境加载）。
4. 362 脚本是否部署（本任务不含部署授权）。
