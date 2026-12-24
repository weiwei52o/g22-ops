# G22-357D 故障模拟与路径验证完整记录（16 项）

对象：`deploy/G22-357/apply.ps1`（11,020B / `311A09780FF5C04C5A62D655E295129FB713BA321BBA756AA4C085BE93E11961`）、
`deploy/G22-357/rollback.ps1`（6,555B / `A44A57BE219FF234D7FA9BA8C1ACCF5FB4CF57EE92266F8DE953A35395F3E9C4`）。
测试脚本：`07_Deploy\G22-357D\sim.ps1`（T1–T11）与 `07_Deploy\G22-357D\simE.ps1`（全树哈希快照补充取证）。
机器：DESKTOP-IAI62H7 / Windows / PowerShell 7（`pwsh -NoProfile`）。

## 0. 计数口径（先说清楚，避免与报告表对不上）

本文件共 **16 项**，与任务书「16 类故障模拟」对应关系如下：

- 第 1–14 项 = 14 个独立用例（T1、T2、T3、T4、T4b、T5、T6a、T6b、T7、T8、T9、T10、T11a、T11b）。
- 第 15 项 = 真实现役路径上的 **6 次 DryRun**（apply/rollback × both/ch1/house），合并为 1 项。
- 第 16 项 = **测试前后全树哈希一致性**（T1/T2/T3/T4/T10 零写入 + T11 部署回滚闭环）。

## 1. 用例总表

| # | 用例 | 场景 | 命令（沙箱参数已省略为 …/s） | 退出码 | 关键结果 |
|---|---|---|---|---|---|
| 1 | T1 | staged 文件缺失 | `apply.ps1 -Env both -Root …\T1\root -BaseDir …\T1\prod` | 1 | 命中「缺 staged 文件」；生产零写入=True；备份目录未创建 |
| 2 | T2 | staged 被篡改（哈希不符） | 同上，`…\T2\` | 1 | 命中「staged 哈希不符」，打印实际哈希 `C23F69E3…`；零写入=True |
| 3 | T3 | 现役哈希不符（第三种状态） | `apply.ps1 -Env ch1 -Root …\T3\root -BaseDir …\T3\prod` | 1 | 命中「现役改前哈希不符」`CCC8869A…`；漂移文件本身未被改动=True |
| 4 | T4 | 前置阶段现役文件被独占锁 | `apply.ps1 -Env ch1 …\T4\` | 1 | 读取异常归入错误项「现役文件无法读取（被独占/权限/磁盘异常）」，整体中止，非未捕获崩溃 |
| 5 | T4b | 写入阶段第 2 个目标被独占锁（注入副本） | `apply.ps1 -Env ch1 …\T4b\` | 2 | 第 1 目标 OK 16462B；第 2 目标备份失败 → 停；三张清单齐出 |
| 6 | T5 | 写入后哈希不符（注入副本） | `apply.ps1 -Env ch1 …\T5\` | 3 | 立即停止后续写入；「已写入并校验通过：（无）／必须回滚：tailormgr／未写入：effecttool、xinshou」 |
| 7 | T6a | 单服回滚：ch1 已部署、house 未部署、备份只含 ch1 | `rollback.ps1 -Env ch1 …\T6\ -Source …\backup_ch1_only` | 0 | ch1 三个全 PASS；回滚后哈希=登记改前 3/3 True；house 完全不参与 |
| 8 | T6b | 同上再跑 both | `rollback.ps1 -Env both …\T6\ -Source …\backup_ch1_only` | 0 | 6 个 SKIP「已是改前状态」，不判失败 |
| 9 | T7 | 第三种哈希 | `rollback.ps1 -Env ch1 …\T7\ -Source …\backup_ch1` | 1 | effecttool `REFUSED`（当前 `D2D44790…`）；两 PASS；第三种状态文件回滚后哈希未变=True |
| 10 | T8 | 备份哈希≠改前哈希（可疑备份） | `rollback.ps1 -Env ch1 …\T8\ -Source …\backup_bad` | 1 | xinshou `REFUSED 备份完整性不符`；该文件未被可疑备份覆盖=True |
| 11 | T9 | 单服已部署但备份目录为空 | `rollback.ps1 -Env ch1 …\T9\ -Source …\empty_backup` | 1 | 3 个 `NOBACKUP`；总结 `rollback: PARTIAL` |
| 12 | T10 | 登记表越界行（duanzaoshi） | `apply.ps1 -Env both …\T10\` | 4 | 「rel 超出本次范围 `Zhengzong\duanzaoshi.mint`」；零写入=True |
| 13 | T11a | 正常路径：沙箱 both 部署 | `apply.ps1 -Env both …\T11\` | 0 | 6/6 OK：16462/16462/44859/44859/151697/151697B；备份 6 文件；文案声明「文件已落盘≠功能验收」 |
| 14 | T11b | 正常路径：沙箱 both 回滚 | `rollback.ps1 -Env both …\T11\ -Source …\apply_backup_20261225_064838` | 0 | 6 个 PASS；before-ok 6/6 True |
| 15 | V1/V2 | 真实现役只读 DryRun ×6 | 见 `DRYRUN-6.md` | 0 ×6 | 生产 `01_Server\Production` 6 个目标全部「已是改前状态」→ 反证未部署 |
| 16 | SNAP | 全树哈希一致性 | `simE.ps1` | — | 5 个零写入用例 changed=0、tree_equal=True；T11 部署→回滚后全树与初始一致 |

## 2. 逐项原始输出（摘录，全文见 `test-evidence/`）

### 2.1 T1 staged 缺失 → exit 1，零写入

```
apply: FAIL 前置校验不通过，生产零写入（共 1 项）
  - 缺 staged 文件：…\T1\root\staged\ch1\Zhengzong\itemnpc\effecttool.mint
生产零写入判定：True
备份目录是否创建：False
```

全文：`test-evidence/T1_staged_missing.txt`；快照：`SNAP-T1_before.txt` / `SNAP-T1_after.txt`。

### 2.2 T2 staged 哈希不符 → exit 1，零写入

```
apply: FAIL 前置校验不通过，生产零写入（共 1 项）
  - staged 哈希不符（staged 包被改动或登记表过期）：…\staged\house\Zhengzong\xinshou.mint -> C23F69E3B0687F1FDFB572056821AC19F259D5669BCA3B77973B4349A1073CC3
生产零写入判定：True
```

这是 357A 版脚本的原始缺口 D1：旧脚本完全不看 staged，会把被篡改的 `xinshou.mint` 直接抄进 house。

### 2.3 T3 现役哈希不符 → exit 1，漂移文件不动

```
apply: FAIL 前置校验不通过，生产零写入（共 1 项）
  - 现役改前哈希不符（已被改动或已打过补丁）：…\GameServer64_ch1\data\script\Zhengzong\castlenpc\tailormgr.mint -> CCC8869A09ED5063EC6506A04EC8C27D58403C57F0AC0782372EF40A562F11EB
生产零写入判定（含漂移文件本身未被改）：True
```

### 2.4 T4 前置阶段独占锁 → exit 1，非崩溃

```
  - 现役文件无法读取（被独占/权限/磁盘异常）：…\effecttool.mint -> The process cannot access the file … because it is being used by another process.
已写入清单出现：False
未写入清单出现：False
结论标记：apply: FAIL 前置校验不通过，生产零写入（共 1 项）
```

修复点：`Get-FileHash` 抛出的 IOException 被 try/catch 收集为错误项，不再中断脚本形成未捕获异常（这正是 357D 测试中暴露并修掉的第 3 个真实缺陷）。

### 2.5 T4b 写入阶段第 2 目标被锁 → exit 2，三张清单

```
ch1    Zhengzong\castlenpc\tailormgr.mint             OK 16462B
apply: FAIL —— 备份失败：…\effecttool.mint -> …\apply_backup_20261225_064837\ch1__Zhengzong_itemnpc_effecttool.mint；The process cannot access the file…
  已写入并校验通过：
    - ch1 Zhengzong\castlenpc\tailormgr.mint
  已写入但校验失败（必须回滚）：
    （无）
  未写入：
    - ch1 Zhengzong\itemnpc\effecttool.mint
    - ch1 Zhengzong\xinshou.mint
已写入并校验通过清单出现：True
未写入清单出现：True
第1个目标已写入（=改后哈希）：True
第3个目标未被写入（=改前哈希）：True
```

注入 diff：`test-evidence/T4b_inject_diff.txt`（**只改测试副本**，交付脚本未注入）。

### 2.6 T5 写入后哈希不符 → exit 3，立即停写

```
ch1    Zhengzong\castlenpc\tailormgr.mint             FAIL 16470B
apply: FAIL —— 写入后哈希不符，立即停止后续写入：Zhengzong\castlenpc\tailormgr.mint [ch1]
  已写入并校验通过：（无）
  已写入但校验失败（必须回滚）：
    - ch1 …tailormgr.mint（现 412EF7BE… ≠ 期望 2F83F523…）
  未写入：
    - ch1 …effecttool.mint
    - ch1 …xinshou.mint
注入副本哈希：AE0ED73DED62B60E15F437120B6DC882D844F9482A021B75A2D9F3234018EDED
交付脚本 apply.ps1 哈希（未改）：311A0978…
```

关键点：写入后哈希失败被定为 **exit 3 失败路径**，不是 WARNING；注入只发生在测试副本（`T5_inject_diff.txt`）。

### 2.7 T6a 单服回滚 ch1（house 无备份）→ exit 0

```
环境范围：ch1（本次 3 个目标）
PASS     ch1 Zhengzong\castlenpc\tailormgr.mint 已恢复改前哈希
PASS     ch1 Zhengzong\itemnpc\effecttool.mint 已恢复改前哈希
PASS     ch1 Zhengzong\xinshou.mint 已恢复改前哈希
rollback: PASS（本次范围内全部回到改前状态）
… 当前=90EA7F39… 期望改前=90EA7F39… 一致=True
… 当前=0B19F77C… 期望改前=0B19F77C… 一致=True
… 当前=1827BA03… 期望改前=1827BA03… 一致=True
```

这是 D2 的正面反证：357A 版在同一场景会因 house 无备份输出 `rollback: FAIL`。

### 2.8 T6b 同场景 both → 6 个 SKIP、exit 0

```
环境范围：both（本次 6 个目标）
SKIP     ch1/house  Zhengzong\castlenpc\tailormgr.mint 已是改前状态，无需回滚
…（6 行全 SKIP）
rollback: PASS（本次范围内全部回到改前状态）
```

### 2.9 T7 第三种哈希 → REFUSED、exit 1、不覆盖

```
PASS     ch1 Zhengzong\castlenpc\tailormgr.mint 已恢复改前哈希
PASS     ch1 Zhengzong\xinshou.mint 已恢复改前哈希
REFUSED  ch1 Zhengzong\itemnpc\effecttool.mint 第三种状态，拒绝覆盖：… 当前 D2D44790…（人工调查来源后再处置）
rollback: FAIL（存在拒绝项，需人工调查；未覆盖任何第三种状态文件）
第三种状态文件回滚后哈希未变：True  hash=D2D44790…
```

### 2.10 T8 可疑备份 → REFUSED、exit 1

```
REFUSED  ch1 Zhengzong\xinshou.mint 备份完整性不符（备份哈希≠改前哈希）：…\backup_bad\ch1__Zhengzong_xinshou.mint -> FB2E019B…
rollback: FAIL（存在拒绝项，需人工调查；未覆盖任何第三种状态文件）
该文件未被可疑备份覆盖：True
```

### 2.11 T9 缺备份 → NOBACKUP/PARTIAL、exit 1

```
NOBACKUP ch1 …tailormgr.mint 来源缺备份：…\empty_backup\ch1__Zhengzong_castlenpc_tailormgr.mint（该服本次可能未部署）
NOBACKUP ch1 …effecttool.mint  …
NOBACKUP ch1 …xinshou.mint     …
rollback: PARTIAL（上述文件有改后哈希但来源缺备份，未回滚；其余已处理）
```

### 2.12 T10 登记表越界 → exit 4、零写入

```
apply: FAIL 登记表范围校验不通过（零写入）
  - 登记表非法行 [ch1] [Zhengzong\duanzaoshi.mint]：rel 超出本次范围「Zhengzong\duanzaoshi.mint」
生产零写入判定：True
```

这条同时证明「不顺带改 duanzaoshi」的范围约束由脚本硬性兜底，而不是靠人记。

### 2.13 T11a 正常部署（沙箱 both）→ exit 0

```
apply 前置校验 PASS：6 个目标（-Env both）
ch1/house  Zhengzong\castlenpc\tailormgr.mint   OK 16462B
ch1/house  Zhengzong\itemnpc\effecttool.mint    OK 44859B
ch1/house  Zhengzong\xinshou.mint               OK 151697B
备份目录：…\root\apply_backup_20261225_064838
apply: PASS（文件已落盘；功能验收需游戏内实测，不等于功能验收成功）
提示：按运维规范重启对应服务进程后生效；本脚本不启停服务。
```

### 2.14 T11b 正常回滚（沙箱 both）→ exit 0

```
PASS  ch1/house  tailormgr.mint 已恢复改前哈希
PASS  ch1/house  effecttool.mint 已恢复改前哈希
PASS  ch1/house  xinshou.mint 已恢复改前哈希
rollback: PASS（本次范围内全部回到改前状态）
before-ok ch1 house … True ×6
```

## 3. 测试中暴露并修掉的三个真实缺陷（诚实记账）

| # | 暴露用例 | 缺陷 | 修法 |
|---|---|---|---|
| 1 | 单服 apply 首跑 | 「行数=期望 3」直接拿整表 6 行去比，单服必失败 | 先按 `-Env` 过滤，再校验该服恰好 3 行且三 rel 齐全 |
| 2 | T6a 首跑 | rollback 的 `both` 也按 3 校验 | both→6、单服→3 分别校验 |
| 3 | T4 首跑 | 前置 `Get-FileHash` 在文件被独占时抛未捕获异常 | 改为 try/catch 收集为错误项，整体中止 exit 1 |

## 4. 生产零写入的总证明

- 5 个零写入用例（T1/T2/T3/T4/T10）：`TREE-HASH-EQUALITY.csv` 中 `tree_equal=True`、`changed=0`。
- 真实现役 6 次 DryRun：`rollback` 6 个目标全 `SKIP 已是改前状态`（见 `DRYRUN-6.md`）。
- 全部写入类用例（T4b/T5/T11）均在 `07_Deploy\G22-357D\_sim_*\` 沙箱内，`-BaseDir`/`-Root`/`-Source` 显式指向沙箱；沙箱目录已清理。
