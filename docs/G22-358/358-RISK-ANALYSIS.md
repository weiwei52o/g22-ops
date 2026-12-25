# G22-358 失败路径分析与 WARNING 风险清单

目的：让复核者一眼看到"哪一步会怎样失败、失败了会不会伤到生产"。

## 一、apply.ps1 的失败路径

| 步骤 | 可能失败 | 脚本行为 | 生产影响 | 沙箱用例 |
|---|---|---|---|---|
| 预检 staged | 文件缺失 | `[FAIL] staged file missing` → 退出 1 | **零写入** | N1 PASS |
| 预检 staged | 被篡改/放错版本 | `[FAIL] staged sha/size ...` → 退出 1 | **零写入** | N2 PASS |
| 预检目标 | 目标缺失/大小不符 | `[FAIL] target missing / size mismatch` → 退出 1 | **零写入** | — |
| 预检目标 | 目标不是改前哈希（第三种状态） | `[FAIL] target sha mismatch` → 退出 1 | **零写入** | N3 PASS |
| 预检别名 | Junction 断链、别名看到别的字节 | `[FAIL] alias view not equal to old sha` | **零写入** | — |
| 预检清单 | 旧行出现 0 次或多次 | `[FAIL] manifest old line occurrences = N` | **零写入** | N4 PASS |
| 预检清单 | 已含新行（之前 apply 过） | `[FAIL] manifest already carries the new line` | **零写入** | A6 覆盖（重复 apply） |
| 预检版本 | `version.txt` ≠ 1.5.98 | `[FAIL] version.txt = X` | **零写入** | — |
| 预检依赖 | 签名脚本/公钥缺失，或 `-PrivKey` 未传/路径不存在 | `[FAIL] signature private key not supplied` / `[FAIL] prerequisite missing` | **零写入** | 沙箱首轮真实踩到过（签名脚本中文名被 ASCII 化），已修复 |
| 备份 | 复制后哈希不符 | `[FAIL] backup verification failed` | **零写入** | — |
| 写第 1 处 | 写完哈希不符 | `[FAIL] post-write sha mismatch` + `[STATE] already written …` → 停 | 仅第 1 处已写，清单未动（客户端不会拿到"清单新/文件旧"） | — |
| 写第 2 处 | 同上 | 同上 | 两处文本已新、清单未动 → 客户端仍按旧清单运行，可安全回滚 | — |
| 改清单 | 内容未变 / 换行数变化 / 出现 BOM | `[FAIL] …` → 停，`[STATE]` 列出已写文件 | 文本已新、清单旧 → 同 N3 场景，用备份回滚 | — |
| 重签 | 签名长度 ≠ 344 | `[FAIL] sig length` | 清单已新、签名旧 → 启动器会拒绝清单，客户端拿不到更新（不会显示错文本），可回滚 | — |
| 验签 | 独立验签失败 | `[FAIL] independent signature verification FAILED` | 同上 | — |

**核心性质**：所有写入之前的检查都是"全有全无"；写入阶段的每一步都紧跟一次重读哈希；失败时一定打印"本次已写入哪些 / 未写入哪些"，不会含糊。

## 二、rollback.ps1 的失败路径

| 场景 | 行为 | 影响 |
|---|---|---|
| 备份 stamp 不存在 / 5 个备份不齐 | `[FAIL] backup file missing` → 拒绝 | 不动任何文件（N5 PASS） |
| 目标处于第三种哈希 | `[FAIL] target is not in the post-apply state … refusing to overwrite a third state` | **不覆盖**，留人工调查 |
| 清单不含新行 | `[FAIL] files.txt does not carry the post-apply line -- refusing` | 不覆盖 |
| 还原后哈希 ≠ 改前 | `[FAIL] restored hash != old hash` | 立即报警 |
| 还原后签名验不过 | `[FAIL] restored signature does not verify` | 立即报警 |

## 三、WARNING 清单（不是失败，但必须知道）

| # | WARNING | 说明 / 处置建议 |
|---|---|---|
| W1 | **data 与 pack 谁生效存在台账冲突** | `BUG-20261223-002`（pack 优先）vs `TOOL-20261214-028`（G20 实测 data 优先）+ 本次 F10 证据（中文名只在松散层）。本次按"data 生效"实施；**若实机仍显示问号 → 转 pack 方案，需另批** |
| W2 | 发布即全网下发 | 版本号 1.5.98→1.5.99，所有客户端下次启动会拉 8.59 MB；属"部署"，须用户批准 |
| W3 | 译文非官方 | 值是按官方韩文原文的忠实翻译；取得官方中文后应整行替换并重跑构建 |
| W4 | 签名副产物 | `Launcher` 目录会新增 `files.txt.sig.bak.<stamp>`（与既有 `.bak_*` 同风格），可留可清 |
| W5 | 服务端无需重启 | 本次只改客户端文本表；若服务端 `GameServer64_*` 目录下也有同名文本表（其 48639 为 `100点卷`，属错代副本），**本次不碰**，也不影响 tooltip |
| W6 | 二分查找顺序 | `local\xml\*.txt` 必须严格按键升序；本次只改值、键序逐项一致，已断言 |
| W7 | 实机验收空缺 | 本机无 GPU/客户端，属 E4；需用户在实机开客户端确认 tooltip 中文正常、无问号 |
| W8 | 清单字节数不变 | 旧 size 8593205 与新 size 8593169 位数相同、sha 等长，因此 `files.txt` 总字节数仍是 177,797；判断是否更新要看**内容**不看长度（`verify358.ps1` 已按内容判定） |
| W9 | 沙箱与生产路径差异 | 沙箱脚本是把真实脚本的路径常量替换成 `_sandbox\replica\…`，其它逻辑逐字相同；生产 Junction 别名等价性由 `fsutil hardlink list` 单独证明，沙箱里用"别名=同一文件"近似 |

## 四、绝对不做的事（本任务红线）

- 不执行 `apply.ps1 -Commit` / `rollback.ps1 -Commit`（生产）
- 不启停服务、不改数据库
- 不改三项 `.mint`（G22-357 系列仍未部署）
- 不重建 staged 包以外的任何包
- 不改写 Git 历史、不 force push
