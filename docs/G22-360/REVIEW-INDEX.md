# G22-360 在线复核直达索引（GitHub main）

> G22-360 覆盖四块：A R1 实机验证准备（结论 **UNTESTED**）、B R2 分发修复（**停在待发布，未落生产**）、C 客户端清理复核（只分类不删）、D 隔离区管理（全保留不回收）。
> 所有链接指向具体文件（非目录），内容与 Gitea main 同源（Gitea Push Mirror 单向同步到 GitHub）。

## 1. 主报告

- [REPORT.md（G22-360 主报告）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/REPORT.md)

## 2. 两个脚本与只读核查脚本全文（`.txt` 后缀保持字节原样）

- [apply.ps1 全文（10,571B / 211E7A9E…）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/scripts/apply.ps1.txt)
- [rollback.ps1 全文（5,109B / 83FF0CE8…）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/scripts/rollback.ps1.txt)
- [verify.ps1 全文（1,558B / 11EEBE06…，纯只读）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/scripts/verify.ps1.txt)
- [run_sandbox_tests.ps1 全文（9,204B / 110A6B18…，15 项沙箱用例）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/scripts/run_sandbox_tests.ps1.txt)

## 3. 哈希与清单

- [SCRIPT-SHA256.csv（脚本 + payload 4 件 + 清单的字节数与 SHA256）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/SCRIPT-SHA256.csv)
- [PRE-PUBLISH-MANIFEST.csv（4 件 before/after 字节数与 SHA256）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/PRE-PUBLISH-MANIFEST.csv)
- [test-evidence/prod-state-before.txt（生产六目标件改前状态）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/test-evidence/prod-state-before.txt)

## 4. 沙箱与故障模拟证据

- [test-evidence/SANDBOX-TESTS.log（T01–T15 全量输出：命令、退出码、前后状态快照）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/test-evidence/SANDBOX-TESTS.log)

## 5. R2 分发修复证据

- [test-evidence/pack1-entries-table.txt（两版 pack1 目录 29 条逐条对撞，内容 29/29 相同）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/test-evidence/pack1-entries-table.txt)
- [test-evidence/pack1-entries-cmp.json（29 条名称/偏移/压缩尺寸/内容哈希的机读版）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/test-evidence/pack1-entries-cmp.json)
- [test-evidence/chunks-regen-proof.txt（对现役 5 包复算 chunks，5/5 逐字节 MATCH）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/test-evidence/chunks-regen-proof.txt)
- [test-evidence/files.txt-diff.txt（清单只改 1 行的逐行证据）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/test-evidence/files.txt-diff.txt)
- [test-evidence/offline-integrity.txt（独立验签 + 逐行下载判定 + chunk Range 模拟）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/test-evidence/offline-integrity.txt)
- [test-evidence/launcher-mechanism-strings.txt（启动器 version.dat/签名/chunk/校验机制字符串）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/test-evidence/launcher-mechanism-strings.txt)

## 6. C / D 证据

- [test-evidence/client-classification.txt（客户端 1,647 件与清单对照、12 件未受管明细）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/test-evidence/client-classification.txt)
- [test-evidence/client-unmanaged.txt（12 件未受管文件清单）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/test-evidence/client-unmanaged.txt)
- [test-evidence/quarantine-verify.txt（隔离区 51 件清单逐件重算 + 38 件未登记发现）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-360/test-evidence/quarantine-verify.txt)

## 7. 需要人工拍板的点

- R2 发布路径二选一（发布 18,633,219 母本版 / 回退 18,633,016 官方版），见 REPORT.md §2.8。
- R1 必须一次实机观察才能定性，见 REPORT.md §1.3。
