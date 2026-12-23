#requires -Version 7.0
<#
  G22-294  verify —— 只读复核正式环境当前状态
  ---------------------------------------------------------------
  用法：
    pwsh -File verify.ps1
    pwsh -File verify.ps1 -ProdRoot '<任意目录>'

  输出判定：改前 / 改后 / 未知（第三种状态）
  同时做结构与调用关系检查（XML 可解析、开关计数、锚点计数）。
#>
param(
  [string]$ProdRoot = 'D:\G22_CENTER\01_Server\Production',
  [string]$PkgRoot  = $PSScriptRoot
)
$ErrorActionPreference = 'Stop'

$csv = Join-Path $PkgRoot 'SHA256-改前改后.csv'
if (-not (Test-Path -LiteralPath $csv)) { throw "缺少清单: $csv" }
$rows = Import-Csv -LiteralPath $csv

Write-Host "==== G22-294 verify  |  ProdRoot: $ProdRoot ===="
$before = 0; $after = 0; $unknown = 0; $fail = 0; $total = 0

foreach ($r in $rows) {
  $prod = Join-Path $ProdRoot ($r.端 + '\' + $r.相对路径)
  if (-not (Test-Path -LiteralPath $prod)) { Write-Host "缺失  $($r.端) $($r.相对路径)"; $fail++; continue }
  $total++
  $cur = (Get-FileHash -LiteralPath $prod -Algorithm SHA256).Hash
  $len = (Get-Item -LiteralPath $prod).Length
  $state = if ($cur -eq $r.改前SHA256) { $before++; '改前' }
           elseif ($cur -eq $r.改后SHA256) { $after++; '改后' }
           else { $unknown++; '未知' }

  $extra = ''
  if ($r.相对路径 -like '*NPC.xml') {
    try {
      $doc = New-Object System.Xml.XmlDocument
      $doc.Load($prod)
      $node = $doc.SelectNodes("//npc[@name='_xinshou']")
      if ($node.Count -ne 1) { $extra += " _xinshou节点=$($node.Count)(异常)"; $fail++ }
      else {
        $reg = $node[0].pos.region
        $extra += " _xinshou.region=$reg"
        if ($state -eq '改后' -and $reg -ne '1')  { $extra += '(异常)'; $fail++ }
        if ($state -eq '改前' -and $reg -ne '22') { $extra += '(异常)'; $fail++ }
      }
      $extra += " 实体总数=$($doc.SelectNodes('//npc').Count)"
    } catch { $extra += " XML解析失败: $($_.Exception.Message)"; $fail++ }
  }
  else {
    $t = [IO.File]::ReadAllText($prod)
    $gate = ([regex]::Matches($t, 'int _g22welfare = 0;')).Count
    $anchor = ([regex]::Matches($t, [regex]::Escape("`tplayer.ShowTalkMessage(me, _msg);"))).Count
    $extra += " 开关=$gate 菜单锚点=$anchor"
    if ($anchor -ne 1) { $extra += '(异常)'; $fail++ }
    if ($state -eq '改后' -and $gate -ne 1) { $extra += '(异常)'; $fail++ }
    if ($state -eq '改前' -and $gate -ne 0) { $extra += '(异常)'; $fail++ }
  }

  Write-Host ("{0,-6} {1,-20} {2,-42} {3,8} B  {4}{5}" -f $state, $r.端, $r.相对路径, $len, $cur.Substring(0,16), $extra)
}

Write-Host "`n汇总：共 $total 个  改前 $before  改后 $after  未知 $unknown  结构异常 $fail"
if ($fail -gt 0 -or $unknown -gt 0) { Write-Host 'verify: FAIL'; exit 1 }
Write-Host 'verify: PASS'
exit 0
