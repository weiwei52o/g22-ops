$ErrorActionPreference='Stop'
$root='D:\g22\_newshop\server'
$enc=[Text.Encoding]::GetEncoding(28591)
$stamp=Get-Date -Format 'yyyyMMdd_HHmmss'
$block=@(
 '',
 '; ===== 对外下发地址（域名版，2026-11-27 改） =====',
 '; 引擎把 PUBLIC_IP/PRIVATE_IP 原样下发给客户端，域名由客户端解析',
 'PUBLIC_IP = rd.343499.xyz',
 'PRIVATE_IP = rd.343499.xyz',
 '; 域名不是 IPv4 字面量，必须打开容忍开关，否则房屋服会直接崩',
 'PASS_IP_VALIDATOR = 1'
) -join "`r`n"

foreach($c in @('GameServer64_ch1','GameServer64_house')){
  $ini = Join-Path $root "$c\ServerInfo.ini"
  $b0 = [IO.File]::ReadAllBytes($ini)
  $na0 = ($b0 | Where-Object { $_ -gt 127 }).Count
  $s0 = $enc.GetString($b0)
  if($s0 -match '(?im)^\s*PUBLIC_IP\s*='){
    "$c : 已存在 PUBLIC_IP，跳过"
    continue
  }
  Copy-Item $ini ($ini + '.bak_ipdomain_' + $stamp) -Force
  $s1 = [regex]::Replace($s0, '(?im)^([ \t]*COORDINATOR_PORT[ \t]*=[ \t]*11110[^\r\n]*)(\r?\n)', ('${1}${2}' + $block + "`r`n"), 1)
  if($s1 -eq $s0){ throw "$c : 插入失败，未找到 COORDINATOR_PORT 锚点" }
  [IO.File]::WriteAllBytes($ini, $enc.GetBytes($s1))
  $b1=[IO.File]::ReadAllBytes($ini)
  $na1 = ($b1 | Where-Object { $_ -gt 127 }).Count
  "$c : $($b0.Length) B -> $($b1.Length) B, 非ASCII $na0 -> $na1"
}

'--- 改后核对 ---'
foreach($c in @('GameServer64_ch1','GameServer64_house')){
  "== $c"
  (Select-String -Path (Join-Path $root "$c\ServerInfo.ini") -Pattern 'PUBLIC_IP|PRIVATE_IP|PASS_IP_VALIDATOR|COORDINATOR_ADDRESS|SERVER_PORT ' | ForEach-Object { '   ' + $_.Line.Trim() })
}
