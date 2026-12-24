# G22-322 verify：落盘后校验（服务端四文件 + 客户端名称表 + 发布链）
param([string]$Root = 'D:\G22_CENTER')
$ErrorActionPreference = 'Stop'
$dep = "$Root\07_Deploy\G22-322"
$man = Import-Csv "$dep\MANIFEST.csv" -Encoding UTF8
$fail = 0

Write-Host '== 服务端四文件 == 改后SHA256 =='
foreach ($r in $man) {
  $h = (Get-FileHash -LiteralPath $r.部署目标 -Algorithm SHA256).Hash
  if ($h -ne $r.改后SHA256) { $fail++; Write-Host "  FAIL $($r.服)/$($r.文件) $h" } else { Write-Host "  OK   $($r.服)/$($r.文件) $($h.Substring(0,12))" }
}
Write-Host '== XML 可解析（四文件均为 UTF-16LE+BOM） =='
foreach ($r in $man) {
  try { $t = Get-Content -LiteralPath $r.部署目标 -Raw -Encoding Unicode; [xml]$null = $t; Write-Host "  OK   $($r.服)/$($r.文件)" }
  catch { $fail++; Write-Host "  FAIL $($r.服)/$($r.文件) XML 解析失败: $($_.Exception.Message)" }
}
Write-Host '== 关键字段 =='
$npci = Get-Content -LiteralPath $man[0].部署目标 -Raw -Encoding Unicode
if ($npci -match 'ID="7303"[^>]*LocalName="_LT\[xml\.npcinfo\.469\]"[^>]*DisplayNameType="name_only"') { Write-Host '  OK   7303 LocalName=_LT[xml.npcinfo.469] / name_only' } else { $fail++; Write-Host '  FAIL 7303 行不符合预期' }
$npc = Get-Content -LiteralPath $man[1].部署目标 -Raw -Encoding Unicode
$i = $npc.IndexOf('name="_xinshou"')
$seg = if ($i -ge 0) { $npc.Substring($i, [Math]::Min(600, $npc.Length - $i)) } else { '' }
if ($i -ge 0 -and $seg -match 'race="10002"') { Write-Host '  OK   _xinshou race=10002（成年男性体型）' } else { $fail++; Write-Host '  FAIL _xinshou race 未生效' }
if ($seg -match 'hair id="4021"') { Write-Host '  OK   _xinshou hair=4021 / 骑士团装备条目存在' } else { Write-Host '  WARN _xinshou 头发段未匹配预期' }
Write-Host '== 客户端 =='
& py "$dep\client_patch.py" verify
if ($LASTEXITCODE -ne 0) { $fail++ }
Write-Host '== 清单与签名 =='
foreach ($m in @("$Root\01_Server\Production\_master\Launcher\files.txt", "$Root\01_Server\Production\wwwroot\web\Launcher\files.txt")) {
  $sig = $m + '.sig'
  if (!(Test-Path $sig)) { $fail++; Write-Host "  FAIL 缺签名: $sig" }
  else { Write-Host ("  OK   {0}  sig {1}B" -f $m, (Get-Item $sig).Length) }
}
Write-Host ("VERIFY {0}" -f ($(if ($fail -eq 0) { 'PASS' } else { "FAIL($fail)" })))
exit $(if ($fail -eq 0) { 0 } else { 1 })
