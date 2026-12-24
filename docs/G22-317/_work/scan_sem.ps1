param(
  [string]$Root = 'D:\G22_CENTER',
  [string]$OutDir = 'D:\G22_CENTER\06_Documentation\G22-317\_work'
)
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
[System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)

$roots = @(
  @{ n = 'CH1'; p = "$Root\01_Server\Production\GameServer64_ch1\data\script" },
  @{ n = 'HOUSE'; p = "$Root\01_Server\Production\GameServer64_house\data\script" }
)
function Read-Mint([string]$p) {
  $b = [IO.File]::ReadAllBytes($p)
  if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { return ,@([Text.Encoding]::Unicode.GetString($b, 2, $b.Length - 2), 'UTF16LE') }
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { return ,@([Text.Encoding]::UTF8.GetString($b, 3, $b.Length - 3), 'UTF8BOM') }
  try { $s = (New-Object System.Text.UTF8Encoding($false, $true)).GetString($b); return ,@($s, 'UTF8') }
  catch { return ,@([Text.Encoding]::GetEncoding(949).GetString($b), 'CP949') }
}

$tok = @('IsNull', 'IsValid', 'InventorySynchItem', 'SetExtraDesc', 'AddItemEx', 'RemoveItemCls',
  'EmptyInven', 'GetEmptySlot', 'InventoryFull', 'GetInvenSpace', 'CanAdd', 'GetFreeSlot', 'GetInvenCount', 'GetItemList')

$tokCount = @{}
$tokFiles = @{}
foreach ($t in $tok) { $tokCount[$t] = 0; $tokFiles[$t] = New-Object System.Collections.Generic.HashSet[string] }

$guard = New-Object System.Collections.Generic.List[object]
$addAssign = 0
$files = 0
foreach ($r in $roots) {
  if (-not (Test-Path -LiteralPath $r.p)) { continue }
  foreach ($f in Get-ChildItem -LiteralPath $r.p -Recurse -File -Filter *.mint) {
    $files++
    $rr = Read-Mint $f.FullName; $lines = $rr[0] -split "`n"
    $rel = $f.FullName.Replace("$Root\01_Server\Production\", '')
    for ($i = 0; $i -lt $lines.Count; $i++) {
      $ln = $lines[$i]
      foreach ($t in $tok) {
        if ($ln.Contains($t)) { $tokCount[$t]++; [void]$tokFiles[$t].Add($rel) }
      }
      # 只统计“赋值型” AddItemEx：item xxx = ...AddItemEx(
      if ($ln -match '^\s*item\s+(\w+)\s*=\s*.*AddItemEx\s*\(') {
        $addAssign++
        $var = $matches[1]
        $defended = $false; $dline = 0
        for ($k = $i + 1; $k -lt [Math]::Min($i + 9, $lines.Count); $k++) {
          if ($lines[$k] -match ("\b" + [regex]::Escape($var) + "\s*\.\s*(IsNull|IsValid)\s*\(")) { $defended = $true; $dline = $k + 1; break }
        }
        $guard.Add([pscustomobject]@{
            服   = $r.n
            文件 = $rel
            行   = $i + 1
            变量 = $var
            已判空 = $defended
            判空行 = $dline
            语句 = ($ln.Trim() -replace '\s+', ' ')
          })
      }
    }
  }
}

$guard | Export-Csv -LiteralPath "$OutDir\additemex_guard.csv" -NoTypeInformation -Encoding utf8
Write-Host ("mint 文件: {0}  赋值型 AddItemEx: {1}  其中已判空: {2}  未判空: {3}" -f $files, $addAssign, ($guard | Where-Object 已判空).Count, ($guard | Where-Object { -not $_.已判空 }).Count)
Write-Host '--- 关键词命中（行数 / 文件数） ---'
foreach ($t in $tok) { "{0,-20} {1,7} / {2,5}" -f $t, $tokCount[$t], $tokFiles[$t].Count }
