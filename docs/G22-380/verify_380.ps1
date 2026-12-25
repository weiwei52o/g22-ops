# G22-380 复核脚本：379 候选包最终复核（跨进程持久化 / 归一化 / 头部伪造 / ACL 规格 / 回滚清状态）
# 默认只读；不碰生产三页、不碰生产状态目录。
param(
  [string]$Out = '<DEPLOY-ROOT>\G22-380'
)
$ErrorActionPreference = 'Stop'
$P379 = '<DEPLOY-ROOT>\G22-379'
$Work = Join-Path $Out 'work'
$Ev   = Join-Path $Out 'EVIDENCE'
foreach ($d in @($Out, $Work, $Ev)) { if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null } }
$rows = New-Object System.Collections.Generic.List[string]
$fail = 0
function Chk($ok, $msg) { $script:rows.Add(('  ' + $(if ($ok) { 'PASS' } else { 'FAIL' }) + '  ' + $msg)); if (-not $ok) { $script:fail++ } }
function Note($msg) { $script:rows.Add('  NOTE  ' + $msg) }
$rows.Add("G22-380 复核 时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') 模式=READ-ONLY")

# ---------- A. 生产基线与候选哈希 ----------
$rows.Add('')
$rows.Add('---- A. 生产三页基线 / 候选哈希 ----')
$PROD = '<SERVER-ROOT>\wwwroot\web\gm'
$BASE = @{
  'default.aspx' = '7895EE5C（前 8 位；完整值仅本地保留）'
  'dl.aspx'      = '4F7A2D3D（前 8 位；完整值仅本地保留）'
  'dlzip.aspx'   = '589DB609（前 8 位；完整值仅本地保留）'
}
$CAND = @{
  'default.aspx' = '1FB1F854（前 8 位；完整值仅本地保留）'
  'dl.aspx'      = '6DC589E5（前 8 位；完整值仅本地保留）'
  'dlzip.aspx'   = '081C776F（前 8 位；完整值仅本地保留）'
}
foreach ($k in $BASE.Keys) {
  $p = Join-Path $PROD $k; $c = Join-Path $P379 "payload\gm\$k"
  $hp = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
  $hc = (Get-FileHash -LiteralPath $c -Algorithm SHA256).Hash
  Chk ($hp -eq $BASE[$k]) ("生产 $k = 基线（{0} B，{1}…）" -f (Get-Item $p).Length, $hp.Substring(0, 16))
  Chk ($hc -eq $CAND[$k]) ("候选 $k = 登记候选值（{0} B，{1}…）" -f (Get-Item $c).Length, $hc.Substring(0, 16))
  Chk ($hp -ne $hc) "生产 $k 尚未被候选覆盖（未部署）"
}

# ---------- B. 复跑 379 离线校验（三页编译 + 18 单测 + 静态断言） ----------
$rows.Add('')
$rows.Add('---- B. 复跑 G22-379 check_379.ps1 ----')
$pwsh = (Get-Command pwsh).Source
$ck = & $pwsh -NoProfile -File (Join-Path $P379 'check_379.ps1') 2>&1 | Out-String
$ckExit = $LASTEXITCODE
[IO.File]::WriteAllText((Join-Path $Ev '02-check379-rerun.txt'), ("exit=$ckExit`r`n" + $ck), (New-Object Text.UTF8Encoding($false)))
Chk ($ckExit -eq 0) "check_379.ps1 exit=0（编译 + 18 单测 + 静态断言）"
foreach ($ln in ($ck -split "`r?`n")) { if ($ln -match '^SUMMARY') { Note ("379 单测汇总: " + $ln.Trim()) } }

# ---------- C. 跨进程持久化（等价于应用池回收后状态保留） ----------
$rows.Add('')
$rows.Add('---- C. 跨进程持久化（新进程读旧进程写的状态 = 应用池回收后仍锁定） ----')
$csc = 'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$cc = Join-Path $Work '_cc380'
if (-not (Test-Path -LiteralPath $cc)) { New-Item -ItemType Directory -Path $cc -Force | Out-Null }
$guard = [IO.File]::ReadAllText((Join-Path $P379 'src\guard_block.txt'), [Text.Encoding]::UTF8).Replace("`r`n", "`n")
$guardPub = [regex]::Replace($guard, '(?m)^    static ', '    public static ')
$guardPub = [regex]::Replace($guardPub, '(?m)^    class GmFailRec', '    public class GmFailRec')
$hostCs = @'
using System;
public static class GuardHost
{
    public static string GmDir() { return Environment.GetEnvironmentVariable("G22_TESTDIR"); }
'@ + "`n" + $guardPub + "`n}`n"
$mainCs = @'
using System;
public static class XProc
{
    public static int Main(string[] args)
    {
        string mode = args.Length > 0 ? args[0] : "";
        string ip = args.Length > 1 ? args[1] : "203.0.113.77";
        int n = args.Length > 2 ? int.Parse(args[2]) : 1;
        int sec; string err = ""; bool lk; int rem; string why = "";
        if (mode == "norm") { Console.WriteLine(GuardHost.GmIpNorm(ip)); return 0; }
        if (mode == "exempt") { Console.WriteLine(GuardHost.GmIpExempt(GuardHost.GmIpNorm(ip)) ? "EXEMPT" : "COUNTED"); return 0; }
        if (mode == "write") {
            for (int i = 0; i < n; i++) { GuardHost.GmFailRegister(GuardHost.GmIpNorm(ip), out sec, out err); }
            lk = GuardHost.GmFailLocked(GuardHost.GmIpNorm(ip), out rem, out why);
            Console.WriteLine((lk ? "LOCKED" : "OPEN") + " remain=" + rem + " why=" + why + " err=" + err);
            return 0;
        }
        if (mode == "read") {
            lk = GuardHost.GmFailLocked(GuardHost.GmIpNorm(ip), out rem, out why);
            Console.WriteLine((lk ? "LOCKED" : "OPEN") + " remain=" + rem + " why=" + why);
            return 0;
        }
        Console.WriteLine("USAGE: write|read|norm|exempt <ip> [n]");
        return 2;
    }
}
'@
[IO.File]::WriteAllText((Join-Path $cc 'guard_host.cs'), $hostCs, (New-Object Text.UTF8Encoding($false)))
[IO.File]::WriteAllText((Join-Path $cc 'xproc.cs'), $mainCs, (New-Object Text.UTF8Encoding($false)))
$exe = Join-Path $cc 'guardx.exe'
& $csc /nologo /target:exe /langversion:5 "/out:$exe" /r:System.dll (Join-Path $cc 'guard_host.cs') (Join-Path $cc 'xproc.cs') 2>&1 | Out-Null
Chk ($LASTEXITCODE -eq 0) '跨进程测试宿主编译通过'

$xpDir = Join-Path $Work 'xproc'
if (Test-Path -LiteralPath $xpDir) { Remove-Item -LiteralPath $xpDir -Recurse -Force }
New-Item -ItemType Directory -Path (Join-Path $xpDir '_gmfail') -Force | Out-Null
$env:G22_TESTDIR = $xpDir
$ipx = '203.0.113.77'
$w = (& $exe write $ipx 5 2>&1 | Out-String).Trim()
$rows.Add("    进程1 write x5 -> $w")
Chk ($w -like 'LOCKED*') '进程1：连错 5 次在进程内触发锁定'
$r = (& $exe read $ipx 2>&1 | Out-String).Trim()
$rows.Add("    进程2 read（全新进程）-> $r")
Chk ($r -like 'LOCKED remain=29*' -or $r -like 'LOCKED remain=30*') '进程2（新进程）仍读到锁定状态 => 应用池回收后状态保留'
$rl = (& $exe read '<LOOPBACK>' 2>&1 | Out-String).Trim()
Chk ($rl -like 'OPEN*') ("新进程里回环仍放行（$rl）")
$st = Join-Path $xpDir '_gmfail\state.tsv'
[IO.File]::WriteAllText($st, "broken-line`n", (New-Object Text.UTF8Encoding($false)))
$rc = (& $exe read '198.51.100.9' 2>&1 | Out-String).Trim()
Chk ($rc -like 'LOCKED*fail-corrupt*') ("新进程遇到损坏状态 => fail-closed（$rc）")
$rc2 = (& $exe read '<LOOPBACK>' 2>&1 | Out-String).Trim()
Chk ($rc2 -like 'OPEN*') '损坏状态下回环依旧放行（恢复通道可用）'

# ---------- D. IP 归一化矩阵 ----------
$rows.Add('')
$rows.Add('---- D. IPv4 / IPv6 / IPv4-mapped 归一化 ----')
$cases = @(
  @{ In = '<LOOPBACK>';            Want = '<LOOPBACK>'; Ex = 'EXEMPT' },
  @{ In = '::1';                  Want = '<LOOPBACK>'; Ex = 'EXEMPT' },
  @{ In = '::ffff:<LOOPBACK>';     Want = '<LOOPBACK>'; Ex = 'EXEMPT' },
  @{ In = '::FFFF:<LOOPBACK>';     Want = '<LOOPBACK>'; Ex = 'EXEMPT' },
  @{ In = '::ffff:<LAN-HOST-B>';  Want = '<LAN-HOST-B>'; Ex = 'COUNTED' },
  @{ In = '<LAN-HOST-B>';         Want = '<LAN-HOST-B>'; Ex = 'COUNTED' },
  @{ In = '  <LAN-HOST-B>  ';     Want = '<LAN-HOST-B>'; Ex = 'COUNTED' },
  @{ In = '2001:DB8::1';          Want = '2001:db8::1'; Ex = 'COUNTED' },
  @{ In = '2001:db8::1%eth0';     Want = '2001:db8::1'; Ex = 'COUNTED' },
  @{ In = '8.8.8.8';              Want = '8.8.8.8'; Ex = 'COUNTED' }
)
foreach ($c in $cases) {
  $got = (& $exe norm $c.In 2>&1 | Out-String).Trim()
  $ex = (& $exe exempt $c.In 2>&1 | Out-String).Trim()
  Chk (($got -eq $c.Want) -and ($ex -eq $c.Ex)) ("'{0}' -> {1} / {2}" -f $c.In, $got, $ex)
}

# ---------- E. 回环通道不可被请求头伪造 + dlzip 计数口径（静态断言） ----------
$rows.Add('')
$rows.Add('---- E. 回环不可伪造 / dlzip 计数口径（静态断言，E1） ----')
$hdrs = @('X-Forwarded-For', 'X_FORWARDED_FOR', 'X-Real-IP', 'Client-IP', 'HTTP_X_FORWARDED', 'Headers\[', 'ServerVariables')
foreach ($k in $BASE.Keys) {
  $src = [IO.File]::ReadAllText((Join-Path $PROD $k), [Text.Encoding]::UTF8)
  $hits = 0; foreach ($h in $hdrs) { $hits += ([regex]::Matches($src, $h, 'IgnoreCase')).Count }
  Chk ($hits -eq 0) ("$k 不读取任何客户端可伪造的转发头（命中 $hits）")
  $uha = ([regex]::Matches($src, 'UserHostAddress')).Count
  Chk ($uha -ge 1) ("$k 使用 Request.UserHostAddress（服务端给出的连接地址，共 $uha 处）")
}
$pld = Join-Path $P379 'payload\gm\dlzip.aspx'
$z = [IO.File]::ReadAllText($pld, [Text.Encoding]::UTF8)
$regN = ([regex]::Matches($z, 'GmFailRegister\(')).Count
$clrN = ([regex]::Matches($z, 'GmFailClear\(')).Count
$chkN = ([regex]::Matches($z, 'GmFailLocked\(')).Count
# 每个名字出现 2 次 = 1 次内联方法定义 + 1 次页面调用
Chk ($regN -eq 2 -and $clrN -eq 2 -and $chkN -eq 2) "dlzip：检查/计数/清零各 1 处调用（含定义各计 2 次，实测 $chkN/$regN/$clrN）"
Chk (($z -match 'const\s+string\s+COOKIE\s*=\s*"g22dl"')) 'dlzip：凭据 Cookie 名为 g22dl'
$m = [regex]::Match($z, '(?s)if\s*\(\s*!\s*Authed\(\)\s*\).{0,900}?GmFailRegister')
Chk ($m.Success) 'dlzip：GmFailRegister 位于 Authed() 判定之后（先看是否已登录）'
$seg = $m.Value
Chk ($seg -match 'Cookies\s*\[\s*COOKIE\s*\]') 'dlzip：计数分支要求存在 g22dl Cookie（无 Cookie 走 no-cookie，不计数）'
Chk (($seg -match '!= null') -and ($z -match 'else\s+GmAuthLog\("no-cookie"')) 'dlzip：Cookie 为空时明确走 no-cookie 分支（不计数）'
$zclr = [regex]::Match($z, '(?s)Response\.Write\("no auth"\);\s*return;\s*\}\s*GmFailClear\(')
Chk ($zclr.Success) 'dlzip：登录通过（过了 !Authed 分支）后立即 GmFailClear 清零'
$dl = [IO.File]::ReadAllText((Join-Path $P379 'payload\gm\dl.aspx'), [Text.Encoding]::UTF8)
Chk ((([regex]::Matches($dl, 'GmFailLocked\(')).Count -ge 1) -and (([regex]::Matches($dl, 'GmFailRegister\(')).Count -ge 1) -and (([regex]::Matches($dl, 'GmFailClear\(')).Count -ge 1)) 'dl.aspx：锁定检查 / 计数 / 清零三处齐备'
$df = [IO.File]::ReadAllText((Join-Path $P379 'payload\gm\default.aspx'), [Text.Encoding]::UTF8)
Chk ((([regex]::Matches($df, 'GmFailLocked\(')).Count -ge 1) -and (([regex]::Matches($df, 'GmFailRegister\(')).Count -ge 1) -and (([regex]::Matches($df, 'GmFailClear\(')).Count -ge 1)) 'default.aspx：锁定检查 / 计数 / 清零三处齐备'
Chk (-not ($df -match 'Dictionary\s*<\s*string\s*,\s*long\s*>\s*LOGIN_FAIL')) 'default.aspx 旧的进程内 LOGIN_FAIL 字典已移除'

# ---------- F. ACL 规格演练（临时目录，非生产） ----------
$rows.Add('')
$rows.Add('---- F. _gmfail ACL 规格演练（临时目录，与 apply_379 同参数） ----')
$aclTest = Join-Path $Work 'acl_test'
if (Test-Path -LiteralPath $aclTest) { & icacls $aclTest /grant "$env:USERNAME`:(OI)(CI)F" /T /C 2>&1 | Out-Null; & icacls $aclTest /reset /T /C 2>&1 | Out-Null; Remove-Item -LiteralPath $aclTest -Recurse -Force }
$aclDir = Join-Path $aclTest '_gmfail'
New-Item -ItemType Directory -Path $aclDir -Force | Out-Null
$stf = Join-Path $aclDir 'state.tsv'
[IO.File]::WriteAllText($stf, '', (New-Object Text.UTF8Encoding($false)))
$pool = 'DefaultAppPool'
$cur = "$env:USERDOMAIN\$env:USERNAME"
# 先设文件级 ACL（此时父目录未收紧，路径可达），再收紧目录并断开继承
& icacls $stf /inheritance:r /grant "SYSTEM:F" /grant "Administrators:F" /grant "IIS APPPOOL\${pool}:M" /grant "IIS_IUSRS:R" 2>&1 | Out-Null
Chk ($LASTEXITCODE -eq 0) 'icacls 设置 state.tsv ACL 成功（文件级 M 给应用池）'
$fAcl = (& icacls $stf 2>&1 | Out-String)
& icacls $aclDir /inheritance:r /grant "SYSTEM:(OI)(CI)F" /grant "Administrators:(OI)(CI)F" /grant "IIS APPPOOL\${pool}:(OI)(CI)M" /grant "IIS_IUSRS:(OI)(CI)RX" 2>&1 | Out-Null
Chk ($LASTEXITCODE -eq 0) 'icacls 设置状态目录 ACL 成功（继承断开 + 最小权限）'
$denied = $false
try { [IO.File]::AppendAllText($stf, "x") } catch { $denied = $true }
Chk $denied '非授权主体（当前登录用户）读写 state.tsv 被拒 => 最小权限实际生效'
$dAcl = (& icacls $aclDir 2>&1 | Out-String)
$rows.Add('    -- 目录 --')
foreach ($ln in ($dAcl -split "`r?`n")) { if ($ln.Trim().Length -gt 0) { $rows.Add('    ' + $ln.Trim()) } }
$rows.Add('    -- state.tsv --')
foreach ($ln in ($fAcl -split "`r?`n")) { if ($ln.Trim().Length -gt 0) { $rows.Add('    ' + $ln.Trim()) } }
Chk ($dAcl -match 'IIS APPPOOL\\DefaultAppPool:\(OI\)\(CI\)\(M\)') '目录 ACL：DefaultAppPool 仅 (OI)(CI)M（无 F）'
Chk ($dAcl -match 'SYSTEM:\(OI\)\(CI\)\(F\)') '目录 ACL：SYSTEM 完全控制'
Chk ($dAcl -match 'Administrators:\(OI\)\(CI\)\(F\)') '目录 ACL：Administrators 完全控制'
Chk ($dAcl -match 'IIS_IUSRS:\(OI\)\(CI\)\(RX\)') '目录 ACL：IIS_IUSRS 仅 RX'
Chk ($dAcl -notmatch 'Authenticated Users') '目录 ACL：已断开继承，无 Authenticated Users'
Chk ($fAcl -match 'IIS APPPOOL\\DefaultAppPool:\(M\)') 'state.tsv ACL：DefaultAppPool 仅 M'
& icacls $aclDir /grant "${cur}:(OI)(CI)F" /T /C 2>&1 | Out-Null
Remove-Item -LiteralPath $aclTest -Recurse -Force -ErrorAction SilentlyContinue
if (Test-Path -LiteralPath $aclTest) { & takeown /f $aclTest /r /d Y 2>&1 | Out-Null; & icacls $aclTest /reset /T /C 2>&1 | Out-Null; Remove-Item -LiteralPath $aclTest -Recurse -Force -ErrorAction SilentlyContinue }
Chk (-not (Test-Path -LiteralPath $aclTest)) 'ACL 演练目录已清理'

# ---------- G. 回滚能力：三页 + 状态目录 ----------
$rows.Add('')
$rows.Add('---- G. 回滚能力（沙箱 + 临时状态目录，不碰生产） ----')
$sb = Join-Path $Work 'rb_sandbox'
if (Test-Path -LiteralPath $sb) { Remove-Item -LiteralPath $sb -Recurse -Force }
New-Item -ItemType Directory -Path $sb -Force | Out-Null
foreach ($k in $BASE.Keys) { Copy-Item -LiteralPath (Join-Path $PROD $k) -Destination (Join-Path $sb $k) }
# 先沙箱 apply 造出备份集与候选态，再 rollback -RemoveState
$a = & $pwsh -NoProfile -File (Join-Path $P379 'apply_379.ps1') -Commit -TargetRoot $sb 2>&1 | Out-String
Chk ($LASTEXITCODE -eq 0) '沙箱 apply -Commit exit=0（造备份集与候选态）'
$bkRoot = Join-Path $P379 'backup'
$stamp = (Get-ChildItem -LiteralPath $bkRoot -Directory | Sort-Object Name -Descending | Select-Object -First 1).Name
Note "备份集 $stamp"
$stateTmp = Join-Path $Work 'rb_state\_gmfail'
New-Item -ItemType Directory -Path $stateTmp -Force | Out-Null
[IO.File]::WriteAllText((Join-Path $stateTmp 'state.tsv'), "<LAN-HOST-B>`t3`t1`t0`n", (New-Object Text.UTF8Encoding($false)))
$rb = & $pwsh -NoProfile -File (Join-Path $P379 'rollback_379.ps1') -Last -Commit -RemoveState -StateDir $stateTmp -TargetRoot $sb 2>&1 | Out-String
$rbExit = $LASTEXITCODE
[IO.File]::WriteAllText((Join-Path $Ev '06-rollback-removestate.txt'), ("exit=$rbExit`r`n" + $rb), (New-Object Text.UTF8Encoding($false)))
Chk ($rbExit -eq 0) 'rollback -Last -Commit -RemoveState exit=0'
foreach ($k in $BASE.Keys) {
  $h = (Get-FileHash -LiteralPath (Join-Path $sb $k) -Algorithm SHA256).Hash
  Chk ($h -eq $BASE[$k]) "回滚恢复 $k 到基线"
}
Chk (-not (Test-Path -LiteralPath $stateTmp)) 'rollback -RemoveState 已清理状态目录（含 ACL 载体）'
Chk ($rb -match '已备份状态文件') '清理前自动备份了 state.tsv'
foreach ($k in $BASE.Keys) {
  $h = (Get-FileHash -LiteralPath (Join-Path $PROD $k) -Algorithm SHA256).Hash
  Chk ($h -eq $BASE[$k]) "生产 $k 全程未被动过"
}
# 沙箱备份集移出真实 backup 根，避免误用
$sbBk = Join-Path $Work 'sandbox_backup'
if (-not (Test-Path -LiteralPath $sbBk)) { New-Item -ItemType Directory -Path $sbBk -Force | Out-Null }
Get-ChildItem -LiteralPath $bkRoot -Directory -ErrorAction SilentlyContinue | ForEach-Object { Move-Item $_.FullName (Join-Path $sbBk $_.Name) -Force }
Note '沙箱备份集已移入 work\sandbox_backup（不在生产 backup 根）'

Remove-Item Env:\G22_TESTDIR -ErrorAction SilentlyContinue
$rows.Add('')
$rows.Add("SUMMARY FAIL=$fail")
$txt = $rows -join "`r`n"
[IO.File]::WriteAllText((Join-Path $Ev '03-review-379.txt'), $txt, (New-Object Text.UTF8Encoding($false)))
$txt
exit $(if ($fail -gt 0) { 1 } else { 0 })
