#Requires -Version 7.0
<#
  G22-443｜台账/知识档案维护脚本审计（只读扫描，不改任何脚本）
  判定三件事：
    ① 脚本自定义函数名是否与 PowerShell 内置别名/内置 cmdlet 冲突（本次事故的直接形态）
    ② 脚本里是否存在删除动作，且删除目标可能落在受保护目录（03_Project_Memory / D:\g20s2\docs）
    ③ 脚本是否引用了受保护路径（说明它具备写台账的资格，需要纳入守卫）
#>
$ErrorActionPreference = 'Stop'
. 'D:\G22_CENTER\05_Tools\Scripts\_tools\ledger_guard.ps1'

$targets = @(
  'D:\G22_CENTER\05_Tools\Scripts\_tools',
  'D:\G22_CENTER\03_Project_Memory\自动化脚本',
  'D:\G22_CENTER\04_Repository\g22-ops\tools',
  'D:\G22_CENTER\04_Repository\g22-memory\memory\自动化脚本'
)
$extraFiles = @('D:\G22_CENTER\07_Deploy\G22-442\update_ledger.ps1')

$files = @()
foreach ($d in $targets) { if (Test-Path -LiteralPath $d) { $files += Get-ChildItem -LiteralPath $d -File -Filter *.ps1 -Recurse -ErrorAction SilentlyContinue } }
foreach ($f in $extraFiles) { if (Test-Path -LiteralPath $f) { $files += Get-Item -LiteralPath $f } }

$rows = @()
foreach ($f in $files) {
  $txt = [IO.File]::ReadAllText($f.FullName, [Text.Encoding]::UTF8)
  $funcs = @([regex]::Matches($txt, '(?m)^\s*function\s+([A-Za-z_][\w-]*)') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
  $collide = @()
  foreach ($n in $funcs) {
    $a = Get-Alias -Name $n -ErrorAction SilentlyContinue
    if ($a) { $collide += "$n→$($a.Definition)" }
  }
  # 删除动作：Remove-Item / rd / del / rm 作为命令使用（行首或 | ; 之后）
  $delLines = @()
  $ln = 0
  foreach ($line in ($txt -split "`r?`n")) {
    $ln++
    if ($line -match '^\s*(Remove-Item|rd|rm|del|erase)\b' -or $line -match '[;|]\s*(Remove-Item|rd|rm|del)\b') { $delLines += $ln }
  }
  $delOnProtected = @()
  foreach ($l in $delLines) {
    $line = ($txt -split "`r?`n")[$l - 1]
    if ($line -match '03_Project_Memory|g20s2|G20魔改知识档案|\$M\b|\$p1\b') { $delOnProtected += $l }
  }
  $touchesProtected = $txt -match '03_Project_Memory|g20s2\\docs|G20魔改知识档案'
  $usesGuard = $txt -match 'ledger_guard\.ps1'
  $verdict = if ($collide.Count -gt 0) { 'BLOCK-别名冲突' }
             elseif ($delOnProtected.Count -gt 0) { 'RISK-删除可能落到受保护目录' }
             elseif ($touchesProtected -and -not $usesGuard) { 'WATCH-写台账但未接守卫' }
             elseif ($usesGuard) { 'GUARDED' }
             else { 'OK-不涉及台账' }
  $rows += [pscustomobject]@{
    脚本 = $f.Name
    路径 = $f.FullName
    字节 = $f.Length
    自定义函数 = ($funcs -join ',')
    别名冲突 = ($collide -join ';')
    删除命令行数 = $delLines.Count
    删除命中受保护上下文 = ($delOnProtected -join ',')
    引用受保护路径 = $touchesProtected
    已接守卫 = $usesGuard
    判定 = $verdict
  }
}

$out = 'D:\G22_CENTER\07_Deploy\G22-443\G22-443_别名与删除审计.csv'
$rows | Sort-Object 判定, 脚本 | Export-Csv -LiteralPath $out -NoTypeInformation -Encoding UTF8

"扫描脚本：$($rows.Count) 个"
"BLOCK（别名冲突）：$(($rows | Where-Object 判定 -like 'BLOCK*').Count)"
"RISK（删除可能命中受保护）：$(($rows | Where-Object 判定 -like 'RISK*').Count)"
"WATCH（写台账未接守卫）：$(($rows | Where-Object 判定 -like 'WATCH*').Count)"
"GUARDED：$(($rows | Where-Object 判定 -eq 'GUARDED').Count)"
""
"--- BLOCK / RISK 明细 ---"
$rows | Where-Object { $_.判定 -like 'BLOCK*' -or $_.判定 -like 'RISK*' } | ForEach-Object {
  "  [$($_.判定)] $($_.路径)  函数=$($_.自定义函数)  冲突=$($_.别名冲突)  删除行=$($_.删除命中受保护上下文)"
}
""
"--- WATCH 明细（需接管守卫）---"
$rows | Where-Object { $_.判定 -like 'WATCH*' } | ForEach-Object { "  $($_.路径)" }
"CSV: $out"
