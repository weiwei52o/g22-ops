# G22 开服前自检（只读，不改服务端/不改启动脚本）
# 用法：pwsh -File D:\g22\_tools\g22_preflight_check.ps1
# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'

$ErrorActionPreference='SilentlyContinue'
$fail=0
Write-Host '== 1. GameServer 实例数 ==' -ForegroundColor Cyan
$gs=Get-CimInstance Win32_Process | Where-Object { $_.Name -like 'GameServer*' }
if ($gs) { $gs | Select-Object ProcessId,CreationDate | Format-Table -AutoSize } else { Write-Host '未发现 GameServer（当前未开服）' }
if (($gs | Measure-Object).Count -gt 1) { Write-Host 'WARN: 存在多个 GameServer 实例，先杀干净再开服（曾导致道具ID重复异常）' -ForegroundColor Yellow; $fail++ }

Write-Host '== 2. 监听端口 ==' -ForegroundColor Cyan
$ports=Get-NetTCPConnection -State Listen | Where-Object LocalPort -in 11002,11022
if ($ports) { $ports | Select-Object LocalPort,OwningProcess | Format-Table -AutoSize } else { Write-Host '11002/11022 无监听' }
if (($ports | Where-Object LocalPort -eq 11002 | Measure-Object).Count -gt 1) { Write-Host 'WARN: 11002 被多个进程监听' -ForegroundColor Yellow; $fail++ }

Write-Host '== 3. 道具ID跨库重复 ==' -ForegroundColor Cyan
$sql='C:\Program Files\Microsoft SQL Server\Client SDK\ODBC\180\Tools\Binn\SQLCMD.EXE'
$q="SET NOCOUNT ON; WITH a AS (SELECT itemID id FROM CharItemSmall UNION ALL SELECT itemID FROM CharItemLarge UNION ALL SELECT itemID FROM CharItemHuge UNION ALL SELECT itemID FROM CharItemQuest UNION ALL SELECT itemID FROM BankItemSmall UNION ALL SELECT itemID FROM BankItemLarge UNION ALL SELECT itemID FROM BankItemHuge UNION ALL SELECT itemID FROM BankItemQuest UNION ALL SELECT itemID FROM mailBoxItem) SELECT COUNT(*) FROM (SELECT id FROM a GROUP BY id HAVING COUNT(*)>1) t;"
$dup=& $sql -S '.\SQLEXPRESS' -U sa -P $g22SqlPwd -C -d mabinogi -h -1 -W -Q $q 2>$null
Write-Host ("重复 itemID 数: " + ($dup -join ' '))
if (($dup -join '').Trim() -ne '0') { Write-Host 'WARN: 存在重复 itemID，先清理再开服' -ForegroundColor Yellow; $fail++ }

Write-Host '== 4. 版本 ==' -ForegroundColor Cyan
$sv=(Get-Content -LiteralPath 'D:\g22\_newshop\server\wwwroot\web\Launcher\version.txt' -Raw).Trim()
$cv=(Get-Content -LiteralPath 'D:\MabinogiPotato\version.dat' -Raw).Trim()
Write-Host "服务端清单 $sv / 本机客户端 $cv"
if ($sv -ne $cv) { Write-Host '提示: 客户端与本机不同版本，启动器会先更新' -ForegroundColor DarkYellow }

Write-Host ''
if ($fail -eq 0) { Write-Host 'PREFLIGHT PASS' -ForegroundColor Green; exit 0 } else { Write-Host "PREFLIGHT WARN ($fail)" -ForegroundColor Yellow; exit 1 }