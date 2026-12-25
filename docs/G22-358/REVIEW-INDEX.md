# G22-358 在线复核直达索引（GitHub main）

> 对象：幽幽商店「伊维卡的结晶珠」道具说明全为问号（ItemID `92392`，说明键 `xml.itemdb.48640`）。
> 结论：不是缺键、不是编码坏，而是 **48640 的值仍是韩文**，中文客户端无谚文字形 → 逐字显示 `?`。
> 修复：只改 1 行（`ItemDB.china.txt` 第 38,641 行），**staged 完成、未部署**；部署须用户单独批准。
> 本索引所有链接都指向**具体文件**（非目录），可在 GitHub 页面直接打开；内容与 Gitea main 同源（Gitea Push Mirror 单向同步）。

## 1. 主报告
- [G22-358-REPORT.md（根因、四类成因排除、事实链 F1–F10、沙箱 20 项、风险与未决）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/G22-358-REPORT.md)

## 2. 修改前后对照
- [358-DIFF.md（字节级总览 + 单行 unified diff + 翻译依据 + 未改动证明）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/358-DIFF.md)
- [ItemDB.china.txt.line48640.diff（纯 diff 片段，可逐字节核对）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/ItemDB.china.txt.line48640.diff)

## 3. 部署与回滚脚本全文
- [apply.ps1 全文（9,960 B，默认 DryRun，`-Commit` 才写）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/scripts/apply.ps1.txt)
- [rollback.ps1 全文（5,508 B，默认 DryRun，第三种哈希拒绝覆盖）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/scripts/rollback.ps1.txt)
- [verify358.ps1 全文（4,637 B，只读状态判定 PRE/POST/THIRD/MIXED + 验签）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/scripts/verify358.ps1.txt)

## 4. 构建与测试脚本
- [build358.py（单段字节替换 + 自检：行数/差异行/键序/BOM）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/scripts/build358.py)
- [sandbox358.ps1（沙箱正向 15 项 + 反向 5 项，生产只读）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/scripts/sandbox358.ps1.txt)
- [evidence358.ps1（只读证据采集，可复跑）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/scripts/evidence358.ps1.txt)

## 5. apply 目标清单与执行顺序
- [358-APPLY-TARGETS.md（4 个物理文件 + 1 个版本号，10 步执行顺序，影响面）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/358-APPLY-TARGETS.md)

## 6. 回滚方式
- [358-ROLLBACK.md（前提条件、执行顺序、手工兜底与应有哈希）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/358-ROLLBACK.md)

## 7. 失败路径与 WARNING
- [358-RISK-ANALYSIS.md（apply/rollback 逐步骤失败行为 + W1–W9 风险清单）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/358-RISK-ANALYSIS.md)

## 8. 只读取证（可复跑，全部由 evidence358.ps1 产出）
- [EVIDENCE-TEXT-KEY.txt（7 个数据层里 48639/48640 的真实值：pack×3、松散×2、服务端×1、staged×1）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/evidence/EVIDENCE-TEXT-KEY.txt)
- [EVIDENCE-TEXTTABLE-INVENTORY.txt（全盘 46 份副本逐份哈希与 48640 语种，证明无官方中文）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/evidence/EVIDENCE-TEXTTABLE-INVENTORY.txt)
- [EVIDENCE-BASELINE-STATE.txt（生产 8 个受管文件状态 + fsutil 硬链接证明 + verify358 输出）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/evidence/EVIDENCE-BASELINE-STATE.txt)
- [EVIDENCE-MANIFEST.txt（现役 files.txt 关键行、version 1.5.98、sig 344 B）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/evidence/EVIDENCE-MANIFEST.txt)

## 9. 沙箱测试证据
- [SANDBOX-TRANSCRIPT.20261225_090238.txt（20 项用例逐条命令、退出码与输出，RESULT PASS=20 FAIL=0）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/evidence/SANDBOX-TRANSCRIPT.20261225_090238.txt)
- [tree.baseline.20261225_090238.txt（沙箱全树哈希基线）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/evidence/tree.baseline.20261225_090238.txt)
- [tree.after-rollback.20261225_090238.txt（apply+rollback 往返后全树哈希，与基线一致）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/evidence/tree.after-rollback.20261225_090238.txt)

## 10. 哈希清单
- [HASHES.txt（本目录全部文件 bytes+SHA256；另附生产当前值与被排除的 staged 件哈希）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/HASHES.txt)

## 11. 敏感信息检查
- [SENSITIVE-CHECK.txt（明文凭据/口令/令牌/内网地址扫描结果）](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-358/SENSITIVE-CHECK.txt)

## 12. 本仓库**不含**的东西（复核时请注意）

- `ItemDB.china.txt.358staged`（8,593,169 B）：完整游戏文本资源，按红线**不入仓**，只登记 SHA256（见 `HASHES.txt` 末段）。复现方式见 `358-DIFF.md` §五（跑 `build358.py`，输入为生产当前文件）。
- 生产环境备份：`03_Project_Memory\_backups\20261225_G22-358\<stamp>`，属本地运维目录，不入仓。
- 任何数据库、玩家数据、凭据明文。

## 13. 一句话结论

静态侧证据链闭合（E1），修复只 1 行、沙箱 20/20 PASS、生产 0 字节写入；**实机 tooltip 效果未验证（E4）**，且 `data` 与 `pack` 谁生效存在台账冲突（见 `358-RISK-ANALYSIS.md` W1），部署必须等用户批准。
