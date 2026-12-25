# G22-373 build_v3.ps1 —— 生成 v3 修复候选包（只写 07_Deploy\G22-373\fix_v3，不碰生产）
# 修两处：
#   ① default.aspx：F() 返回 null 导致 Page_Load 在 op.Length 处 NullReferenceException（白名单内访问必现 500）
#   ② 三个页面：IpAllowed 把整份 gm.allow.txt 按逗号切分，文件里的 # 注释行把首个 IP 粘连成 115 字符 token，127.0.0.1 永不命中
$ErrorActionPreference = 'Stop'
$Prod = 'D:\G22_CENTER\01_Server\Production\wwwroot\web\gm'
$Out  = 'D:\G22_CENTER\07_Deploy\G22-373\fix_v3'
$Pay  = Join-Path $Out 'payload\gm'
New-Item -ItemType Directory -Path $Pay -Force | Out-Null

function Read-Text($p) {
    $b = [IO.File]::ReadAllBytes($p)
    $hasBom = ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
    $enc = New-Object Text.UTF8Encoding($hasBom)
    $off = if ($hasBom) { 3 } else { 0 }
    return @{ Text = $enc.GetString($b, $off, $b.Length - $off); Bom = $hasBom; Enc = $enc }
}
function Write-Text($p, $text, $bom) {
    [IO.File]::WriteAllText($p, $text, (New-Object Text.UTF8Encoding($bom)))
}

$helper = @'
    // 20261225 G22-373：gm.allow.txt 含 # 注释行；整串按逗号切分会把注释文字粘到首个 IP 上（127.0.0.1 永远匹配不到）
    // 先按行去注释/去空行再拼成纯 CSV，语义不变（空文件/全注释 => 空串 => fail-closed 拒绝）
    static string AllowClean(string s)
    {
        if (string.IsNullOrEmpty(s)) return "";
        StringBuilder b = new StringBuilder();
        string[] lines = s.Replace("\r", "").Split('\n');
        foreach (string ln in lines)
        {
            string t = ln.Trim();
            if (t.Length == 0) continue;
            if (t.StartsWith("#")) continue;
            if (b.Length > 0) b.Append(',');
            b.Append(t);
        }
        return b.ToString();
    }
'@

$report = New-Object System.Collections.Generic.List[string]
$report.Add("G22-373 build_v3  " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$report.Add("")

foreach ($f in 'default.aspx', 'dl.aspx', 'dlzip.aspx') {
    $src = Join-Path $Prod $f
    $r = Read-Text $src
    $t = $r.Text
    $nA = 0; $nB = 0; $nC = 0

    # ① F() 空安全（仅 default.aspx 有 F 定义）
    $oldF = 'string F(string k) { return Request.Form[k]; }'
    if ($t.Contains($oldF)) {
        $t = $t.Replace($oldF, 'string F(string k) { return Request.Form[k] ?? ""; }')
        $nA = 1
    }

    # ② 白名单清洗
    $oldAllow = 'string allow = GmSecret("gm.allow.txt");'
    if ($t.Contains($oldAllow)) {
        $t = $t.Replace($oldAllow, 'string allow = AllowClean(GmSecret("gm.allow.txt"));')
        $nB = 1
    }
    # ③ 插入 helper（插在 IpAllowed 前；按文件实际换行风格）
    $eol = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
    $body = ($helper.Replace("`r`n", $eol)).TrimEnd() + $eol
    $anchorLine = '    static bool IpAllowed()'
    if ($t.Contains($anchorLine) -and -not $t.Contains('static string AllowClean')) {
        $t = $t.Replace($anchorLine, $body + $anchorLine)
        $nC = 1
    }

    $dst = Join-Path $Pay $f
    Write-Text $dst $t $r.Bom
    $hb = (Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash
    $ha = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
    $report.Add((" {0,-16} 源 {1,7} B {2}" -f $f, (Get-Item -LiteralPath $src).Length, $hb))
    $report.Add((" {0,-16} 新 {1,7} B {2}" -f '', (Get-Item -LiteralPath $dst).Length, $ha))
    $report.Add((" {0,-16} F空安全={1} AllowClean调用={2} helper插入={3} BOM={4}" -f '', $nA, $nB, $nC, $r.Bom))
    if ($f -eq 'default.aspx' -and $nA -ne 1) { $report.Add('  !! default.aspx 未插入 F 空安全'); }
    if ($nB -ne 1 -or $nC -ne 1) { $report.Add('  !! 白名单清洗修补未完成'); }
    $report.Add("")
}
$report -join "`r`n" | Set-Content -LiteralPath 'D:\G22_CENTER\07_Deploy\G22-373\EVIDENCE\09-build-v3.txt' -Encoding UTF8
$report -join "`r`n"
