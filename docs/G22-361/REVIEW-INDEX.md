# G22-361 在线复核直达索引（GitHub main）

> 一句话：R2 按复核意见**回归官方 18,633,016**，重建后四件与现役分发面逐字节相同（无内容可发布）；`apply/rollback` 修掉"异常后继续写入"；`Mabinogi.dll` 归属闭合；隔离区 89 件全部有台账。**未部署、未发布、未启服。**

## 1. 报告与索引

- [REPORT.md（整改报告）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-361/REPORT.md)
- [README.md（目录说明 + 与 360 的关系）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-361/README.md)

## 2. 脚本全文（`.txt` 保持字节原样）

- [apply.ps1（13,362 B / BEE7B0C1…）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-361/scripts/apply.ps1.txt)
- [rollback.ps1（7,747 B / D9DFB918…）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-361/scripts/rollback.ps1.txt)
- [verify.ps1（1,658 B / C7E78A6E…，纯只读）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-361/scripts/verify.ps1.txt)
- [run_sandbox_tests.ps1（14,000 B / E87D261F…，20 项用例）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-361/scripts/run_sandbox_tests.ps1.txt)

## 3. 哈希与清单

- [SCRIPT-SHA256.csv（脚本 + payload 四件的字节数与 SHA256）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-361/SCRIPT-SHA256.csv)
- [PRE-PUBLISH-MANIFEST.csv（before == after）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-361/PRE-PUBLISH-MANIFEST.csv)
- [test-evidence/prod-state.txt（生产双根四件只读状态）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-361/test-evidence/prod-state.txt)

## 4. A：分发链验证与 29 条对撞

- [test-evidence/verify-361.txt（四件三方字节比对 + 清单自洽 + 独立验签三个负例 + chunk Range 模拟）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-361/test-evidence/verify-361.txt)
- [test-evidence/pack1-29-entries.txt（官方件 vs 母本 29 条逐条内容哈希）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-361/test-evidence/pack1-29-entries.txt)
- [test-evidence/launcher-download-residual.txt（launcher.log 里"每次启动重下 + chunked fail"的原文与下载残留证据）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-361/test-evidence/launcher-download-residual.txt)

## 5. B：沙箱 20 项（含"第 N 项失败→第 N+1 项绝不写入"4 条断言）

- [test-evidence/SANDBOX-TESTS.log（T01–T20 全量：命令、退出码、汇总分类、全树状态快照）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-361/test-evidence/SANDBOX-TESTS.log)

## 6. C：客户端未受管件

- [test-evidence/MABINOGI-DLL.txt（字节/哈希/PE 版本/Authenticode 状态/清单 root 对照/root 类逐个判定/两个 .downloading）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-361/test-evidence/MABINOGI-DLL.txt)

## 7. D：隔离区台账

- [test-evidence/QUARANTINE-LEDGER.20261225.csv（92 行合并台账：88 保留件 + 2 已删账户 + 2 台账自身）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-361/test-evidence/QUARANTINE-LEDGER.20261225.csv)
- [test-evidence/quarantine-ledger-run.txt（复核运行输出：PASS/FAIL/MISSING 计数与总量）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-361/test-evidence/quarantine-ledger-run.txt)

## 8. 待批事项（本轮不做）

1. 客户端母本 `pack20250523.pack1` 是否替换为官方 18,633,016（属客户端改动）。
2. R1（itemdb 48639/48640 pack 层韩文）实机取证。
3. `Mabinogi.dll`（私服自制、未签名、伪装 dsound.dll）行为审查。
