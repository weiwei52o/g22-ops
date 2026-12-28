<# G22-450 gen_history_md.ps1 #>
$ErrorActionPreference='Stop'
$D='D:\G22_CENTER\07_Deploy\G22-450'
$e=Import-Csv -LiteralPath "$D\evidence\E04_history_matrix.csv" -Encoding UTF8
function Conv([string]$s){ if($s -eq 'SAME'){'同哈希'} elseif($s -eq 'DIFF'){'不同版本'} elseif($s -eq 'ABSENT'){'无'} else {''} }
$rows=@('| 入口 | 云索引 12-23 16:01 (B) | 生产现状 (B) | 仓库 `server_root` | G22-330 退役前备份 | `pre_migration_configs` | `server_yd` 解绑前备份 | 世代结论 |','|---|---|---|---|---|---|---|---|')
foreach($r in $e){
  $cloudB=if($r.CloudSize){$r.CloudSize}else{'-'}
  $prodB=if($r.ProdBytes){$r.ProdBytes}else{'**缺失**'}
  $verdict=switch($r.Name){
    '10_频道进度监视.bat' {'G22-330 的 `git mv` 改名搬迁，非丢失'}
    default {
      if($r.S2_REPO_Same -eq 'SAME'){'仓库可作恢复源；与 S3 差异说明 330 后有更新'}
      else {'仓库旧址已迁走'}
    }
  }
  $rows += ("| `{0}` | {1} | {2} | {3} | {4} | {5} | {6} | {7} |" -f $r.Name,$cloudB,$prodB,(Conv $r.S2_REPO_Same),(Conv $r.S3_G22330BAK_Same),(Conv $r.S4_PREMIG_Same),(Conv $r.S5_YD_BACKUP_Same),$verdict)
}
$table=($rows -join "`n")

$md=@"
# G22-450｜历史清单还原与对照（HISTORY_COMPARISON）

数据源与判定口径：
- **云索引**：`syncComplete.db`（`D:\G22_E_CLOUD_BACKUP\G22-434-P1_20261227\...\syncComplete.db`，只读打开），12-23 16:01 快照，248,633 条；本表取 `Production` 根级文件条目（80 条，见 `evidence\E02_cloud_root_index_47.csv`）。
- **S2 仓库现址**：`04_Repository\g22-ops\server_root`（受 Git 管理，20 支）。
- **S3 G22-330 退役前备份**：`08_Original_Backups\G22-330_repo_server_root_before\server_root`（21 支）。
- **S4 迁移前备份**：`08_Original_Backups\pre_migration_configs`（18 支）。
- **S5 server_yd 解绑前备份**：`01_Server\Server_Backups\_backups\unlink_server_yd_20261206_2125\...\server`（16 支）。
- 判定：`同哈希` = SHA256 与生产现件完全一致；`不同版本` = 同名但内容不同（世代差异）；`无` = 该来源不含此名。

## 1. 逐项对照（21 个入口名 × 5 个来源）

$table

## 2. 结论

1. **20 支正式入口全部可复原**：生产现状 20/20 在位，且与 S2 仓库 **20/20 同哈希**；即使再发生一次清空，S2 + S3 双源可以完整回灌（S3 为 330 退役前世代，可作为"回退一代"的备选）。
2. **`10_频道进度监视.bat` 的"消失"是搬迁**：S3 有（DIFF，旧版本）、S2 现址已 `git mv` 到 `_deprecated\`、云索引仍有 200 B 记录。仓库侧 `git log --all --diff-filter=D --name-only -- "*10_频道进度监视.bat"` 返回 **0 条删除提交** —— 没有"删除"这个动作，只有"改名"。
3. **世代谱系自洽**：17 支与 S3 不同版本，恰好对应 G22-330 之后对启动链（端口探测、`_start_all` 拆分、NPC 客端 AFFINITY 调整）的多次更新；`09_`、`清空日志`、`Mabinogi_Server_Port_Rules` 三支自 330 起未改（S3 同哈希）。
4. **12-23 之前的生产根清单可完整还原**：80 条文件级条目中 67 条现存、13 条缺失，与 G22-447 `MISSING_FILES.csv` 的 13 项**逐条一致**（本任务独立重算，不是引用）。
5. **缺失不是"从未存在"**：13 项在云索引里都有明确 `path/size/syncTime`；其中 9 个 ZIP 已由 G22-449 从母本 RAR 内部按成员级恢复（`D:\G22_ARCHIVE_STAGING\G22-449\recovered`）、3 个 BAK 可在 S2/S3 找到改动前 ps1、1 支 BAT 为退役件。

## 3. 局限

- S4/S5 只覆盖"迁走前"的一小部分（18 / 16 支），不能作为全量恢复源，仅用于世代对照。
- 云索引是**同步快照**，不含 ACL、不含删除时间；"16:01 有、现在没有"只能证明时间区间，不能指名动作。
"@
[IO.File]::WriteAllText("$D\HISTORY_COMPARISON.md",$md,(New-Object System.Text.UTF8Encoding($false)))
"HISTORY_COMPARISON.md bytes=" + (Get-Item -LiteralPath "$D\HISTORY_COMPARISON.md").Length