param(
    [string]$Server = '127.0.0.1,1433',
    [string]$User   = 'sa',
    [string]$Pwd    = '',
    [string]$ItemDb = 'D:\g22\_newshop\server\GameServer64_ch1\data\db\itemdb.xml'
)
# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'
if ([string]::IsNullOrEmpty($Pwd)) { $Pwd = $g22SqlPwd }


# 商城上架自检：检查所有在售商品的发货编号是否是合法道具，防止"钱扣了东西不发"
# 用法：pwsh -NoProfile -File D:\g22\_tools\webshop_nav\shop_audit.ps1
# 退出码：0=全部合格，1=有不合格商品

$ErrorActionPreference = 'Stop'
$dir = 'D:\g22\_tools\webshop_nav'
$tmp = Join-Path $dir 'onsale_for_audit.txt'

$connStr = "Server=$Server;Database=webshop;User Id=$User;Password=$Pwd;TrustServerCertificate=True"
$conn = New-Object System.Data.SqlClient.SqlConnection $connStr
$conn.Open()
$cmd = $conn.CreateCommand()
$cmd.CommandText = "select type, classid, salecode, name from product where state = 1 order by type, salecode"
$cmd.CommandTimeout = 180
$da = New-Object System.Data.SqlClient.SqlDataAdapter $cmd
$dt = New-Object System.Data.DataTable
[void]$da.Fill($dt)
$conn.Close()

$lines = New-Object System.Collections.Generic.List[string]
foreach ($r in $dt.Rows) {
    $lines.Add(("{0}|{1}|{2}|{3}" -f $r['type'], $r['classid'], $r['salecode'], $r['name']))
}
[IO.File]::WriteAllLines($tmp, $lines, (New-Object Text.UTF8Encoding($false)))
Write-Output ("在售商品 {0} 条，开始比对道具库..." -f $dt.Rows.Count)

$py = @'
# -*- coding: utf-8 -*-
import re, sys
itemdb, src = sys.argv[1], sys.argv[2]
txt = open(itemdb, 'rb').read().decode('utf-8', 'ignore')
items = set(re.findall(r'<Mabi_Item ID="(\d+)"', txt))
vip = {'80001', '80002', '80003'}
rows = [l.rstrip('\n').split('|') for l in open(src, encoding='utf-8') if l.strip()]
bad, stat = [], {}
for r in rows:
    if len(r) < 4:
        continue
    t, cid, sc, name = r[0], r[1], r[2], r[3]
    stat[t] = stat.get(t, 0) + 1
    if t == '1':
        ok = cid in vip
    elif t == '2':
        ok = len(cid) == 4
    else:
        ok = cid in items
    if not ok:
        bad.append((t, cid, sc, name))
print('  道具库道具数:', len(items))
print('  在售分布:', stat)
if not bad:
    print('  自检结果: PASS  所有在售商品编号合法')
    sys.exit(0)
print('  自检结果: FAIL  不合格 %d 条' % len(bad))
for b in bad:
    print('    type=%s classid=%s salecode=%s %s' % b)
sys.exit(1)
'@
$pyFile = Join-Path $dir '_audit_core.py'
[IO.File]::WriteAllText($pyFile, $py, (New-Object Text.UTF8Encoding($false)))

& python $pyFile $ItemDb $tmp
exit $LASTEXITCODE
