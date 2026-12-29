# G22-459 门禁自检（check.ps1）—— 结构 / 哈希 / 口径 / 生产零变更
param([string]$Root = 'D:\G22_CENTER\07_Deploy\G22-459')
$ErrorActionPreference = 'Stop'

$pass = 0; $fail = 0; $n = 0
function T($id, $desc, [scriptblock]$test) {
    $script:n++
    try {
        $ok = & $test
        if ($ok) { $script:pass++; "PASS [$id] $desc" } else { $script:fail++; "FAIL [$id] $desc" }
    } catch {
        $script:fail++; "FAIL [$id] $desc  (异常: $($_.Exception.Message))"
    }
}

"G22-459 CHECK 开始: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  Root=$Root"
"PowerShell=$($PSVersionTable.PSVersion)"

# --- 1 结构 ---
$docs = @('REPORT.md', 'CALL_CHAIN.md', 'ITEM_COMPARE.md', 'TEST_BOUNDARY.md', 'BLOCKER_MATRIX.md')
foreach ($d in $docs) {
    T "S-$d" "交付文档存在且非空: $d" { (Test-Path -LiteralPath (Join-Path $Root $d)) -and ((Get-Item -LiteralPath (Join-Path $Root $d)).Length -gt 1500) }
}
T 'S-EVIDENCE' '证据目录 E01..E10 共 10 件齐全' {
    $need = @('E01_env_and_hashes.txt', 'E02_itemdb_nodes.txt', 'E03_skill50003.txt', 'E04_servers_category_tokens.txt', 'E05_server_symbols.txt',
        'E06_client_text.txt', 'E07_ascii_negative.txt', 'E08_client_binary.txt', 'E09_script_refs.txt', 'E10_townback_msgs.txt')
    $missing = @($need | Where-Object { -not (Test-Path -LiteralPath (Join-Path $Root "evidence\$_")) })
    if ($missing.Count -gt 0) { "   缺失: $($missing -join ',')" | Out-Host }
    $missing.Count -eq 0
}
T 'S-SCRIPTS' '四个脚本齐全（collect/make_manifest/check/selfcheck）' {
    $need = @('collect_evidence.ps1', 'make_manifest.ps1', 'check.ps1', 'selfcheck.ps1')
    @($need | Where-Object { -not (Test-Path -LiteralPath (Join-Path $Root "scripts\$_")) }).Count -eq 0
}
T 'S-MANIFEST' 'EVIDENCE_MANIFEST.csv 存在且行数 >= 19' {
    $p = Join-Path $Root 'EVIDENCE_MANIFEST.csv'
    (Test-Path -LiteralPath $p) -and ((Import-Csv -LiteralPath $p).Count -ge 19)
}
T 'S-SHA' 'SHA256SUMS.txt 存在且条目 >= 15' {
    $p = Join-Path $Root 'SHA256SUMS.txt'
    (Test-Path -LiteralPath $p) -and ((Get-Content -LiteralPath $p | Where-Object { $_ -match '^[0-9A-F]{64}' }).Count -ge 15)
}

# --- 2 哈希一致 ---
T 'H-SHA' 'SHA256SUMS.txt 全部条目与实际文件一致' {
    $p = Join-Path $Root 'SHA256SUMS.txt'
    $bad = 0
    foreach ($line in (Get-Content -LiteralPath $p)) {
        if ($line -notmatch '^([0-9A-F]{64})\s+(.+)$') { continue }
        $h = $Matches[1]; $f = $Matches[2].Trim()
        $full = if ([IO.Path]::IsPathRooted($f)) { $f } else { Join-Path $Root $f }
        if (-not (Test-Path -LiteralPath $full)) { $bad++; "   缺文件: $f" | Out-Host; continue }
        if ((Get-FileHash -LiteralPath $full -Algorithm SHA256).Hash -ne $h) { $bad++; "   哈希不符: $f" | Out-Host }
    }
    $bad -eq 0
}
T 'H-MANIFEST' 'EVIDENCE_MANIFEST.csv 每行 SHA256 与实际文件一致' {
    $p = Join-Path $Root 'EVIDENCE_MANIFEST.csv'
    $bad = 0
    foreach ($r in (Import-Csv -LiteralPath $p)) {
        if (-not (Test-Path -LiteralPath $r.path)) { $bad++; "   缺文件: $($r.path)" | Out-Host; continue }
        if ((Get-FileHash -LiteralPath $r.path -Algorithm SHA256).Hash -ne $r.sha256) { $bad++; "   哈希不符: $($r.path)" | Out-Host }
    }
    $bad -eq 0
}

# --- 3 生产零变更（关键件哈希基线） ---
$baseline = @{
    'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\db\itemdb.xml' = '94B0E7FCA750C8873F9F98904EA832F2A08634377527A9901BAF117B5F58C021'
    'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\data\db\Skill\SkillInfo.xml' = '4C3D36CD3264E2490C1748862306FFBF48ABDAA9E0820F70D3BED3D75B580953'
    'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\StandardD64.dll' = 'FBE931A1AC3601E4A7A7510BEEBF3DA1AFF8DEB1A3C2A35086147DE4BDB7C035'
    'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\GameSystemD64.dll' = '3993D7CB8E0CC57F5E2359097A3C27D04D6E9A9466010CD05134BFE9283F3F0A'
    'D:\G22_CENTER\01_Server\Production\GameServer64_ch1\SkillD64.dll' = 'A1B41FF312DAAB0F1A50DE219F360003404B1184AA1DD0D424ED98857E064AA5'
    'D:\G22_CENTER\02_Client\Client\Client.exe' = '188BFB0C197B2A0D6D01572C79CE0F0B926088F70CB26E405006824507F4ED70'
    'D:\G22_CENTER\02_Client\Client\data\local\xml\ItemDB.china.txt' = '7446FC66497856BAC162B6E7A9FF42C8E97670444712439069DDFD6D089BE926'
}
$k = 0
foreach ($f in $baseline.Keys) {
    $k++
    T "P-$k" "生产/客户端关键件零变更: $(Split-Path -Leaf $f)" { (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash -eq $baseline[$f] }
}

# --- 4 口径 ---
T 'C-01' 'REPORT.md 含 NOT TESTED 与 BLOCKED 声明' {
    $c = Get-Content -LiteralPath (Join-Path $Root 'REPORT.md') -Raw -Encoding utf8
    ($c -match 'NOT TESTED') -and ($c -match 'BLOCKED')
}
T 'C-02' 'TEST_BOUNDARY.md 含 A/B/C 三类且 C 类逐项 NOT TESTED' {
    $c = Get-Content -LiteralPath (Join-Path $Root 'TEST_BOUNDARY.md') -Raw -Encoding utf8
    ($c -match '## A 类') -and ($c -match '## B 类') -and ($c -match '## C 类') -and (([regex]::Matches($c, 'NOT TESTED').Count) -ge 8)
}
T 'C-03' 'TEST_BOUNDARY.md 明确未启停服务/未跑 BAT' {
    $c = Get-Content -LiteralPath (Join-Path $Root 'TEST_BOUNDARY.md') -Raw -Encoding utf8
    ($c -match '未启动/停止/重启任何服务器') -and ($c -match '未执行任何 BAT')
}
T 'C-04' 'CALL_CHAIN.md 每段带 [A]/[推断]/[BLOCKED] 标注' {
    $c = Get-Content -LiteralPath (Join-Path $Root 'CALL_CHAIN.md') -Raw -Encoding utf8
    ($c -match '\[A\]') -and ($c -match '\[推断\]' -or $c -match '\[BLOCKED\]')
}
T 'C-05' 'BLOCKER_MATRIX.md 含 BLK-01..BLK-14 共 14 项' {
    $c = Get-Content -LiteralPath (Join-Path $Root 'BLOCKER_MATRIX.md') -Raw -Encoding utf8
    @(1..14 | Where-Object { $c -notmatch ("BLK-{0:00}" -f $_) }).Count -eq 0
}
T 'C-06' 'ITEM_COMPARE.md 四件 ID 全覆盖' {
    $c = Get-Content -LiteralPath (Join-Path $Root 'ITEM_COMPARE.md') -Raw -Encoding utf8
    @('85033', '85034', '85101', '63027' | Where-Object { $c -notmatch $_ }).Count -eq 0
}
T 'C-07' 'ITEM_COMPARE.md 不得出现"已验证只开城市/可跨服"式断言' {
    $c = Get-Content -LiteralPath (Join-Path $Root 'ITEM_COMPARE.md') -Raw -Encoding utf8
    -not ($c -match '已验证.{0,6}只开城市' -or $c -match '已验证.{0,10}可跨服')
}
T 'C-08' 'REPORT.md 声明零生产写入与不进入 G22-460' {
    $c = Get-Content -LiteralPath (Join-Path $Root 'REPORT.md') -Raw -Encoding utf8
    ($c -match '零生产写入' -or $c -match '未写入 Production') -and ($c -match 'G22-460')
}
T 'C-09' 'E10 含过期拦截消息 msg.townback_cannot_expired' {
    (Get-Content -LiteralPath (Join-Path $Root 'evidence\E10_townback_msgs.txt') -Raw -Encoding utf8) -match 'msg\.townback_cannot_expired'
}
T 'C-10' 'E02 含四件 ID 节点且每条都带 prepareskill(50003)' {
    $c = Get-Content -LiteralPath (Join-Path $Root 'evidence\E02_itemdb_nodes.txt') -Raw -Encoding utf8
    @('85033', '85034', '85101', '63027' | Where-Object { $c -notmatch ("ID\s+{0}" -f $_) }).Count -eq 0 -and (([regex]::Matches($c, 'prepareskill\(50003\)').Count) -ge 4)
}
T 'C-11' 'E04 含 WARP_SCROLL/BEESWAX_WINGS/DUNGEON_SELECT 三个令牌' {
    $c = Get-Content -LiteralPath (Join-Path $Root 'evidence\E04_servers_category_tokens.txt') -Raw -Encoding utf8
    ($c -match 'WARP_SCROLL') -and ($c -match 'BEESWAX_WINGS') -and ($c -match 'DUNGEON_SELECT')
}
T 'C-12' 'E07 证明 ASCII=0 且 WIDE>0（避免误判服务端不识别）' {
    $c = Get-Content -LiteralPath (Join-Path $Root 'evidence\E07_ascii_negative.txt') -Raw -Encoding utf8
    ($c -match 'warp_scroll\s+ASCII=0\s+WIDE=[1-9]')
}

# --- 5 日志 ---
T 'L-01' 'CHECK.log 存在且含 check/selfcheck 两段与退出码' {
    $p = Join-Path $Root 'CHECK.log'
    (Test-Path -LiteralPath $p) -and ((Get-Content -LiteralPath $p -Raw -Encoding utf8) -match 'SELFCHECK' ) -and ((Get-Content -LiteralPath $p -Raw -Encoding utf8) -match 'EXIT')
}

"SUMMARY PASS=$pass FAIL=$fail TOTAL=$n"
if ($fail -eq 0) { "CHECK RESULT=PASS"; "EXIT=0"; exit 0 } else { "CHECK RESULT=FAIL"; "EXIT=1"; exit 1 }
