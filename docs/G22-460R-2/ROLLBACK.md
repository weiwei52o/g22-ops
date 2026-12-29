# G22-460R-2 回滚说明

## 一、本任务是否有生产回滚操作

无。本轮为只读调查与离线脚本/证据补正，生产文件零写入、服务器零启停，不存在需要回滚的生产变更。

## 二、生产只读基线（复核用，P 编号段 P-11 至 P-19）

| 编号 | 路径 | SHA256 |
| --- | --- | --- |
| P-11 | `01_Server\Production\GameServer64_ch1\data\db\itemdb.xml` | 94B0E7FC…B5F58C021 |
| P-12 | `…\data\db\NPC.xml` | 456B33A6…F796B5EE |
| P-13 | `…\data\db\NPCScriptLink_KOR.xml` | 771C96F1…D65C444 |
| P-14 | `…\data\script\Zhengzong\enternpc\youyou.mint` | 91377D44…0B8962FEF |
| P-15 | `…\data\script\Zhengzong\shangdian.mint` | 7F5E94AE…C7127DBB |
| P-16 | `02_Client\Client\data\local\xml\ItemDB.china.txt` | 7446FC66…D089BE926 |
| P-17 | `LoginServer64\data_2025原版\script\Zhengzong\shangdian.mint` | BE8664E4…C0FFFF528B |
| P-18 | `…\GameServer64_ch1\StandardD64.dll` | FBE931A1…DE4BDB7C035 |
| P-19 | `02_Client\Client\Client.exe` | 188BFB0C…006824507F4ED70 |

完整哈希由 `CHECK.log` 的 SECTION 6 逐项打印（本次 9 项全部一致）。若日后需要确认"本轮确实没动生产"，重跑 `scripts\check.ps1` 即可复现。

## 三、若发现误写入（本轮未发生）

立即停止，不自行恢复生产，保留现场：记录发生时间、涉及文件当前哈希、变更前后大小，写入 `logs\`，等待幽幽批准后再按 P 基线处理。禁止用本目录脚本回写生产——本目录内没有任何写入生产路径的脚本。

## 四、调查产物清理方式

本任务全部产物集中在 `D:\G22_CENTER\07_Deploy\G22-460R-2\`：

- 可删除项：`logs\smoke_check.log`、`tests\tmp\`（运行时生成的负向控制临时文件）。
- 应保留项：`evidence\`、`scripts\`、`tests\samples\`、`EVIDENCE_MANIFEST.csv`、`SHA256SUMS.txt`、`CHECK.log`、三份文档（复核依据，删了就无法追溯）。
- 整体清理：确认复核结束且已归档到 `docs\G22-460R-2\` 后，可整目录删除本地副本；仓库内的 `docs\G22-460R-2\` 提交与 `g22-460r2-final` tag 不受影响。

## 五、Git 层面的可回退性

本轮只新增提交与 tag，不改写历史、不移动既有 tag。如需撤销，只能以新提交回退内容，禁止 `--force`、`amend`、`rebase`、`reset`；`g22-460-final`、`g22-460r1-final`、`g22-459-final` 三个既有 tag 保持原位。
