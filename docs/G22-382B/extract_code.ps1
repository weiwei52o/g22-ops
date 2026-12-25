# G22-382 代码审查取证：从生产页按行号抽取关键片段（只读，不含任何凭据）
$ErrorActionPreference = 'Stop'
$ev = '<DEPLOY-ROOT>\G22-382B\EVIDENCE'
$gm = '<SERVER-ROOT>\wwwroot\web\gm'
$out = New-Object System.Collections.Generic.List[string]
$out.Add('G22-382 GM 登录安全模块代码审查取证  ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$out.Add('说明：以下为生产页原文按行号抽取，仅用于审计定位；不含口令、Cookie、Token 明文。')
$rules = @{
  'default.aspx' = @(
    @{ n = 'AllowClean/IpAllowed（白名单解析 + fail-closed）'; from = 61; to = 93 },
    @{ n = 'LogSafe/GmAuthLog（审计字段清洗 + 双落点）'; from = 103; to = 134 },
    @{ n = 'Same/Token/Authed（口令比较与会话凭据）'; from = 94; to = 102 },
    @{ n = '锁核心：常量与路径'; from = 245; to = 262 },
    @{ n = '锁核心：IP 归一与回环豁免'; from = 264; to = 275 },
    @{ n = '锁核心：读（损坏判定）'; from = 284; to = 313 },
    @{ n = '锁核心：写（原子替换 + 200 条上限）'; from = 316; to = 343 },
    @{ n = '锁核心：查锁 / 记失败 / 清零'; from = 346; to = 418 },
    @{ n = '登录处理（锁定→比对→清零/计数→审计）'; from = 436; to = 459 }
  )
  'dl.aspx' = @(
    @{ n = 'dl 登录处理（同源锁定 + Cookie 7 天）'; from = 512; to = 539 }
  )
  'dlzip.aspx' = @(
    @{ n = 'dlzip 三态（无 Cookie 不计数 / 错 Cookie 计数 / 通过清零）'; from = 349; to = 372 }
  )
}
foreach ($f in $rules.Keys) {
  $L = ([IO.File]::ReadAllText((Join-Path $gm $f), [Text.Encoding]::UTF8)) -split "`r?`n"
  $out.Add('')
  $out.Add('======== ' + $f + ' （共 ' + $L.Count + ' 行） ========')
  foreach ($r in $rules[$f]) {
    $out.Add('---- ' + $r.n + '  [' + $r.from + '-' + $r.to + '] ----')
    for ($i = $r.from - 1; $i -lt [Math]::Min($r.to, $L.Count); $i++) { $out.Add(('{0,5}: {1}' -f ($i + 1), $L[$i].TrimEnd())) }
  }
}
$out -join "`r`n" | Set-Content -LiteralPath (Join-Path $ev '05-code-review.txt') -Encoding utf8
