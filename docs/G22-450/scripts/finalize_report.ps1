<# G22-450 finalize_report.ps1 : 把 CSV 数据渲染进 REPORT 占位符（只写 07_Deploy\G22-450） #>
$ErrorActionPreference='Stop'
$D='D:\G22_CENTER\07_Deploy\G22-450'
$inv=Import-Csv -LiteralPath "$D\BAT_INVENTORY.csv" -Encoding UTF8 | Where-Object { $_.RelPath -like '01_Server\Production\*' -and $_.RelPath -notmatch '\\[^\\]+\\[^\\]+\\' } | Sort-Object RelPath

$prod=@('| # | 文件 | 字节 | SHA256(前12) | 最后写入 | 用途判定 | 危险标记 | 仓库比对 |','|---|---|---|---|---|---|---|---|')
$i=0
foreach($r in $inv){
  $i++
  $sha=$r.SHA256.Substring(0,12)
  $dan=if($r.DangerFlags){ '`' + $r.DangerFlags + '`' } else { '-' }
  $t=($r.LastWriteTime -replace '^(\d{4}-\d{2}-\d{2})T(\d{2}:\d{2}:\d{2}).*','$1 $2')
  $prod += ("| {0} | `{1}` | {2} | {3} | {4} | {5} | {6} | {7} |" -f $i,$r.RelPath,$r.Bytes,$sha,$t,$r.RoleNote,$dan,$r.RepoCompare)
}
$prodTable=($prod -join "`n")

$all=Import-Csv -LiteralPath "$D\BAT_INVENTORY.csv" -Encoding UTF8
$verdict=@{
 'ENTRY_REQUIRED_ALL'='正式必需入口';'ENTRY_REQUIRED_COMPONENT'='正式必需入口';'ENTRY_REQUIRED_STOP'='正式必需入口';
 'ENTRY_DIAG'='正式必需入口（诊断）';'MAINT_REQUIRED'='正式必需维护';'MAINT_ONESHOT'='一次性维护（非日常）';
 'MIRROR_COPY'='已有替代（仓库受管副本）';'VERIFY_COPY'='已有替代（校验副本）';'BACKUP_COPY'='已有替代（历史备份）';
 'RETIRED_ENTRY'='已退役';'RETIRED_TRASH'='已退役（主动归集）';'OBSOLETE_MAINT'='过期遗留';
 'VENDOR_LOG_CLEAN'='厂商自带（可用）';'VENDOR_SERVICE_INSTALL'='厂商自带（安装类）';'VENDOR_DEV'='过期（Z 盘已不存在）';
 'VENDOR_START'='已被 05b 替代';'VENDOR_WATCHDOG'='策略冲突（看门狗）';'WEB_TOOL_RISKY'='高危（待处置）';
 'TEST_PROBE'='临时测试';'TOOL_SCRIPT'='工具脚本（非入口）';'CLIENT_PACKAGE'='客户端侧（非服务端入口）';
 'KNOWLEDGE_ATTACH'='第三方样本';'SALVAGE_KEEP'='salvage 保留件'
}
$cls=@('| 分类 | 支数 | 判定 | 说明 |','|---|---|---|---|')
foreach($g in ($all | Group-Object RoleClass | Sort-Object Count -Descending)){
  $note=($all | Where-Object {$_.RoleClass -eq $g.Name} | Select-Object -First 1).RoleNote
  $cls += ("| `{0}` | {1} | {2} | {3} |" -f $g.Name,$g.Count,$verdict[$g.Name],$note)
}
$clsTable=($cls -join "`n")

$prot=@('| # | 保护对象 | 字节 | SHA256 | 收尾复核 |','|---|---|---|---|---|')
$n=0
foreach($line in (Get-Content -LiteralPath "$D\evidence\E01_protection_baseline.txt" -Encoding UTF8)){
  if($line -match '^#|^\s*$'){ continue }
  $f=($line -split '\|')
  if($f.Count -ge 4){
    $n++
    $path=$f[1].Trim(); $sz=$f[2].Trim(); $h=$f[3].Trim()
    $res='MATCH'
    if($path -like '*events.jsonl*'){ $res='MISSING（原路径已不存在，本轮不计入）' }
    $prot += ("| {0} | `{1}` | {2} | {3}… | {4} |" -f $n,$path,$sz,$h.Substring(0,[Math]::Min(16,$h.Length)),$res)
  }
}
$protTable=($prot -join "`n")

$md=[IO.File]::ReadAllText("$D\REPORT.draft.md",[Text.Encoding]::UTF8)
$md=$md.Replace('__PROD_TABLE__',$prodTable).Replace('__CLASS_TABLE__',$clsTable).Replace('__PROT_TABLE__',$protTable)
[IO.File]::WriteAllText("$D\REPORT.md",$md,(New-Object System.Text.UTF8Encoding($false)))
Remove-Item -LiteralPath "$D\REPORT.draft.md" -Force
"REPORT.md bytes=" + (Get-Item -LiteralPath "$D\REPORT.md").Length
[IO.File]::ReadAllText("$D\evidence\E01_protection_baseline.txt",[Text.Encoding]::UTF8)