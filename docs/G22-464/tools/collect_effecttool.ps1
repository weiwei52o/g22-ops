# G22-464 effecttool 调用面证据（只读）
$ErrorActionPreference = 'Stop'
$prod = 'D:\G22_CENTER\01_Server\Production'
$ev   = 'D:\G22_CENTER\07_Deploy\G22-464\evidence'
$data = "$prod\GameServer64_ch1\data"

function Dec([string]$p) {
  $b = [IO.File]::ReadAllBytes($p)
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { return [Text.Encoding]::UTF8.GetString($b,3,$b.Length-3) }
  if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { return [Text.Encoding]::Unicode.GetString($b,2,$b.Length-2) }
  return [Text.Encoding]::UTF8.GetString($b)
}

$out = @()
$out += '# effecttool.mint UpdateTool 调用面与空间影响（只读）'
$out += "生成时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
$out += ''

# 1) 全库 30000011 引用
$out += '## 1. 全库 30000011 引用分布'
$files = Get-ChildItem -Path $data -Recurse -Include *.mint -File
$refs = @()
foreach ($f in $files) {
  $t = Dec $f.FullName
  $c = ([regex]::Matches($t,'30000011')).Count
  if ($c -gt 0) {
    $lines = $t -split "`n"
    $no = 0
    foreach ($l in $lines) { $no++; if ($l -match '30000011') { $refs += ("{0}:{1}: {2}" -f $f.FullName.Substring($data.Length+1), $no, ($l.Trim() -replace '\s+',' ')) } }
  }
}
$out += $refs
$out += ''

# 2) UpdateTool 定义与 OnTalk 调用点
$ef = "$data\script\Zhengzong\itemnpc\effecttool.mint"
$lines = (Dec $ef) -split "`r`n"
$out += '## 2. effecttool.mint 关键行（定义 + 调用点上下文）'
$idx = @()
for ($i=0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match 'UpdateTool|SCORE|GetItemList\(30000011|GetItemNoWithClassId\(30000011') { $idx += $i } }
$shown = @{}
foreach ($i in $idx) {
  for ($j = [Math]::Max(0,$i-3); $j -le [Math]::Min($lines.Count-1,$i+3); $j++) { $shown[$j] = $true }
}
foreach ($j in ($shown.Keys | Sort-Object)) { $out += ("{0,5}: {1}" -f ($j+1), $lines[$j]) }
$out += ''
$out += '## 3. UpdateTool 函数原文（server item 段，逐行）'
$start = -1
for ($i=0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match 'server\s+item\s+UpdateTool') { $start = $i; break } }
if ($start -ge 0) {
  $depth = 0; $seen = $false; $i = $start
  while ($i -lt $lines.Count) {
    $out += ("{0,5}: {1}" -f ($i+1), $lines[$i])
    $depth += ([regex]::Matches($lines[$i],'\{')).Count - ([regex]::Matches($lines[$i],'\}')).Count
    if ($depth -gt 0) { $seen = $true }
    if ($seen -and $depth -le 0) { break }
    $i++
  }
}
[IO.File]::WriteAllLines("$ev\EFFECTTOOL_CALLSITE.txt", $out, (New-Object Text.UTF8Encoding($false)))
$out | Select-Object -First 40 | ForEach-Object { Write-Host $_ }
