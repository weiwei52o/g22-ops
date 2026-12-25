# G22-381(新)：把已验证的应用池断言修正回灌原始 apply_379.ps1
# 只改这一段断言；原件先做字节备份并登记哈希。
$ErrorActionPreference = 'Stop'
$src = '<DEPLOY-ROOT>\G22-379\apply_379.ps1'
$out = '<DEPLOY-ROOT>\G22-381R'
$bakDir = Join-Path $out 'backup'
New-Item -ItemType Directory -Path $bakDir -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $out 'EVIDENCE') -Force | Out-Null

$h0 = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
$l0 = (Get-Item -LiteralPath $src).Length
$bak = Join-Path $bakDir ('apply_379.ps1.ORIG_' + $h0.Substring(0, 8))
Copy-Item -LiteralPath $src -Destination $bak -Force
$hb = (Get-FileHash -LiteralPath $bak -Algorithm SHA256).Hash
if ($hb -ne $h0) { throw '备份哈希与原件不一致，停止' }

$t = [IO.File]::ReadAllText($src, [Text.Encoding]::UTF8)

$old = @'
  $appcmd = Join-Path $env:windir 'system32\inetsrv\appcmd.exe'
  if (Test-Path -LiteralPath $appcmd) {
    $sp = & $appcmd list site "mabinogi-web" /text:applicationDefaults.applicationPool 2>&1
    $sp = ("$sp").Trim()
    Chk ($sp -eq $AppPool) "站点 mabinogi-web 的应用池 = $AppPool（实际 '$sp'）"
  } else { $rows.Add('  WARN 未找到 appcmd，应用池核对交由人工完成') }
'@

$new = @'
  $appcmd = Join-Path $env:windir 'system32\inetsrv\appcmd.exe'
  if (Test-Path -LiteralPath $appcmd) {
    # G22-381 回灌（源自 G22-382 验证过的副本）：原写法取站点级 applicationDefaults.applicationPool，
    # 该节点在 IIS 中不存在、恒为空，导致断言必然 FAIL 并阻断部署。改为查站点根应用节点，
    # 并用 applicationHost.config 直读值作第二重印证；站点级空值降级为 INFO 记录。
    $spSite = ("$(& $appcmd list site "mabinogi-web" /text:applicationDefaults.applicationPool 2>&1)").Trim()
    $sp = ("$(& $appcmd list app "mabinogi-web/" /text:applicationPool 2>&1)").Trim()
    $rows.Add("  INFO 站点级 applicationDefaults.applicationPool='" + $spSite + "'（IIS 无此节点，恒为空）")
    Chk ($sp -eq $AppPool) ("站点根应用 mabinogi-web/ 的应用池 = " + $AppPool + "（实际 '" + $sp + "'）")
    $cfgPath = Join-Path $env:windir 'system32\inetsrv\config\applicationHost.config'
    $cfgTxt = [IO.File]::ReadAllText($cfgPath)
    $m = [regex]::Match($cfgTxt, 'name="mabinogi-web"[^>]*>\s*<application path="/" applicationPool="([^"]+)"')
    Chk ($m.Groups[1].Value -eq $AppPool) ("applicationHost.config 站点根 applicationPool = '" + $m.Groups[1].Value + "'")
  } else { $rows.Add('  WARN 未找到 appcmd，应用池核对交由人工完成') }
'@

if (-not $t.Contains($old)) { throw '未找到待替换片段（apply_379.ps1 可能已被改过），停止' }
if ($t.Contains('applicationHost.config 站点根 applicationPool')) { throw '已回灌过，停止' }
$t2 = $t.Replace($old, $new)
[IO.File]::WriteAllText($src, $t2, (New-Object Text.UTF8Encoding($false)))

$h1 = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
$l1 = (Get-Item -LiteralPath $src).Length
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('G22-381 应用池断言回灌记录  时间=' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$rows.Add('目标文件：' + $src)
$rows.Add('回灌前：' + $h0 + '  ' + $l0 + ' B')
$rows.Add('回灌后：' + $h1 + '  ' + $l1 + ' B')
$rows.Add('原件备份：' + $bak + '  ' + $hb + '（与回灌前逐字节一致）')
$rows.Add('参照副本：<DEPLOY-ROOT>\G22-382\apply_379_fix382.ps1  ' + (Get-FileHash -LiteralPath '<DEPLOY-ROOT>\G22-382\apply_379_fix382.ps1' -Algorithm SHA256).Hash)
$rows.Add('')
$rows.Add('---- 替换掉的原文 ----')
($old -split "`n") | ForEach-Object { $rows.Add('- ' + $_.TrimEnd()) }
$rows.Add('')
$rows.Add('---- 写入的新文 ----')
($new -split "`n") | ForEach-Object { $rows.Add('+ ' + $_.TrimEnd()) }
$rows.Add('')
$rows.Add('---- 全文行数 ----')
$rows.Add('前 ' + (($t -split "`n").Count) + ' 行 → 后 ' + (($t2 -split "`n").Count) + ' 行（差异仅上述片段）')
$txt = $rows -join "`r`n"
$txt | Set-Content -LiteralPath (Join-Path $out 'DIFF_BACKFILL.txt') -Encoding utf8
$txt | Set-Content -LiteralPath (Join-Path $out 'EVIDENCE\01-backfill-diff.txt') -Encoding utf8
$txt | Select-Object -First 5
