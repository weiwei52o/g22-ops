# G22-357A｜在线复核直达索引（REVIEW-INDEX）

- 用途：让审查人**逐个直接打开** G22-357 三项 staged 修改的复核材料，不必先翻目录。
- 仓库与分支：`g22-ops` / `main`。本索引中所有链接均指向**具体文件**，不指向目录。
- 目录浏览入口（备用）：[docs/G22-357A 目录](https://github.com/weiwei52o/g22-ops/tree/main/docs/G22-357A)
- 材料状态：G22-357A 已归档、生产未部署；本轮 G22-357C 只新增本索引与三份只读代码摘录，**未改任何代码、diff、部署脚本或回滚脚本**，既有报告结论一字未动。
- 分级口径：`PASS / WARNING / BLOCK`。总判定 **无 BLOCK**；6 条 WARNING 见第 11 节。

---

## 1. G22-357A 完整复核报告

- [G22-357A_部署前专项复核报告.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/G22-357A_%E9%83%A8%E7%BD%B2%E5%89%8D%E4%B8%93%E9%A1%B9%E5%A4%8D%E6%A0%B8%E6%8A%A5%E5%91%8A.md)
  - 含：三项逐项复核（§2）、三份 diff 说明（§3）、SHA256 对照（§4）、`apply.ps1` 复核与目标清单/执行顺序（§5）、静态检查证据（§6）、风险清单（§7）、`apply.ps1` 全文（附录 A）、`rollback.ps1` 约束（附录 B）。

## 2. 三份完整 unified diff

- [diff/A_tailormgr.unified.diff](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/diff%2FA_tailormgr.unified.diff)
- [diff/B_effecttool.unified.diff](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/diff%2FB_effecttool.unified.diff)
- [diff/C_xinshou.unified.diff](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/diff%2FC_xinshou.unified.diff)

均为 `git diff --no-index -U2` 全文输出，未做行裁剪；路径归一为 `a/<rel>` / `b/<rel>`。

## 3. apply.ps1 完整脚本

- [scripts/apply.ps1.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/scripts%2Fapply.ps1.txt) —— 与 `07_Deploy\G22-357\apply.ps1` 逐字节相同的副本（38 行逻辑 + 注释，含前置校验、备份、写入、改后校验）。

## 4. rollback.ps1 完整脚本

- [scripts/rollback.ps1.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/scripts%2Frollback.ps1.txt) —— 只回滚「当前哈希 = 改后哈希」的文件，第三种哈希一律拒绝。
- 附带只读校验脚本：[scripts/verify.ps1.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/scripts%2Fverify.ps1.txt)

## 5. effecttool 修改前后完整代码 + 相关调用点

- [code/B_effecttool_code.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/code%2FB_effecttool_code.md) —— `OnTalk`（含 `UpdateTool` **唯一调用点**）与 `UpdateTool` 的改前 / 改后**完整函数体**，行号为源文件真实行号。
  - 调用点：改前 L34 单行 `if (_find < 0){_item = UpdateTool(me, player, _data, _iskorea);}`；改后 L34-40 多行 + `IsNull()/IsValid()` 早退。
  - 函数：改前 L468-495（首行 L470 `player.RemoveItemCls(30000011);` 清空整类）；改后 L474-517（`DestroyItem(_olditem)` 在 L515，位于建件 → 判空 → 写属性/SCORE → 同步 之后）。
- 对照 diff：[diff/B_effecttool.unified.diff](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/diff%2FB_effecttool.unified.diff)

## 6. tailormgr 修改前后完整代码（重点 L349、L354）

- [code/A_tailormgr_code.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/code%2FA_tailormgr_code.md) —— `OnExchange` 改前 L284-357 / 改后 L284-357 完整函数体。
  - **L349**：改前 `GetItemNoWithClassId(_needitemid1) < _usecount2` → 改后 `GetItemNoWithClassId(_needitemid2) < _usecount2`。
  - **L354**：`player.AddItemEx("id:"+ToString(_useitemid)+" count:"+ToString(_kindid), true);` 改前改后一致，**返回值仍未判空**（既有 P1-121，本轮不修）。
  - 旁证：`_useitemid=40040008`、`_needitemid1=40040006`、`_needitemid2=40040007`，itemdb 实测分别为 `huacaideyinji` / `qicaixian` / `hualidepige`，三者为不同条目。
- 对照 diff：[diff/A_tailormgr.unified.diff](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/diff%2FA_tailormgr.unified.diff)

## 7. xinshou 修改前后完整代码

- [code/C_xinshou_code.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/code%2FC_xinshou_code.md) —— `OnTalk` 改前 L25-178 / 改后 L25-185 完整函数体。
  - 重点：S2 圣杯补发段（改后 L91-107）新增 `if (_item.IsNull()){…EndTalk…return;}`；失败不写 `SCORE`（L102）、不 `InventorySynchItem`（L103），且 `return` 在 `OnTalk` 顶层，S1 引导（L109）/200805 补发（L119）/服务菜单（L125+）均不执行。
- 对照 diff：[diff/C_xinshou.unified.diff](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/diff%2FC_xinshou.unified.diff)

## 8. STATIC-CHECK.txt（静态检查原始输出）

- [STATIC-CHECK.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/STATIC-CHECK.txt) —— 现场执行 `verify.ps1` 的完整输出：staged 6 文件哈希与字节、11 项内容锚点、括号平衡（88/88、451/451、680/680）、UTF8BOM+CRLF、**生产侧 6/6 仍为改前哈希（未部署）**。

## 9. SHA256 对照清单

- [SHA256-MAP.csv](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/SHA256-MAP.csv) —— 生产现值 / 原件备份 / staged 三段哈希 + 三项一致性判定（逐 6 行）。
- [staged_sha256.csv](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/staged_sha256.csv) —— 改前/改后哈希与字节登记（6 行）。
- [originals_sha256.csv](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/originals_sha256.csv) —— 原件备份哈希登记（6 行）。

## 10. apply 目标文件清单及执行顺序

- [APPLY-SCOPE.csv](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/APPLY-SCOPE.csv) —— 6 个目标：目标全路径、源 staged 全路径、备份落点、覆盖行为、改前/改后哈希与字节。
- 执行顺序（详见报告 §5）：① 读登记表 → ② **先对全部目标做改前哈希校验，任一不符即整体中止（此时零写入）** → ③ 逐文件备份到 `apply_backup_<ts>\` 并校验备份哈希 → ④ `Copy-Item` staged → 生产 → ⑤ 逐文件校验改后哈希 → ⑥ 写 `apply_log_<ts>.csv`。
- 覆盖行为：只覆盖上述 6 个文件名；脚本内**无 `Remove-Item`、无目录清理、无服务启停、无数据库动作**。

## 11. 失败路径分析及 WARNING 风险清单

- [G22-357A_FAILURE-PATHS.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/G22-357A_FAILURE-PATHS.md) —— A-1…A-6 / B-1…B-8 / C-1…C-5 逐条控制流、旧件与新件状态、级别。
- 风险清单（主报告 §7 同步）：
  - **R1** `tailormgr` L354 发成品不判空 → 扣料不发货（既有 P1-121，本轮不修）
  - **R2** `DestroyItem(_olditem)` 返回值未判 → 失败时旧件残留（多一件，方向安全）
  - **R3** `SetString` 静默失效 → 下次对话重复置换
  - **R4** `InventorySynchItem` 失败 → 客户端显示滞后
  - **R5** `AddItemEx` 第二参数 `true` 语义未取证
  - **R6** `apply.ps1` 写入阶段无自动回滚（需 `rollback.ps1`）
  - 无 BLOCK 项

## 12. 其他复核证据

- [README.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/README.md) —— 归档目录索引与文件清单
- [SENSITIVE-CHECK.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/SENSITIVE-CHECK.txt) —— 六类敏感模式扫描（IP / 保护账号 / 凭据 / 连接串 / 邮箱 / 内网地址）0 命中
- [SYNC.md](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/SYNC.md) —— Gitea 提交号、GitHub 同步提交号、三方 HEAD 一致性与文件清单核对
- [scripts/verify.ps1.txt](https://github.com/weiwei52o/g22-ops/blob/main/docs/G22-357A/scripts%2Fverify.ps1.txt) —— 只读校验脚本全文（不碰生产）

---

## 复核建议顺序

1. 第 1 节报告 §0 结论摘要 → 第 6 / 5 / 7 节改前改后完整代码（配合第 2 节 diff）。
2. 第 11 节失败路径：判断 R1（L354）与 R2（DestroyItem 返回值）是否接受。
3. 第 10 节 + 第 3 节：确认 `apply.ps1` 只动 6 个文件、无删除无启停。
4. 第 8 节：确认生产 6 文件仍未部署。

## 边界声明

- 本索引与 `code/` 下三份摘录均为**只读材料**：代码逐字取自原件备份与 staged 文件，未改写、未重新构建 staged 包。
- 未执行 `apply.ps1` / `rollback.ps1`；未修改生产、未启停服务、未改库。
- 部署须由用户单独批准。