# G22-357D 全树哈希证据：零写入判定与 T11 部署/回滚闭环

取证脚本：`07_Deploy\G22-357D\simE.ps1`（本轮新增，只在沙箱内运行）。
方法：对**沙箱生产副本整棵树**（`Get-ChildItem -Recurse -File` 排序后逐文件 SHA256，格式 `相对路径|SHA256`）在用例前后各取一次快照，逐行比对；任何增、删、改都算变化。

## 1. 零写入类用例：树完全没变

| 用例 | 场景 | 退出码 | 树一致 | 变化文件数 |
|---|---|---|---|---|
| T1 | staged 缺失 | 1 | True | 0 |
| T2 | staged 哈希不符 | 1 | True | 0 |
| T3 | 现役哈希不符 | 1 | True | 0 |
| T4 | 前置阶段独占锁 | 1 | True | 0 |
| T10 | 登记表越界行 | 4 | True | 0 |

原始：`test-evidence/TREE-HASH-EQUALITY.csv`、`SNAP-{T1,T2,T3,T4,T10}_{before,after}.txt`、`SNAP-*_output.txt`。

说明：T1/T2/T10 是「前置校验不通过必须零写入」，T3 是「漂移文件本身也不能被顺手改掉」，T4 是「读取异常不能导致半个文件被改写」。四类都与树哈希一致，说明「整体中止、零写入」不是文案承诺而是事实。

## 2. T11：both 部署 → both 回滚，回到原树

```
T11  deploy+rollback  -Env both → -Env both  exit=0/0  tree_equal=True  changed=0
```

三个快照：`SNAP-T11_0_before.txt`（初始）、`SNAP-T11_1_after_apply.txt`（部署后）、`SNAP-T11_2_after_rollback.txt`（回滚后）。
`SNAP-T11_0_before.txt` 与 `SNAP-T11_2_after_rollback.txt` 逐行相同 → 部署再回滚不留残留。

### 2.1 六个目标文件的哈希轨迹（`test-evidence/T11_FILE-TRACE.csv`）

| env | rel | t0 改前 | t1 部署后 | t2 回滚后 |
|---|---|---|---|---|
| ch1 | `Zhengzong\castlenpc\tailormgr.mint` | before | after | before |
| house | `Zhengzong\castlenpc\tailormgr.mint` | before | after | before |
| ch1 | `Zhengzong\itemnpc\effecttool.mint` | before | after | before |
| house | `Zhengzong\itemnpc\effecttool.mint` | before | after | before |
| ch1 | `Zhengzong\xinshou.mint` | before | after | before |
| house | `Zhengzong\xinshou.mint` | before | after | before |

`before` = 与登记表 `before_sha` 完全相等；`after` = 与 `after_sha` 完全相等；`OTHER` = 第三种状态（本表 0 个）。

## 3. 与旧证据的关系

357D 首轮 22 份 `test-evidence/*.txt` 记录的是「命令 + 退出码 + 关键输出 + 判定行」，本轮新增的 `SNAP-*` 与两张 CSV 补的是**哈希层面**的可验证事实。两者互不冲突，同目录并存；`TEST-EVIDENCE-INDEX.md` 已收录新增文件。

## 4. 边界声明

- 全部写入都在 `D:\G22_CENTER\07_Deploy\G22-357D\_simE_<HHmmss>\` 沙箱内；真实生产 `01_Server\Production` 本轮只被读取。
- 沙箱目录取证后已清理，可用 `simE.ps1` 原样复跑；复跑会重建同名证据文件（内容随沙箱路径变化，判定结论不变）。
