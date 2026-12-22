$ErrorActionPreference = 'Stop'
$bak = 'D:\G22_PROJECT_MEMORY\_backups\20261127_022831'

# 先还原两个文件，保证从原始字节状态开始
Copy-Item "$bak\ServerInfo.ini" 'D:\g22\_newshop\server\GameServer64_ch1\ServerInfo.ini' -Force
Copy-Item "$bak\NPCClient.xml" 'D:\g22\_newshop\server\NpcClient_ch1\NPCClient.xml' -Force

function ReplaceAsciiBytes {
    param([string]$Path, [hashtable[]]$Pairs)
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    # Latin1 = 1:1 字节映射，非 ASCII 字节原样保留
    $text  = [System.Text.Encoding]::Latin1.GetString($bytes)
    foreach ($p in $Pairs) {
        $cnt = ([regex]::Matches($text, [regex]::Escape($p.Old))).Count
        if ($cnt -ne $p.Expect) { throw "命中次数不符($cnt != $($p.Expect)): $($p.Old)" }
        $text = $text.Replace($p.Old, $p.New)
        Write-Output "  OK '$($p.Old)' -> '$($p.New)'"
    }
    [System.IO.File]::WriteAllBytes($Path, [System.Text.Encoding]::Latin1.GetBytes($text))
    Write-Output "已写入 $Path"
}

ReplaceAsciiBytes -Path 'D:\g22\_newshop\server\GameServer64_ch1\ServerInfo.ini' -Pairs @(
    @{ Old = 'CAPACITY =100';             New = 'CAPACITY =500';             Expect = 1 },
    @{ Old = 'PROMOTION_TEST_SERVER = 1'; New = 'PROMOTION_TEST_SERVER = 0'; Expect = 1 },
    @{ Old = 'ACTIVE_ON_START = true';    New = 'ACTIVE_ON_START = false';   Expect = 1 },
    @{ Old = 'PENALTY_POLICY = mail';     New = 'PENALTY_POLICY = log';      Expect = 1 }
)

ReplaceAsciiBytes -Path 'D:\g22\_newshop\server\NpcClient_ch1\NPCClient.xml' -Pairs @(
    @{ Old = '<maxcpu>false</maxcpu>';     New = '<maxcpu>true</maxcpu>';     Expect = 1 },
    @{ Old = 'group3;openerinnland;group4'; New = 'group3;openerinnland';    Expect = 1 }
)

Write-Output '--- 校验：按 GBK 解码中文是否正常 ---'
$gbk = [System.Text.Encoding]::GetEncoding(936)
$t = $gbk.GetString([System.IO.File]::ReadAllBytes('D:\g22\_newshop\server\NpcClient_ch1\NPCClient.xml'))
if ($t -match '频道1') { Write-Output 'XML 中文正常（GBK）' } else { Write-Output '!! XML 中文仍异常' }
$t2 = [System.Text.Encoding]::GetEncoding(949).GetString([System.IO.File]::ReadAllBytes('D:\g22\_newshop\server\GameServer64_ch1\ServerInfo.ini'))
if ($t2 -match '클라이언트') { Write-Output 'INI 韩文注释正常（EUC-KR）' } else { Write-Output '!! INI 注释异常' }
Write-Output '--- SHA256 ---'
(Get-FileHash 'D:\g22\_newshop\server\GameServer64_ch1\ServerInfo.ini' -Algorithm SHA256).Hash
(Get-FileHash 'D:\g22\_newshop\server\NpcClient_ch1\NPCClient.xml' -Algorithm SHA256).Hash
