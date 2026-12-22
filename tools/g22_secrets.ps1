<#
    G22 统一凭据读取（正式环境）
    ------------------------------------------------------------------
    用途：让脚本/配置不再自带明文口令，改为从库外凭据库读取。

    凭据库位置：D:\g22\_secrets\g22.secrets.json
      - 该目录 ACL 仅 本机账户 / SYSTEM / Administrators 可读
      - 值以 DPAPI（按用户）加密存放，前缀 dpapi:
      - 该文件永远不进 Git

    典型用法：
        . (Join-Path $PSScriptRoot 'g22_secrets.ps1')
        $pwd   = Get-G22Secret -Name SqlSaPassword
        $conn  = New-G22ConnectionString -Database mabinogi
        $ok    = Test-G22SecretLibrary

    约定：本文件只读凭据库，不写；写操作一律走 g22_secrets_admin.ps1
#>

$script:G22SecretStorePath = 'D:\g22\_secrets\g22.secrets.json'
$script:G22SecretStoreRaw  = $null
$script:G22SecretCache     = @{}

function Get-G22SecretStorePath {
    return $script:G22SecretStorePath
}

function Get-G22SecretStore {
    if ($null -ne $script:G22SecretStoreRaw) { return $script:G22SecretStoreRaw }
    $p = $script:G22SecretStorePath
    if (-not (Test-Path -LiteralPath $p)) {
        throw "G22 凭据库不存在：$p 。请用运行该脚本的账户执行：g22_secrets_admin.ps1 -Init"
    }
    $json = Get-Content -LiteralPath $p -Raw -Encoding UTF8
    try { $obj = $json | ConvertFrom-Json } catch { throw "G22 凭据库 JSON 解析失败：$p -> $($_.Exception.Message)" }
    if ($null -eq $obj.secrets) { throw "G22 凭据库缺少 secrets 节点：$p" }
    $script:G22SecretStoreRaw = $obj
    return $obj
}

function Get-G22Secret {
    param([Parameter(Mandatory = $true)][string]$Name)

    if ($script:G22SecretCache.ContainsKey($Name)) { return $script:G22SecretCache[$Name] }

    $store = Get-G22SecretStore
    $node  = $store.secrets.$Name
    if ($null -eq $node) { throw "G22 凭据库未定义项：$Name" }

    $raw = [string]$node.value
    $plain = $null

    if ($raw.StartsWith('dpapi:')) {
        $hex = $raw.Substring(6)
        try {
            $sec = ConvertTo-SecureString -String $hex
            $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
            try { $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) }
            finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
        } catch {
            throw ("G22 凭据 $Name 无法用当前账户（" + $env:USERDOMAIN + "\" + $env:USERNAME + "）解密。" +
                   "DPAPI 按用户加密：换账户运行前须用该账户执行 g22_secrets_admin.ps1 -Reencrypt。")
        }
    }
    elseif ($raw.StartsWith('plain:')) {
        $plain = $raw.Substring(6)
    }
    else {
        throw "G22 凭据 $Name 的存储格式无法识别（应以 dpapi: 或 plain: 开头）"
    }

    if ([string]::IsNullOrEmpty($plain)) { throw "G22 凭据 $Name 解出空值" }

    $script:G22SecretCache[$Name] = $plain
    return $plain
}

function Get-G22SqlPassword {
    return (Get-G22Secret -Name 'SqlSaPassword')
}

function New-G22ConnectionString {
    param(
        [string]$Database = 'mabinogi',
        [string]$Server   = '127.0.0.1',
        [int]$Port        = 1433
    )
    $pwd = Get-G22Secret -Name 'SqlSaPassword'
    # 连接串里 ; " ' 会截断/破坏串，出现即说明凭据库被写坏
    if ($pwd -match '[;"'']') { throw 'G22 sa 口令含连接串非法字符（; " 或 单引号），拒绝拼装连接串' }
    return "Server=$Server,$Port;Database=$Database;User Id=sa;Password=$pwd;TrustServerCertificate=True"
}

function Test-G22SecretLibrary {
    <# 只做"能不能读、能不能解密、是不是空"的体检，不返回任何口令值 #>
    $store = Get-G22SecretStore
    $rows = @()
    foreach ($p in $store.secrets.PSObject.Properties) {
        $state = 'OK'
        $len = 0
        try {
            $v = Get-G22Secret -Name $p.Name
            $len = $v.Length
        } catch {
            $state = 'FAIL: ' + $_.Exception.Message
        }
        $rows += [pscustomobject]@{ Name = $p.Name; Length = $len; State = $state }
    }
    return $rows
}
