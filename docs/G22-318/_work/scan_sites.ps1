# G22-318 审计：逐点特征提取 v2（修正函数体边界与编码）
$ErrorActionPreference = 'Stop'
$root = 'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\script'
$in   = 'D:\G22_CENTER\06_Documentation\G22-317\_work\takefirst.csv'
$outDir = 'D:\G22_CENTER\06_Documentation\G22-318\_work'
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$out  = Join-Path $outDir 'sites.csv'

function Get-MintLines([string]$p) {
  $bytes = [IO.File]::ReadAllBytes($p)
  $txt = if ($bytes.Length -ge 2 -and $bytes[0] -eq 0xFF -and $bytes[1] -eq 0xFE) {
    [Text.Encoding]::Unicode.GetString($bytes, 2, $bytes.Length - 2)
  } elseif ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
    [Text.Encoding]::UTF8.GetString($bytes, 3, $bytes.Length - 3)
  } else {
    [Text.Encoding]::UTF8.GetString($bytes)
  }
  return $txt -split "`r`n|`n"
}

$rows = @(Import-Csv -LiteralPath $in | Where-Object { $_.类别 -like 'T1*' })
$i = 0
$res = New-Object System.Collections.Generic.List[object]
foreach ($r in $rows) {
  $i++
  $rel = $r.文件
  $p = Join-Path $root $rel
  if (-not (Test-Path -LiteralPath $p)) { Write-Host "缺失 $rel"; continue }
  $L = @(Get-MintLines $p)
  $fs = [int]$r.函数起始行; if ($fs -lt 1) { $fs = 1 }
  $fe = $L.Count
  for ($k = $fs; $k -lt $L.Count; $k++) { if ($L[$k] -match '^\}') { $fe = $k + 1; break } }
  if ($fe -le $fs) { $fe = [Math]::Min($L.Count, $fs + 80) }
  $body = @($L[($fs-1)..($fe-1)])
  $bodyTxt = ($body -join "`n")

  $cut = [int]$r.扣减行
  $cutLine = if ($cut -ge 1 -and $cut -le $L.Count) { $L[$cut-1] } else { $r.扣减语句 }
  $host_ = ''
  if ($cutLine -match '([A-Za-z_][A-Za-z0-9_\.]*)\s*\.\s*(RemoveItemCls|RemoveItemInven|DestroyItem)') { $host_ = $Matches[1] }

  $apis = @(); foreach ($a in 'AddItemEx','AddItemWithEffect','AddItem','GiveItem','CreateItem') { if ($bodyTxt -match [regex]::Escape($a)) { $apis += $a } }
  $guard = @(); foreach ($g in 'IsNull','IsValid','GetItemCount','GetItemList','EmptyInven','GetEmptySlot') { if ($bodyTxt -match [regex]::Escape($g)) { $guard += $g } }
  $ids = [regex]::Matches($bodyTxt, '\b(\d{7,8})\b') | ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique
  $fn = $r.函数
  $bodyLines = $fe - $fs + 1

  $res.Add([pscustomobject]@{
    序号 = $i; 文件 = $rel; 函数 = $fn; 函数行 = "$fs-$fe"; 函数行数 = $bodyLines
    扣减行 = $cut; 扣减宿主 = $host_; 扣减语句 = ($cutLine.Trim())
    发奖行 = $r.发奖行; 发奖API = ($apis -join '/'); 判空或预检 = ($guard -join '/')
    涉及ID = ($ids -join ' '); 单参清空 = $r.单参清空
  })
}
$res | Export-Csv -LiteralPath $out -NoTypeInformation -Encoding utf8
Write-Host "已输出 $($res.Count) 条"
"--- 宿主 ---"
$res | Group-Object 扣减宿主 | Sort-Object Count -Descending | Select-Object Count,Name | Format-Table -AutoSize
"--- 有判空/预检 / 无 ---"
($res | Where-Object { $_.'判空或预检' -ne '' }).Count
($res | Where-Object { $_.'判空或预检' -eq '' }).Count
"--- 发奖API 组合 ---"
$res | Group-Object 发奖API | Sort-Object Count -Descending | Select-Object Count,Name | Format-Table -AutoSize
