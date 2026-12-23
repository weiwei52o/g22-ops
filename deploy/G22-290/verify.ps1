# G22-290 verify.ps1 —— 只读校验：判断正式两端当前处于"改前"还是"改后"状态，并核对 XML 合法性
$ErrorActionPreference = 'Stop'
$dep  = 'D:\G22_CENTER\04_Repository\g22-ops\deploy\G22-290'
$prod = 'D:\G22_CENTER\01_Server\Production'
$csv  = Join-Path $dep 'SHA256-改前改后.csv'
$rows = Import-Csv -LiteralPath $csv -Encoding UTF8

$before = 0; $after = 0; $other = 0; $xmlBad = 0
foreach($r in $rows){
  $dst = Join-Path $prod "$($r.端)\data\db\GameQuest\ShadowMission\$($r.文件)"
  if(-not (Test-Path -LiteralPath $dst)){ "缺失: $dst"; $other++; continue }
  $cur = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
  if($cur -eq $r.改前SHA256){ $before++ }
  elseif($cur -eq $r.改后SHA256){ $after++ }
  else { "第三种状态: $($r.端)/$($r.文件) $cur"; $other++ }
  try { $x = New-Object System.Xml.XmlDocument; $x.Load($dst) } catch { "XML解析失败: $dst"; $xmlBad++ }
}
"总数 $($rows.Count) | 改前状态 $before | 改后状态 $after | 其他 $other | XML失败 $xmlBad"
"结论：若 改后=$($rows.Count) 则已部署；若 改前=$($rows.Count) 则未部署（G22-290 交付即此状态）"
