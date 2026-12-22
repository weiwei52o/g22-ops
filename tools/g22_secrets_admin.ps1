<#
    G22 凭据库维护工具（唯一写入口）
    ------------------------------------------------------------------
    凭据库：D:\g22\_secrets\g22.secrets.json    （不入 Git，DPAPI 加密）
    站点侧：<站点>\secrets\connections.config    （不入 Git，IIS 进程直接读）

    常用：
        g22_secrets_admin.ps1 -Init            从当前文件里已有的明文初始化/补齐凭据库
        g22_secrets_admin.ps1 -Verify          体检：ACL、可解密、非空（不打印口令）
        g22_secrets_admin.ps1 -Show            列出条目、长度、加密方式
        g22_secrets_admin.ps1 -Reencrypt       换账户/换机器后用新账户重新加密
        g22_secrets_admin.ps1 -SyncWebSecrets  按凭据库重建各站点 secrets 文件
        g22_secrets_admin.ps1 -Rotate -Name SqlSaPassword   交互录入新口令并加密

    说明：本脚本不含任何真实口令字面量；-Init 从现存文件里"就地提取 → 立即加密"。
#>
[CmdletBinding()]
param(
    [switch]$Init,
    [switch]$Verify,
    [switch]$Show,
    [switch]$Reencrypt,
    [switch]$SyncWebSecrets,
    [switch]$Rotate,
    [string]$Name,
    [string]$SiteRoot = 'D:\g22\_newshop\server\wwwroot\web',
    [string]$BackupRoot = 'D:\g22\_backup_g250_20261223'
)

$ErrorActionPreference = 'Stop'
$SecretDir = 'D:\g22\_secrets'
$SecretFile = Join-Path $SecretDir 'g22.secrets.json'

function Protect-Value([string]$plain) {
    $sec = ConvertTo-SecureString -String $plain -AsPlainText -Force
    return 'dpapi:' + (ConvertFrom-SecureString -SecureString $sec)
}

function Unprotect-Value([string]$stored) {
    if ($stored.StartsWith('dpapi:')) {
        $sec = ConvertTo-SecureString -String $stored.Substring(6)
        $b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
        try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b) }
        finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b) }
    }
    if ($stored.StartsWith('plain:')) { return $stored.Substring(6) }
    throw "存储格式无法识别"
}

function Read-SecretFile {
    if (-not (Test-Path -LiteralPath $SecretFile)) { return $null }
    return (Get-Content -LiteralPath $SecretFile -Raw -Encoding UTF8 | ConvertFrom-Json)
}

function Write-SecretFile($obj) {
    if (-not (Test-Path -LiteralPath $SecretDir)) { New-Item -ItemType Directory -Path $SecretDir | Out-Null }
    $obj | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $SecretFile -Encoding UTF8
    # 收紧 ACL：只留 本机账户 / SYSTEM / Administrators
    & icacls.exe $SecretDir /inheritance:r | Out-Null
    & icacls.exe $SecretDir /grant ("*S-1-5-32-544:(OI)(CI)F") | Out-Null
    & icacls.exe $SecretDir /grant ("*S-1-5-18:(OI)(CI)F") | Out-Null
    & icacls.exe $SecretDir /grant ("${env:USERDOMAIN}\${env:USERNAME}:(OI)(CI)F") | Out-Null
    & icacls.exe $SecretFile /inheritance:r | Out-Null
    & icacls.exe $SecretFile /grant ("*S-1-5-32-544:F") | Out-Null
    & icacls.exe $SecretFile /grant ("*S-1-5-18:F") | Out-Null
    & icacls.exe $SecretFile /grant ("${env:USERDOMAIN}\${env:USERNAME}:F") | Out-Null
}

function Get-FileText([string]$relPath) {
    foreach ($root in @($SiteRoot, (Join-Path $BackupRoot '_newshop\server\wwwroot\web'))) {
        $p = Join-Path $root $relPath
        if (Test-Path -LiteralPath $p) {
            $t = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
            return @{ Path = $p; Text = $t }
        }
    }
    return $null
}

# ---------------- 来源定义（只写"从哪取"，不写"取到什么"） ----------------
$sources = @(
    @{ Key = 'SqlSaPassword';      Label = 'SQL sa 口令';        File = 'web.config';                                  Pattern = '(?i)uid=sa;\s*pwd=([^";\s]+)' },
    @{ Key = 'RedisPassword';      Label = 'Redis requirepass';  File = 'webshop\Web.config';                          Pattern = '(?i)password=([^";,\s]+)' },
    @{ Key = 'NpcAccountPassword'; Label = 'NPC 机器人账号口令';  File = '..\..\NpcClient_ch1\NPCAccount.xml';          Pattern = '<password>([^<]+)</password>' },
    @{ Key = 'GmSignSalt';         Label = 'GM 后台签名盐';       File = 'gm\default.aspx';                             Pattern = 'const\s+string\s+SECRET\s*=\s*"([^"]+)"' },
    @{ Key = 'DlToken';            Label = 'GM 下载分发令牌';     File = 'gm\dl.aspx';                                  Pattern = 'const\s+string\s+SECRET\s*=\s*"([^"]+)"' },
    @{ Key = 'PayToken';           Label = '支付回调令牌';        File = 'webshop\recharge\PayNotify.aspx.cs';          Pattern = 'const\s+string\s+Token\s*=\s*"([^"]+)"' },
    @{ Key = 'QcToken';            Label = '快速确认令牌';        File = 'webshop\recharge\QuickConfirm.aspx.cs';       Pattern = 'const\s+string\s+Secret\s*=\s*"([^"]+)"' }
)

function Invoke-Init {
    $obj = Read-SecretFile
    $secrets = [ordered]@{}
    if ($null -ne $obj -and $null -ne $obj.secrets) {
        foreach ($p in $obj.secrets.PSObject.Properties) { $secrets[$p.Name] = $p.Value }
    }
    foreach ($s in $sources) {
        if ($secrets.Contains($s.Key)) {
            Write-Output ("  跳过（已存在）: " + $s.Key)
            continue
        }
        $hit = Get-FileText $s.File
        if ($null -eq $hit) { Write-Output ("  跳过（找不到文件）: " + $s.Key + " <- " + $s.File); continue }
        $m = [regex]::Match($hit.Text, $s.Pattern)
        if (-not $m.Success) { Write-Output ("  跳过（无明文可提取，多半已改造）: " + $s.Key); continue }
        $plain = $m.Groups[1].Value
        $secrets[$s.Key] = [pscustomobject]@{
            label   = $s.Label
            value   = (Protect-Value $plain)
            source  = $s.File + ' (' + (Split-Path -Leaf (Split-Path -Parent $hit.Path)) + ')'
            updated = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
        }
        Write-Output ("  已加密入库: {0,-20} 来源 {1}  长度 {2}" -f $s.Key, $s.File, $plain.Length)
    }
    $out = [pscustomobject]@{
        schemaVersion = 1
        note          = 'G22 凭据库。DPAPI 按用户加密；禁止进 Git；禁止外传。'
        owner         = "$env:USERDOMAIN\$env:USERNAME"
        updated       = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
        secrets       = [pscustomobject]$secrets
    }
    Write-SecretFile $out
    Write-Output ("凭据库已写入: " + $SecretFile + "  条目 " + $secrets.Count)
}

function Invoke-Show {
    $obj = Read-SecretFile
    if ($null -eq $obj) { Write-Output '凭据库不存在'; return }
    Write-Output ("凭据库: " + $SecretFile + "   owner=" + $obj.owner + "   updated=" + $obj.updated)
    foreach ($p in $obj.secrets.PSObject.Properties) {
        $v = [string]$p.Value.value
        $kind = if ($v.StartsWith('dpapi:')) { 'dpapi' } else { 'plain' }
        $len = 0
        try { $len = (Unprotect-Value $v).Length } catch { $len = -1 }
        Write-Output ("  {0,-20} {1,-6} len={2,-4} label={3}" -f $p.Name, $kind, $len, $p.Value.label)
    }
}

function Invoke-Verify {
    $obj = Read-SecretFile
    if ($null -eq $obj) { Write-Output 'FAIL 凭据库不存在'; return }
    Write-Output ("账户: " + $env:USERDOMAIN + '\' + $env:USERNAME)
    Write-Output "--- ACL ---"
    (& icacls.exe $SecretFile) | ForEach-Object { '  ' + $_ }
    Write-Output "--- 解密 ---"
    $bad = 0
    foreach ($p in $obj.secrets.PSObject.Properties) {
        try {
            $plain = Unprotect-Value ([string]$p.Value.value)
            if ([string]::IsNullOrEmpty($plain)) { throw '空值' }
            Write-Output ("  OK   {0,-20} len={1}" -f $p.Name, $plain.Length)
        } catch {
            $bad++
            Write-Output ("  FAIL {0,-20} {1}" -f $p.Name, $_.Exception.Message)
        }
    }
    Write-Output ("解密失败项: " + $bad)
}

function Invoke-Reencrypt {
    $obj = Read-SecretFile
    if ($null -eq $obj) { throw '凭据库不存在' }
    $secrets = [ordered]@{}
    foreach ($p in $obj.secrets.PSObject.Properties) {
        $plain = Unprotect-Value ([string]$p.Value.value)
        $secrets[$p.Name] = [pscustomobject]@{
            label   = $p.Value.label
            value   = (Protect-Value $plain)
            source  = $p.Value.source
            updated = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
        }
        Write-Output ("  重加密: " + $p.Name)
    }
    $obj.secrets = [pscustomobject]$secrets
    $obj.owner = "$env:USERDOMAIN\$env:USERNAME"
    $obj.updated = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    Write-SecretFile $obj
    Write-Output '已按当前账户重新加密'
}

function Invoke-Rotate {
    if ([string]::IsNullOrWhiteSpace($Name)) { throw '-Rotate 需要 -Name <条目>' }
    $obj = Read-SecretFile
    if ($null -eq $obj) { throw '凭据库不存在' }
    $sec = Read-Host -Prompt ("输入 " + $Name + " 的新值") -AsSecureString
    $b = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
    try { $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($b) } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($b) }
    $obj.secrets.$Name.value = (Protect-Value $plain)
    $obj.secrets.$Name.updated = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    Write-SecretFile $obj
    Write-Output ("已更新 " + $Name + "（记得同步真正改掉 SQL/Redis/服务端一侧的口令）")
}

# ---------------- 站点 secrets 文件重建 ----------------
$webTemplates = @(
    @{ App = '.';        CsFile = 'web.config';                Cs = @'
<connectionStrings>
    <add name="MabiDB" connectionString="server=127.0.0.1;database=mabinogi;uid=sa;pwd={SqlSaPassword}" />
    <add name="MabiGuild" connectionString="server=127.0.0.1;database=mabi_guild;uid=sa;pwd={SqlSaPassword}" />
    <add name="ShopAdvertise" connectionString="server=127.0.0.1;database=shopAdvertise;uid=sa;pwd={SqlSaPassword}" />
    <add name="MabiShop" connectionString="server=127.0.0.1;database=mabi_shop;uid=sa;pwd={SqlSaPassword}" />
    <add name="web" connectionString="server=127.0.0.1;database=web;uid=sa;pwd={SqlSaPassword}" />
    <add name="mabinogi" connectionString="server=127.0.0.1;database=mabinogi;uid=sa;pwd={SqlSaPassword}" />
    <add name="MabiChronicle" connectionString="Server=127.0.0.1,1433;Database=mabi_chronicle;User Id=sa;Password={SqlSaPassword};TrustServerCertificate=True" />
    <add name="MabiWebShop" connectionString="server=127.0.0.1;database=webshop;uid=sa;pwd={SqlSaPassword}" />
</connectionStrings>
'@ },
    @{ App = 'webshop';  CsFile = 'webshop\Web.config';        Cs = @'
<connectionStrings>
      <add name="webshop" connectionString="server=127.0.0.1;database=webshop;uid=sa;pwd={SqlSaPassword}"/>
</connectionStrings>
'@ },
    @{ App = 'guild';    CsFile = 'guild\Web.config';          Cs = @'
<connectionStrings>
    <add name="ConStr" connectionString="server=127.0.0.1;database=mabi_guild;uid=sa;pwd={SqlSaPassword}"/>
</connectionStrings>
'@ },
    @{ App = 'Rank';     CsFile = 'Rank\web.config';           Cs = @'
<connectionStrings>
    <add name="MabinogiDB" connectionString="Server=127.0.0.1;Database=mabinogi;User Id=sa;Password={SqlSaPassword};TrustServerCertificate=True;" providerName="System.Data.SqlClient"/>
</connectionStrings>
'@ },
    @{ App = 'Register'; CsFile = 'Register\Web.config';       Cs = @'
<connectionStrings>
    <add name="Account" connectionString="server=127.0.0.1;database=mabinogi;uid=sa;pwd={SqlSaPassword}"/>
</connectionStrings>
'@ },
    @{ App = 'youyou';   CsFile = 'youyou\Web.config';         Cs = @'
<connectionStrings>
    <add name="webshop" connectionString="server=127.0.0.1;database=webshop;uid=sa;pwd={SqlSaPassword}" />
</connectionStrings>
'@ }
)

function Invoke-SyncWebSecrets {
    $obj = Read-SecretFile
    if ($null -eq $obj) { throw '凭据库不存在' }
    $sa = Unprotect-Value ([string]$obj.secrets.SqlSaPassword.value)
    $redis = Unprotect-Value ([string]$obj.secrets.RedisPassword.value)

    foreach ($t in $webTemplates) {
        $dir = if ($t.App -eq '.') { Join-Path $SiteRoot 'secrets' } else { Join-Path (Join-Path $SiteRoot $t.App) 'secrets' }
        if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
        $body = $t.Cs -replace '\{SqlSaPassword\}', $sa
        $target = Join-Path $dir 'connections.config'
        [System.IO.File]::WriteAllText($target, '<?xml version="1.0" encoding="utf-8"?>' + "`r`n" + $body, (New-Object System.Text.UTF8Encoding($false)))
        Write-Output ("  写入 " + $target)
    }

    # 根站点 appSettings（GM 签名盐 / 两个令牌）
    $rootSecrets = Join-Path $SiteRoot 'secrets'
    $salt   = Unprotect-Value ([string]$obj.secrets.GmSignSalt.value)
    $dlTok  = Unprotect-Value ([string]$obj.secrets.DlToken.value)
    $payTok = Unprotect-Value ([string]$obj.secrets.PayToken.value)
    $qcTok  = Unprotect-Value ([string]$obj.secrets.QcToken.value)
    $appBody = @"
<appSettings>
    <add key="GmSignSalt" value="$salt" />
    <add key="DlToken" value="$dlTok" />
    <add key="PayToken" value="$payTok" />
    <add key="QcToken" value="$qcTok" />
</appSettings>
"@
    $appTarget = Join-Path $rootSecrets 'appsettings.config'
    [System.IO.File]::WriteAllText($appTarget, '<?xml version="1.0" encoding="utf-8"?>' + "`r`n" + $appBody, (New-Object System.Text.UTF8Encoding($false)))
    Write-Output ("  写入 " + $appTarget)

    # webshop appSettings（redis）
    $shopSecrets = Join-Path (Join-Path $SiteRoot 'webshop') 'secrets'
    $redisBody = @"
<appSettings>
        <add key="redisConnectionString" value="127.0.0.1:8379,password=$redis" />
</appSettings>
"@
    $redisTarget = Join-Path $shopSecrets 'appsettings.config'
    [System.IO.File]::WriteAllText($redisTarget, '<?xml version="1.0" encoding="utf-8"?>' + "`r`n" + $redisBody, (New-Object System.Text.UTF8Encoding($false)))
    Write-Output ("  写入 " + $redisTarget)
}

if ($Init)          { Invoke-Init }
if ($Verify)        { Invoke-Verify }
if ($Show)          { Invoke-Show }
if ($Reencrypt)     { Invoke-Reencrypt }
if ($Rotate)        { Invoke-Rotate }
if ($SyncWebSecrets){ Invoke-SyncWebSecrets }
if (-not ($Init -or $Verify -or $Show -or $Reencrypt -or $Rotate -or $SyncWebSecrets)) {
    Write-Output '用法: -Init | -Verify | -Show | -Reencrypt | -Rotate -Name <条目> | -SyncWebSecrets'
}
