$ErrorActionPreference = 'Stop'

function ReplaceAsciiText {
    param([string]$Path, [hashtable[]]$Pairs)
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $text  = [System.Text.Encoding]::UTF8.GetString($bytes)
    $rpt = @()
    foreach ($p in $Pairs) {
        $cnt = ([regex]::Matches($text, [regex]::Escape($p.Old))).Count
        $rpt += "  '$($p.Old)' 命中 $cnt 次"
        if ($cnt -eq 0) { throw "未找到待替换串: $($p.Old) in $Path" }
        if ($p.Expect -and $cnt -ne $p.Expect) { throw "命中次数不符($cnt != $($p.Expect)): $($p.Old)" }
        $text = $text.Replace($p.Old, $p.New)
    }
    [System.IO.File]::WriteAllBytes($Path, [System.Text.Encoding]::UTF8.GetBytes($text))
    Write-Output "已写入 $Path"
    $rpt | ForEach-Object { Write-Output $_ }
}

ReplaceAsciiText -Path 'D:\g22\_newshop\server\GameServer64_ch1\ServerInfo.ini' -Pairs @(
    @{ Old = 'CAPACITY =100';              New = 'CAPACITY =500';              Expect = 1 },
    @{ Old = 'PROMOTION_TEST_SERVER = 1';  New = 'PROMOTION_TEST_SERVER = 0';  Expect = 1 },
    @{ Old = 'ACTIVE_ON_START = true';     New = 'ACTIVE_ON_START = false';    Expect = 1 },
    @{ Old = 'PENALTY_POLICY = mail';      New = 'PENALTY_POLICY = log';       Expect = 1 }
)

ReplaceAsciiText -Path 'D:\g22\_newshop\server\NpcClient_ch1\NPCClient.xml' -Pairs @(
    @{ Old = '<maxcpu>false</maxcpu>'; New = '<maxcpu>true</maxcpu>'; Expect = 1 },
    @{ Old = 'group3;openerinnland;group4'; New = 'group3;openerinnland'; Expect = 1 }
)
