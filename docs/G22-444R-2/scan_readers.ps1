#Requires -Version 7.0
<# G22-444R-2 · 读者入口静态盘点（只读；文件级分类 + 命中行明细） #>
$ErrorActionPreference = 'Stop'
$outDir = 'D:\G22_CENTER\07_Deploy\G22-444R-2\evidence'
$roots = @(
  'D:\G22_CENTER\05_Tools\Scripts\_tools',
  'D:\G22_CENTER\05_Tools\Scripts',
  'C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts'
)
$memTok = '03_Project_Memory|events\.jsonl|_registry|id_reservations|txn_journal|知识档案|当前项目状态|03_修改变更记录|ledger|_guardtmp'
$readPat = 'Get-Content|ReadAllText|ReadAllBytes|StreamReader|Import-Csv|Get-FileHash|Test-Path|Get-Item|Add-Content|AppendAllText|Set-Content|WriteAllText|Move-Item|Copy-Item'
$fileRows = @(); $lineRows = @(); $seen = @{}
foreach ($r in $roots) {
  if (-not (Test-Path -LiteralPath $r)) { continue }
  foreach ($f in @(Get-ChildItem -LiteralPath $r -Recurse -File -Filter '*.ps1' -ErrorAction SilentlyContinue)) {
    if ($seen.ContainsKey($f.FullName)) { continue }
    $seen[$f.FullName] = $true
    $lines = @(Get-Content -LiteralPath $f.FullName -Encoding UTF8 -ErrorAction SilentlyContinue)
    $all = ($lines -join "`n")
    if ($all -notmatch $memTok) { continue }
    $guarded = ($all -match 'Read-GuardText3|function Read-GuardText')
    $readCalls = 0; $writeCalls = 0; $hits = @()
    for ($i = 0; $i -lt $lines.Count; $i++) {
      $ln = $lines[$i]
      if ($ln -match '^\s*#') { continue }
      if ($ln -notmatch $readPat) { continue }
      $isWrite = ($ln -match 'Add-Content|AppendAllText|Set-Content|WriteAllText|Move-Item|Copy-Item|Remove-Item')
      if ($isWrite) { $writeCalls++ } else { $readCalls++ }
      if ($ln -match $memTok -or $ln -match 'Get-Content|ReadAllText|ReadAllBytes|StreamReader|Add-Content|AppendAllText|WriteAllText') {
        if ($hits.Count -lt 6) { $hits += ($i + 1) }
        $lineRows += [pscustomobject]@{ Script = $f.FullName; Line = ($i + 1); IsWrite = $isWrite; Code = ($ln.Trim()) }
      }
    }
    $cls = '不能判断'; $why = ''
    if ($guarded) { $cls = '可保留'; $why = '文件内提供/使用 Read-GuardText3 守卫读取' }
    elseif ($writeCalls -gt 0) { $cls = '必须迁移'; $why = "存在直接写入正式台账/事件/登记（写调用 $writeCalls 处），需改走 txn_lib/write 通道" }
    elseif ($readCalls -gt 0) { $cls = '必须迁移'; $why = "直接按固定路径读取正式台账/事件（读调用 $readCalls 处），绕过 Read-GuardText3" }
    else { $cls = '不能判断'; $why = '仅出现路径常量，未见实际读写调用' }
    $fileRows += [pscustomobject]@{
      Script = $f.FullName; Bytes = $f.Length; Class = $cls; Reason = $why
      Guarded = $guarded; ReadCalls = $readCalls; WriteCalls = $writeCalls; Hits = ($hits -join '/')
    }
  }
}
[IO.File]::WriteAllText((Join-Path $outDir 'readers_inventory.csv'), (($fileRows | ConvertTo-Csv -NoTypeInformation) -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
[IO.File]::WriteAllText((Join-Path $outDir 'readers_inventory_lines.csv'), (($lineRows | ConvertTo-Csv -NoTypeInformation) -join "`r`n") + "`r`n", (New-Object Text.UTF8Encoding($false)))
"READERS-FILES=$($fileRows.Count) LINES=$($lineRows.Count)"
foreach ($g in @($fileRows | Group-Object Class)) { "  $($g.Name)=$($g.Count)" }
foreach ($row in $fileRows) { "  [$($row.Class)] $(Split-Path -Leaf $row.Script) read=$($row.ReadCalls) write=$($row.WriteCalls)" }
exit 0
