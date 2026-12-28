# G22-452 通用：重建某任务交付目录的 SHA256SUMS.txt
# 覆盖范围：根下 *.md/*.csv/*.txt（不含 CHECK.log 与 SHA256SUMS.txt）、evidence\*、scripts\*、work\*（可选）
# 说明：CHECK.log 随双检追加增长、SHA256SUMS 自身不能自指，均排除并显式写明
param(
  [Parameter(Mandatory=$true)][string]$TaskDir,
  [string]$Note = '',
  [switch]$IncludeWork
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath $TaskDir).Path
$sumPath = Join-Path $root 'SHA256SUMS.txt'

$items = New-Object System.Collections.Generic.List[string]
Get-ChildItem -LiteralPath $root -File | Where-Object { $_.Extension -in '.md','.csv','.txt' -and $_.Name -notin @('CHECK.log','SHA256SUMS.txt') } | ForEach-Object { $items.Add($_.FullName) }
foreach($sub in @('evidence','scripts')){
  $d = Join-Path $root $sub
  if(Test-Path -LiteralPath $d){ Get-ChildItem -LiteralPath $d -File | ForEach-Object { $items.Add($_.FullName) } }
}
if($IncludeWork){
  $d = Join-Path $root 'work'
  if(Test-Path -LiteralPath $d){ Get-ChildItem -LiteralPath $d -Recurse -File | ForEach-Object { $items.Add($_.FullName) } }
}

$lines = New-Object System.Collections.Generic.List[string]
$head = '# ' + (Split-Path $root -Leaf) + ' SHA256SUMS（排除 CHECK.log 与 SHA256SUMS.txt）'
$lines.Add($head)
if($Note){ $lines.Add('# 说明：' + $Note) }
$lines.Add('# 生成时间：' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
foreach($p in $items){
  $h = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
  $rel = $p.Substring($root.Length).TrimStart('\')
  $lines.Add($h + '  ' + $rel)
}
Set-Content -LiteralPath $sumPath -Value $lines -Encoding UTF8
"$sumPath : " + ($items.Count) + " 条"
