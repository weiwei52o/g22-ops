param([switch]$DryRun, [switch]$Quiet)
$ErrorActionPreference = 'Stop'
$prod  = 'D:\G22_CENTER\01_Server\Production'
$work  = 'D:\G22_CENTER\04_Repository\g22-ops\deploy\G22-291'
$log   = Join-Path $work ("apply.log." + (Get-Date -Format 'yyyyMMdd_HHmmss'))
$csv   = Import-Csv (Join-Path $work 'SHA256-改前改后.csv')
$ok = 0; $skip = 0; $fail = 0
$out = New-Object System.Collections.Generic.List[string]
$out.Add("G22-291 apply  DryRun=$DryRun  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")

$proc = Get-Process -Name 'GameServer64*' -ErrorAction SilentlyContinue
if ($proc) { $out.Add("警告: GameServer64 进程在运行(" + (($proc | ForEach-Object { $_.Name }) -join ',') + ")，脚本不会自行停止；生效需维护窗口重启。") }

foreach ($r in $csv) {
    $src  = Join-Path $prod "$($r.端)\$($r.相对路径)"
    $stg  = Join-Path $work "stage\$($r.端)\$($r.文件)"
    $bk   = Join-Path $work "backup\$($r.端)\$($r.文件)"
    try {
        if (-not (Test-Path -LiteralPath $src)) { throw "目标缺失 $src" }
        if (-not (Test-Path -LiteralPath $stg)) { throw "stage 缺失 $stg" }
        if ((Get-FileHash -LiteralPath $stg -Algorithm SHA256).Hash -ne $r.改后SHA256) { throw "stage 哈希不符" }
        if ((Get-FileHash -LiteralPath $bk  -Algorithm SHA256).Hash -ne $r.改前SHA256) { throw "backup 哈希不符" }
        $cur = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
        if ($cur -eq $r.改后SHA256) { $skip++; $out.Add("跳过(已是改后态) $($r.端)/$($r.文件)"); continue }
        if ($cur -ne $r.改前SHA256) { throw "当前非改前态，拒绝覆盖: $cur" }
        if ($DryRun) { $ok++; $out.Add("干跑通过 $($r.端)/$($r.文件)"); continue }
        Copy-Item -LiteralPath $stg -Destination $src -Force
        $new = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
        if ($new -ne $r.改后SHA256) { throw "写入后哈希不符 $new" }
        $ok++; $out.Add("已覆盖 $($r.端)/$($r.文件)")
    } catch { $fail++; $out.Add("失败 $($r.端)/$($r.文件): $($_.Exception.Message)") }
}
$out.Add("汇总: 成功/干跑通过=$ok 跳过=$skip 失败=$fail")
$out | ForEach-Object { $_ }
[IO.File]::WriteAllLines($log, $out, (New-Object System.Text.UTF8Encoding($true)))
if ($fail -gt 0) { exit 1 } else { exit 0 }
