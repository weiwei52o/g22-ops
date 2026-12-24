# G22-316 阶段A：脚本语料盘点 + 道具/货币操作全量抽取（只读）
param(
  [string]$Root = 'D:\G22_CENTER',
  [string]$OutDir = 'D:\G22_CENTER\06_Documentation\G22-316\_work'
)
$ErrorActionPreference = 'Stop'
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
[System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)

$scriptRoots = @(
  "$Root\01_Server\Production\GameServer64_ch1\data\script",
  "$Root\01_Server\Production\GameServer64_house\data\script"
)
function Read-Mint([string]$p) {
  $b = [IO.File]::ReadAllBytes($p)
  if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { return ,@([Text.Encoding]::Unicode.GetString($b, 2, $b.Length - 2), 'UTF16LE') }
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { return ,@([Text.Encoding]::UTF8.GetString($b, 3, $b.Length - 3), 'UTF8BOM') }
  try { $s = (New-Object System.Text.UTF8Encoding($false, $true)).GetString($b); return ,@($s, 'UTF8') }
  catch { return ,@([Text.Encoding]::GetEncoding(949).GetString($b), 'CP949') }
}

$opRe = '(AddItemEx|AddItemCls|AddItem|RemoveItemEx|RemoveItemCls|RemoveItem|AddMoney|RemoveMoney|AddGold|RemoveGold|GiveItem|TakeItem)\s*\('
$ops = New-Object System.Collections.Generic.List[object]
$files = 0; $enc = @{}
foreach ($sr in $scriptRoots) {
  if (-not (Test-Path -LiteralPath $sr)) { continue }
  foreach ($f in Get-ChildItem -LiteralPath $sr -Recurse -File -Filter *.mint) {
    $files++
    $r = Read-Mint $f.FullName
    $txt = $r[0]; $e = $r[1]
    $enc[$e] = 1 + [int]$enc[$e]
    $lines = $txt -split "`n"
    for ($i = 0; $i -lt $lines.Count; $i++) {
      if ($lines[$i] -match $opRe) {
        $ops.Add([pscustomobject]@{
            文件 = $f.FullName.Replace("$Root\01_Server\Production\", '')
            行   = $i + 1
            编码 = $e
            语句 = ($lines[$i].Trim() -replace '\s+', ' ')
          })
      }
    }
  }
}
$ops | Export-Csv -LiteralPath "$OutDir\ops.csv" -NoTypeInformation -Encoding utf8
Write-Host ("mint 文件数: {0}  操作行: {1}" -f $files, $ops.Count)
Write-Host ('编码分布: ' + (($enc.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ', '))
Write-Host ('distinct 文件: ' + ($ops.文件 | Sort-Object -Unique).Count)
$byKind = $ops | ForEach-Object { if ($_.语句 -match '^(\w+)') { $matches[1] } } | Group-Object | Sort-Object Count -Descending
Write-Host '--- 操作类型分布 ---'
$byKind | ForEach-Object { "{0,-14} {1}" -f $_.Name, $_.Count }
