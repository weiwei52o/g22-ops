# G22-382 部署前快照（只读复制，不写生产）
$ErrorActionPreference = 'Stop'
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$Out = '<DEPLOY-ROOT>\G22-382'
$Ev = Join-Path $Out 'EVIDENCE'
$Bak = Join-Path (Join-Path $Out 'backup') $stamp
New-Item -ItemType Directory -Path $Bak -Force | Out-Null
New-Item -ItemType Directory -Path $Ev -Force | Out-Null
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add("G22-382 部署前快照  时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  备份集=$stamp")
$gm = '<SERVER-ROOT>\wwwroot\web\gm'
$rows.Add('')
$rows.Add('---- 1. 三页原件复制 + 哈希 ----')
foreach ($n in @('default.aspx','dl.aspx','dlzip.aspx')) {
  $src = Join-Path $gm $n; $dst = Join-Path $Bak ($n + '.BAK')
  Copy-Item -LiteralPath $src -Destination $dst -Force
  $h = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
  $hs = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
  $rows.Add("  $n  $((Get-Item -LiteralPath $src).Length) B  SHA256=$h  源一致=$(if($h -eq $hs){'PASS'}else{'FAIL'})")
}
$rows.Add('')
$rows.Add('---- 2. 相关 ACL ----')
foreach ($p in @($gm, '<JUNCTION-SERVER>\server_gmsecret')) {
  $rows.Add("  [$p]")
  (& icacls $p 2>&1) | ForEach-Object { $rows.Add('    ' + $_) }
}
$rows.Add('')
$rows.Add('---- 3. 服务与站点状态 ----')
$rows.Add('  W3SVC=' + (Get-Service W3SVC).Status)
$rows.Add('  WAS=' + (Get-Service WAS).Status)
$rows.Add('  _gmfail 存在=' + (Test-Path -LiteralPath '<JUNCTION-SERVER>\server_gmsecret\_gmfail'))
$rows.Add('  进程: ' + ((Get-Process w3wp -ErrorAction SilentlyContinue | ForEach-Object { $t = try { $_.StartTime.ToString('HH:mm:ss') } catch { 'n/a' }; "$($_.Id)@$t" }) -join ', '))
$rows.Add('')
$rows.Add('---- 4. 非 GM 入口探测（无副作用 GET）----')
foreach ($u in @('http://<HOST>:<PORT>/gm/default.aspx','http://<HOST>:<PORT>/gm/dl.aspx','http://<HOST>:<PORT>/gm/dlzip.aspx','http://<HOST>:<PORT>/')) {
  try {
    $r = Invoke-WebRequest -Uri $u -UseBasicParsing -TimeoutSec 15 -MaximumRedirection 0 -ErrorAction Stop
    $rows.Add("  $u -> $([int]$r.StatusCode)  $($r.RawContentLength) B")
  } catch {
    $code = if ($_.Exception.Response) { [int]$_.Exception.Response.StatusCode } else { 'ERR' }
    $rows.Add("  $u -> $code  $($_.Exception.Message.Split([char]10)[0])")
  }
}
$txt = $rows -join "`r`n"
$txt | Set-Content -LiteralPath (Join-Path $Ev ("01-pre-deploy-snapshot_$stamp.txt")) -Encoding utf8
$txt | Set-Content -LiteralPath (Join-Path $Bak 'PRE_SNAPSHOT.txt') -Encoding utf8
$txt
