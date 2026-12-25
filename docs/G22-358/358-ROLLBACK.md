# G22-358 回滚方式

脚本：`07_Deploy\G22-358\rollback.ps1 -BackupStamp <stamp> [-Commit]`（默认 DryRun）

`<stamp>` 来自 `apply.ps1` 输出，形如 `20261225_085906`。

## 一、前提条件（不满足就拒绝，绝不覆盖）

1. `03_Project_Memory\_backups\20261225_G22-358\<stamp>` 下 5 个备份文件齐全：
   `ItemDB.china.txt.publishroot.<stamp>`、`ItemDB.china.txt.clientmaster.<stamp>`、
   `files.txt.<stamp>`、`files.txt.sig.<stamp>`、`version.txt.<stamp>`
2. 两处文本当前位置必须是**改后哈希** `E2302BF5…`（说明是 apply 之后的状态）
3. `files.txt` 必须**已含**新行 `…|8593169|e2302bf5…`

任一不满足 → `[FAIL]` + 拒绝执行。**第三种哈希（既不是改前也不是改后）一律拒绝覆盖**，留人工调查，避免把别人的改动回滚掉。

## 二、执行顺序

1. 还原两处文本表 → 逐文件校验 = `5F398A57…`
2. 别名视角校验 = `5F398A57…`
3. 还原 `files.txt`、`files.txt.sig`、`version.txt` → 校验 `version.txt` = `1.5.98`
4. 用启动器公钥验证还原后的 `files.txt.sig` 对 `files.txt` 有效
5. 打印 `=== RESULT: PASS (rolled back to pre-apply state) ===`

## 三、只回滚该回滚的

- 只碰上面 5 个文件；不碰 `.pack`、不碰 `itemdb.xml`、不碰 `youyou.mint`、不碰数据库、不启停服务
- 不做"全目录还原"，不会把别人的改动一起抹掉

## 四、沙箱已演练

`_sandbox\SANDBOX-TRANSCRIPT.*.txt` 里 R0–R2、V3、T1、T1b 六项：DryRun 零写入、Commit 还原到位、
`version.txt` 回 1.5.98、验签通过、全副本树哈希与基线一致（`apply + rollback` 往返字节级还原）。

## 五、手工兜底（脚本不可用时）

1. 从 `_backups\20261225_G22-358\<stamp>` 把两个 `ItemDB.china.txt.*.<stamp>` 分别复制回：
   - `01_Server\Production\_master\updates\data\local\xml\ItemDB.china.txt`
   - `02_Client\Client\data\local\xml\ItemDB.china.txt`
2. `files.txt`、`files.txt.sig`、`version.txt` 复制回 `…\_master\Launcher\`
3. 逐项核对哈希（下表）→ 跑 `verify358.ps1` 必须显示 `STATE: PRE-358` 且 `verify=True`

| 文件 | 回滚后应有哈希 |
|---|---|
| 两处 `ItemDB.china.txt` | `5F398A575E5F28305ED7EC6D7F2D73B0D16C6DC197BAC90C6049D06444EF591F` |
| `files.txt` | `437A7C7F8C1C4BB4B93B8268876151E55E0A04D0231D043E90E1503113086854` |
| `files.txt.sig` | `B5FF304505D8F99D9AB07F1E87D897354F9151C3487165A6732ABF23C8905118` |
| `version.txt` | `3C2E526E7C5EE1799A1B0BE21DAE29EBCF8E465DADF6DE9104053C0A8CC8C657`（内容 `1.5.98`） |

> 以上 4 个哈希取自沙箱基线（与生产当前值一致，`EVIDENCE-BASELINE-STATE.txt` 可核对）。
