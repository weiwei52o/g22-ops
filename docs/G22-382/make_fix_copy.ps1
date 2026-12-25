# 生成 G22-379 apply 的“仅修正应用池断言”候选副本（不写生产、不执行部署）
$ErrorActionPreference = 'Stop'
$Out = '<DEPLOY-ROOT>\G22-382'
$src = '<DEPLOY-ROOT>\G22-379\apply_379.ps1'
$dst = Join-Path $Out 'apply_379_fix382.ps1'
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
    # G22-382 修正：原脚本取站点级 applicationDefaults.applicationPool，该节点在 IIS 中不存在（实为空），
    # 应用池实际声明在站点根 <application path="/"> 上。改为查应用节点，并保留站点级值作对照记录。
    $spSite = ("$(& $appcmd list site "mabinogi-web" /text:applicationDefaults.applicationPool 2>&1)").Trim()
    $sp = ("$(& $appcmd list app "mabinogi-web/" /text:applicationPool 2>&1)").Trim()
    $rows.Add("  INFO 站点级 applicationDefaults.applicationPool='$spSite'（IIS 无此节点，恒为空）")
    Chk ($sp -eq $AppPool) "站点根应用 mabinogi-web/ 的应用池 = $AppPool（实际 '$sp'）"
    $cfgPath = Join-Path $env:windir 'system32\inetsrv\config\applicationHost.config'
    $cfgTxt = [IO.File]::ReadAllText($cfgPath)
    $m = [regex]::Match($cfgTxt, 'name="mabinogi-web"[^>]*>\s*<application path="/" applicationPool="([^"]+)"')
    $rows.Add("  INFO applicationHost.config 站点根 applicationPool='" + $m.Groups[1].Value + "'")
    Chk ($m.Groups[1].Value -eq $AppPool) 'applicationHost.config 站点根应用池 = ' + $AppPool
  } else { $rows.Add('  WARN 未找到 appcmd，应用池核对交由人工完成') }
'@
if (-not $t.Contains($old)) { throw '未找到待替换片段，拒绝生成（源脚本已变化，需人工复核）' }
$t2 = $t.Replace($old, $new)
[IO.File]::WriteAllText($dst, $t2, (New-Object Text.UTF8Encoding($false)))

$diff = New-Object System.Collections.Generic.List[string]
$diff.Add('G22-382 对 apply_379.ps1 的唯一修改（前置检查中的应用池断言）')
$diff.Add('源：<DEPLOY-ROOT>\G22-379\apply_379.ps1')
$diff.Add('新：<DEPLOY-ROOT>\G22-382\apply_379_fix382.ps1')
$diff.Add('')
$diff.Add('原：')
($old -split "`n") | ForEach-Object { $diff.Add('- ' + $_.TrimEnd()) }
$diff.Add('')
$diff.Add('新：')
($new -split "`n") | ForEach-Object { $diff.Add('+ ' + $_.TrimEnd()) }
$diff.Add('')
$diff.Add('未改动项：三页候选哈希、备份路径（379\backup\<stamp>）、_gmfail 与 state.tsv 的 icacls 参数、写入与逐字节校验、退出码语义。')
$diff.Add('')
$diff.Add('哈希：')
$diff.Add('  apply_379.ps1        ' + (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash + '  ' + (Get-Item -LiteralPath $src).Length + ' B')
$diff.Add('  apply_379_fix382.ps1 ' + (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash + '  ' + (Get-Item -LiteralPath $dst).Length + ' B')
$diff -join "`r`n" | Set-Content -LiteralPath (Join-Path $Out 'EVIDENCE\03-apply-fix-diff.txt') -Encoding utf8
$diff -join "`r`n" | Set-Content -LiteralPath (Join-Path $Out 'DIFF_FIX.txt') -Encoding utf8
Get-Content -LiteralPath (Join-Path $Out 'EVIDENCE\03-apply-fix-diff.txt') -Encoding UTF8 | Select-Object -Last 6
