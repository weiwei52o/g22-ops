# G22-293 verify.ps1 —— 只读校验：木桩 2 本当前处于"改前"还是"改后"，并核 XML 合法性与 header 语义
param([string]$ProdRoot = 'D:\G22_CENTER\01_Server\Production')
$ErrorActionPreference = 'Stop'
$dep  = 'D:\G22_CENTER\04_Repository\g22-ops\deploy\G22-293'
$prod = $ProdRoot
$csv  = Join-Path $dep 'SHA256-改前改后.csv'
$rows = Import-Csv -LiteralPath $csv -Encoding UTF8

$before = 0; $after = 0; $other = 0; $xmlBad = 0
foreach($r in $rows){
  $dst = Join-Path $prod "$($r.端)\data\db\GameQuest\ShadowMission\$($r.文件)"
  if(-not (Test-Path -LiteralPath $dst)){ "缺失: $dst"; $other++; continue }
  $cur = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
  $state = ''
  if($cur -eq $r.改前SHA256){ $before++; $state = '改前' }
  elseif($cur -eq $r.改后SHA256){ $after++; $state = '改后' }
  else { $other++; $state = '第三种' }
  try { $x = New-Object System.Xml.XmlDocument; $x.Load($dst) } catch { "XML解析失败: $dst"; $xmlBad++ }
  $txt = [IO.File]::ReadAllText($dst)
  $act = if($txt -match 'activeness="([^"]*)"'){ $matches[1] } else { '?' }
  $nm  = if($txt -match '<header name="([^"]*)"'){ $matches[1] } else { '?' }
  "  $($r.端)/$($r.文件) => $state | activeness=$act | name=$nm"
}
"总数 $($rows.Count) | 改前 $before | 改后 $after | 其他 $other | XML失败 $xmlBad"
"结论：改后=$($rows.Count) 即已部署；改前=$($rows.Count) 即未部署（G22-293 交付即此状态）"
