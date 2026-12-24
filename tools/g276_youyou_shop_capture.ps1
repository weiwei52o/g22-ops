<#
  G22-276｜_youyou 独立商店实机验收 — 只读证据采集
  用途：实机验证某一步前后各跑一次，把服务端状态/日志/脚本哈希快照到证据目录。
  约束：纯只读。不启停服务、不改任何文件、不清缓存。
  用法：pwsh -NoProfile -File g276_youyou_shop_capture.ps1 -Tag V5_before
#>
param(
    [Parameter(Mandatory = $true)][string]$Tag
)

$ErrorActionPreference = 'Continue'
$root = 'D:\G22_CENTER\01_Server\Production'
$ch1  = Join-Path $root 'GameServer64_ch1'
$npc  = Join-Path $root 'NpcClient_ch1'
$mint = Join-Path $ch1 'data\script\Zhengzong\enternpc\youyou.mint'
$cache= Join-Path $ch1 'cache\script_cache\mint@cache.xml'
$today= (Get-Date).ToString('yyyyMMdd')
$out  = Join-Path 'D:\G22_CENTER\03_Project_Memory\技术知识库\服务端业务链路\G22-276_证据' ((Get-Date).ToString('yyyyMMdd_HHmmss') + '_' + $Tag)
New-Item -ItemType Directory -Path $out -Force | Out-Null

$lines = New-Object System.Collections.Generic.List[string]
function L($s) { $lines.Add($s); Write-Host $s }

L "== G22-276 采集 == Tag=$Tag  时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"

L ""
L '-- 1. 进程 --'
$procs = Get-Process | Where-Object { $_.ProcessName -match '(?i)GameServer|ClientD|Coordinator|LoginServer|Authenticator|Messenger|Auction|Redis' }
if ($procs) { $procs | ForEach-Object { L ("  {0}  PID={1}  启动={2}" -f $_.ProcessName, $_.Id, $_.StartTime) } } else { L '  （无服务端进程 → 服务未运行）' }

L ''
L '-- 2. 端口 --'
foreach ($pt in 21020, 11022, 21000, 11110, 15001) {
    $hit = netstat -ano | Select-String (':' + $pt + '\s') | Select-String 'LISTENING'
    if ($hit) { L ("  {0}: LISTENING" -f $pt) } else { L ("  {0}: 未监听" -f $pt) }
}

L ''
L '-- 3. youyou.mint --'
if (Test-Path -LiteralPath $mint) {
    $fi = Get-Item -LiteralPath $mint
    L ("  {0} B  SHA256={1}" -f $fi.Length, (Get-FileHash -LiteralPath $mint -Algorithm SHA256).Hash.ToLower())
    L ("  mtime={0}" -f $fi.LastWriteTime)
    L ("  期望 5192 B / 338267d725d682a83a3ef777046ed0d4c8543c4e3818fce2272ebf4a5f0a3968")
} else { L '  !! 文件不存在' }

L ''
L '-- 4. mint@cache 中的 youyou 登记 --'
if (Test-Path -LiteralPath $cache) {
    $raw = [System.IO.File]::ReadAllBytes($cache)
    $enc = 'utf-8'
    try { $null = [System.Text.Encoding]::GetEncoding('utf-8').GetString($raw); } catch {}
    $txt = [System.Text.Encoding]::GetEncoding(949).GetString($raw)
    $m = [regex]::Matches($txt, '(?is)<cacheditem>\s*<script>[^<]*youyou[^<]*</script>.*?</cacheditem>')
    if ($m.Count -eq 0) { L '  （缓存中无 youyou 条目 → 该脚本尚未被编译/加载过）' }
    else { foreach ($x in $m) { L ('  ' + ($x.Value -replace '\s+', ' ')) } }
} else { L '  !! mint@cache.xml 不存在' }

L ''
L '-- 5. 服务端日志（当日）--'
foreach ($sub in 'Common', 'Error') {
    $d = Join-Path (Join-Path $ch1 'Log') $sub
    if (-not (Test-Path -LiteralPath $d)) { continue }
    Get-ChildItem -LiteralPath $d -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match $today } | ForEach-Object {
        L ("  [{0}] {1} B  {2}" -f $sub, $_.Length, $_.Name)
        $dst = Join-Path $out ($sub + '_' + $_.Name)
        Copy-Item -LiteralPath $_.FullName -Destination $dst -Force -ErrorAction SilentlyContinue
    }
}

L ''
L '-- 6. NPC 客端日志（当日）--'
$nd = Join-Path $npc 'Log\Common'
if (Test-Path -LiteralPath $nd) {
    Get-ChildItem -LiteralPath $nd -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match $today } | ForEach-Object {
        L ("  {0} B  {1}" -f $_.Length, $_.Name)
        Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $out ('npc_' + $_.Name)) -Force -ErrorAction SilentlyContinue
    }
}

L ''
L '-- 7. 提醒 --'
L '  me.Echo 输出只进服务端控制台窗口，不落盘（近 30 天日志实测无 Echo 文本）。'
L '  “生成幽幽商店成功/失败”必须人工看 06_主频道_CH1 那个控制台窗口并截图。'

$lines -join "`r`n" | Set-Content -LiteralPath (Join-Path $out '_capture.txt') -Encoding UTF8
Write-Host ''
Write-Host ("证据目录: " + $out)
