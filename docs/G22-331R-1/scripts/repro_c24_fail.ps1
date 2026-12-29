# repro_c24_fail.ps1 -- 再现 G22-331R-1 首轮 C-24 失效（非原始失败轮日志，属负向对照再现）
# 只读：不碰生产、不启停、不改仓库。仅演示两处真实缺陷机制。
$ErrorActionPreference = 'Continue'
"# REPRO C-24 失效再现  $(Get-Date -Format o)"
$git = 'C:\Program Files\Git\cmd\git.exe'
$repo = 'D:\G22_CENTER\04_Repository\g22-ops'

"## 机制A：空串 Substring 抛 InvalidOperation（旧实现的截断写法）"
try {
    $empty = ''
    $x = ([string]$empty).Substring(0, 7)
    "A: no-throw (unexpected) -> $x"
} catch {
    "A: CAUGHT  $($_.Exception.GetType().FullName): $($_.Exception.Message)"
}

"## 机制B1：旧 C-24 体（单 IP 硬编码 140.82.112.4；stderr 丢弃 → 空串 → 截断抛异常）"
$local = (& $git -C $repo rev-parse HEAD)
$gt = (& $git -C $repo ls-remote origin refs/heads/main) -split "`t" | Select-Object -First 1
$gh = (& $git -C $repo -c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.112.4 ls-remote github refs/heads/main 2>$null) -split "`t" | Select-Object -First 1
"B1: gh raw = '$gh'  (len=$(([string]$gh).Length))"
"## 机制B2：若把 stderr 合并（2>&1），错误文本会顶替哈希参与比对，得到 'github=fatal: ' 这类假值"
$gh2 = (& $git -C $repo -c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.112.4 ls-remote github refs/heads/main 2>&1) -split "`t" | Select-Object -First 1
"B2: gh raw = '$(([string]$gh2).Substring(0,[Math]::Min(60,([string]$gh2).Length)))'"
try {
    $msg = 'local=' + $local.Substring(0,7) + ' gitea=' + ([string]$gt).Substring(0,7) + ' github=' + ([string]$gh).Substring(0,7)
    "B: no-throw -> $msg"
} catch {
    "B: CAUGHT  $($_.Exception.GetType().FullName): $($_.Exception.Message)"
    "B: 结论 = 门禁行在参数求值阶段即抛异常，Gate 未被调用，日志少一行 → selfcheck S-06 声明26/实际25 FAIL"
}
"# REPRO END"

