# G22-373 apply_v3.ps1 —— v3 修复包部署（默认 DRY-RUN；-Commit 才写）
# 只改 3 个页面文件（default.aspx / dl.aspx / dlzip.aspx）；不碰密钥目录、不碰 ACL、不碰 web.config、
# 不碰 Launcher/updates、不碰数据库、不启停服务。
# 用法：
#   pwsh -NoProfile -File apply_v3.ps1            # 计划 + 前置校验（零写入）
#   pwsh -NoProfile -File apply_v3.ps1 -Commit    # 真写（须管理员会话 + 幽幽授权）
param([switch]$Commit)
$ErrorActionPreference = 'Stop'
$Root = 'D:\G22_CENTER\07_Deploy\G22-373'
$Pay  = Join-Path $Root 'fix_v3\payload\gm'
$Prod = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$AspTemp = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\Temporary ASP.NET Files\root'
$Stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$log = New-Object System.Collections.Generic.List[string]
function Say($s) { $log.Add($s); Write-Host $s }

# 生产现状（v2，即本次要替换的基线）与 v3 候选包哈希
$expect = @{
  'default.aspx' = @{ V2 = 'DD6C6532EFF2759E541DB44B905FA3711BE8251A2200C4CAD35371EF21645BB5'; V3 = 'FACE111BE38E8404D4BB3774B87FC6F5D9E9421FE7625391384785B8050B8BA4' }
  'dl.aspx'      = @{ V2 = 'FCE29E1167D1899C31F6510F130F7676555C9DF99CE7D37921945AC242759ABA'; V3 = '4F7A2D3D53D84F5B83660782294CCE43E8B4E50D08B51AA84C567BDB098DF076' }
  'dlzip.aspx'   = @{ V2 = '0DAEC87DC5EA21D419617527F8389C6F35476B7EE9285F9662A800460F1D9223'; V3 = '589DB609AEC79D4D835FE8ECB785D2A3D222267ABF3B75AD01FC62C9960FF2D2' }
}

Say ("G22-373 apply_v3.ps1  模式=" + $(if($Commit){'COMMIT（真写）'}else{'DRY-RUN（零写入）'}) + "  时间=" + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
Say ("是否管理员: " + $isAdmin)
if ($Commit -and -not $isAdmin) { Say "COMMIT 需要管理员会话（写生产目录 + 后续 ACL 无关，但本脚本要求一致身份）→ 中止"; exit 4 }

# 0 身份核对：/gm 由哪个应用池处理
$owner = ''
try { $owner = (Get-Acl -LiteralPath $AspTemp).Owner } catch { }
Say ("站点根应用编译目录属主: " + $owner)
if ($owner -ne 'IIS APPPOOL\DefaultAppPool') { Say "身份核对：FAIL（期望 IIS APPPOOL\DefaultAppPool）→ 中止"; exit 6 }
Say "身份核对：PASS"

# 1 前置校验
$bad = 0
foreach ($f in $expect.Keys) {
  $p = Join-Path $Prod $f; $y = Join-Path $Pay $f
  if (-not (Test-Path -LiteralPath $p)) { Say ("{0,-16} 生产缺失" -f $f); $bad++; continue }
  if (-not (Test-Path -LiteralPath $y)) { Say ("{0,-16} 候选缺失" -f $f); $bad++; continue }
  $hp = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
  $hy = (Get-FileHash -LiteralPath $y -Algorithm SHA256).Hash
  $okP = ($hp -eq $expect[$f].V2); $okY = ($hy -eq $expect[$f].V3)
  Say ("{0,-16} 生产={1} {2}  候选={3} {4}" -f $f, $hp.Substring(0,16), $(if($okP){'=v2基线'}else{'≠v2基线!'}), $hy.Substring(0,16), $(if($okY){'=v3登记'}else{'≠v3登记!'}))
  if (-not $okP -or -not $okY) { $bad++ }
}
# 候选包不得含旧口令（用旧口令常量做布尔比对，不输出明文）
$oldPass = $null
try { $oldPass = (Select-String -LiteralPath (Join-Path 'D:\G22_CENTER\07_Deploy\G22-372\rollback\gm\default.aspx.BEFORE') -Pattern 'const string GMPASS\s*=\s*"([^"]+)"').Matches[0].Groups[1].Value } catch { }
$hit = 0
if ($oldPass) { foreach ($f in $expect.Keys) { if ([IO.File]::ReadAllText((Join-Path $Pay $f)).Contains($oldPass)) { $hit++ } } }
Say ("候选包含旧口令的文件数: $hit（应为 0）")
if ($hit -ne 0) { $bad++ }
Say ("前置校验：" + $(if($bad -eq 0){'PASS'}else{"FAIL $bad 项"}))
if ($bad -ne 0) { Say "中止：先查清基线漂移，不要在漂移上部署"; exit 2 }

if (-not $Commit) {
  Say ""
  Say "DRY-RUN 结束（零写入）。COMMIT 将执行："
  Say ("  ① 备份生产 3 件 → " + (Join-Path $Root ("rollback\v2_" + $Stamp + "\gm")))
  Say "  ② 覆盖 default.aspx / dl.aspx / dlzip.aspx（仅这 3 件）"
  Say "  ③ 写后逐件校验哈希 = v3 登记值；生产件不得含旧口令"
  Say "  ④ 输出：页面首次请求会自动重编译；不回收应用池、不启停服务"
  exit 0
}

# 2 备份
$bk = Join-Path $Root ("rollback\v2_" + $Stamp + "\gm")
New-Item -ItemType Directory -Path $bk -Force | Out-Null
foreach ($f in $expect.Keys) { Copy-Item -LiteralPath (Join-Path $Prod $f) -Destination (Join-Path $bk $f) -Force }
Say ("已备份现场 3 件 → $bk")

# 3 写
foreach ($f in $expect.Keys) {
  Copy-Item -LiteralPath (Join-Path $Pay $f) -Destination (Join-Path $Prod $f) -Force
  Say "已写入 $f"
}

# 4 写后校验
$bad2 = 0
foreach ($f in $expect.Keys) {
  $h = (Get-FileHash -LiteralPath (Join-Path $Prod $f) -Algorithm SHA256).Hash
  if ($h -ne $expect[$f].V3) { Say "写后校验失败: $f  $h"; $bad2++ }
  if ($oldPass -and [IO.File]::ReadAllText((Join-Path $Prod $f)).Contains($oldPass)) { Say "写后校验失败: $f 含旧口令"; $bad2++ }
}
Say ("写后校验：" + $(if($bad2 -eq 0){'PASS（3 件与 v3 逐字节一致；无旧口令）'}else{"FAIL $bad2 项"}))
Say "提示：页面动态编译，换文件后首次请求自动重编译；口令仍在 server_gmsecret\gm.pass（本次未动）。"
$log -join "`r`n" | Set-Content -LiteralPath (Join-Path $Root ("apply_v3_" + $Stamp + ".log")) -Encoding UTF8
if ($bad2 -ne 0) { exit 3 } else { exit 0 }
