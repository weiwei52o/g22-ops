# G22-452R-2 verify_posttag.ps1 —— R2 提交+tag 推送后的四路终态复核
param([string]$TagName='g22-452-final-r3',[string]$GhIp='140.82.112.3',[switch]$NoLog)
$ErrorActionPreference = 'Continue'
$Root = Split-Path -Parent $PSScriptRoot
$Repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$Git  = 'C:\Program Files\Git\cmd\git.exe'
$E5   = Join-Path $Root ('evidence\E05b_post_tag_verify_' + $TagName + '.txt')
$log  = Join-Path $Root 'CHECK.log'

$R = New-Object System.Collections.Generic.List[object]
function Add-Result([string]$n,[bool]$ok,[string]$d){ $R.Add([pscustomobject]@{ Name=$n; Ok=$ok; Detail=$d }) }

$head = (& $Git -C $Repo rev-parse HEAD).Trim()
$r2   = (& $Git -C $Repo rev-parse "$TagName^{commit}").Trim()
$r1   = (& $Git -C $Repo rev-parse 'g22-452-final-r1^{commit}').Trim()
$r0   = (& $Git -C $Repo rev-parse 'g22-452-final^{commit}').Trim()

$om = (& $Git -C $Repo ls-remote origin refs/heads/main).Split("`t")[0]
$gm = (& $Git -C $Repo -c http.version=HTTP/1.1 -c ("http.curloptResolve=github.com:443:" + $GhIp) ls-remote github refs/heads/main).Split("`t")[0]
$ot = (& $Git -C $Repo ls-remote origin "refs/tags/$TagName").Split("`t")[0]
$gt = (& $Git -C $Repo -c http.version=HTTP/1.1 -c ("http.curloptResolve=github.com:443:" + $GhIp) ls-remote github "refs/tags/$TagName").Split("`t")[0]

Add-Result "tag $TagName = HEAD" ($r2 -eq $head) "r2=$r2 HEAD=$head"
Add-Result "HEAD = origin/main（Gitea）" ($head -eq $om) "origin=$om"
Add-Result "HEAD = github/main（Public 镜像）" ($head -eq $gm) "github=$gm"
Add-Result "双端 tag r2 = HEAD" (($ot -eq $head) -and ($gt -eq $head)) "origin=$ot github=$gt"
Add-Result "旧 tag g22-452-final 未被移动（ed2b067）" ($r0 -eq 'ed2b067183ccf69538bfb55b0adf412f5bafc2f7') "tag=$r0"
Add-Result "旧 tag g22-452-final-r1 未被移动（99264b7）" ($r1 -eq '99264b73b9d666a16d9a60faf004662c9fee00b5') "tag=$r1"

# GitHub API（含最终一致重试，但重试次数与每次结果都记录，不掩盖滞后）
function Get-Api([string]$url){
  try { $x = Invoke-RestMethod -Uri $url -Headers @{'User-Agent'='g22-452r2-audit';'Cache-Control'='no-cache'} -TimeoutSec 30; return $x.object.sha }
  catch { return ('ERR:' + $_.Exception.Message) }
}
$apiMain=''; $apiTag=''; $apiCommit=''; $trace=@()
for($i=1; $i -le 5; $i++){
  $apiMain   = Get-Api 'https://api.github.com/repos/weiwei52o/g22-ops/git/ref/heads/main'
  $apiTag    = Get-Api 'https://api.github.com/repos/weiwei52o/g22-ops/git/ref/tags/'
  try { $c = Invoke-RestMethod -Uri 'https://api.github.com/repos/weiwei52o/g22-ops/commits/main' -Headers @{'User-Agent'='g22-452r2-audit';'Cache-Control'='no-cache'} -TimeoutSec 30; $apiCommit = $c.sha } catch { $apiCommit = 'ERR:' + $_.Exception.Message }
  $trace += ("try{0}: main={1} tag={2} commit={3}" -f $i, $apiMain.Substring(0,[Math]::Min(7,$apiMain.Length)), $apiTag.Substring(0,[Math]::Min(7,$apiTag.Length)), $apiCommit.Substring(0,[Math]::Min(7,$apiCommit.Length)))
  if(($apiMain -eq $head) -and ($apiCommit -eq $head) -and ($apiTag -eq $head)){ break }
  Start-Sleep -Seconds 10
}
Add-Result "GitHub API ref/heads/main = HEAD" ($apiMain -eq $head) "api=$apiMain"
Add-Result "GitHub API ref/tags/$TagName = HEAD" ($apiTag -eq $head) "api=$apiTag"
Add-Result "GitHub API commits/main = HEAD" ($apiCommit -eq $head) "api=$apiCommit"

$dirty = ((& $Git -C $Repo status --porcelain -- docs) -join ';')
Add-Result "docs 工作区干净" ($dirty -eq '') "dirty=$dirty"
$files = (& $Git -C $Repo show --stat --oneline HEAD) -join "`n"
Add-Result "本次提交仅含 G22-452 / G22-452R-2 文档" (($files -match 'docs/G22-452') -and ($files -match 'docs/G22-452R-2') -and (-not ($files -match 'Production|\.bat'))) ''

$pass = @($R | Where-Object { $_.Ok }).Count
$fail = @($R | Where-Object { -not $_.Ok }).Count
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine("G22-452R-2 POST-TAG VERIFY  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  HEAD=$head")
[void]$sb.AppendLine("仓库: $Repo")
[void]$sb.AppendLine('--------------------------------------------------------------')
foreach($r in $R){
  $m = if($r.Ok){'PASS'}else{'FAIL'}
  [void]$sb.AppendLine(("{0,-5} {1,-52} {2}" -f $m,$r.Name,$r.Detail))
}
[void]$sb.AppendLine('--------------------------------------------------------------')
[void]$sb.AppendLine("API 轮询轨迹（每次尝试的 7 位 SHA）：")
foreach($t in $trace){ [void]$sb.AppendLine("  $t") }
[void]$sb.AppendLine('--------------------------------------------------------------')
$verdict = if($fail -eq 0){'POST-TAG VERIFY PASS'}else{'POST-TAG VERIFY FAIL'}
[void]$sb.AppendLine("RESULT  $verdict  PASS=$pass  FAIL=$fail  exit=$(if($fail -eq 0){0}else{1})")
[void]$sb.AppendLine('--------------------------------------------------------------')
$text = $sb.ToString()
Write-Host $text
Set-Content -LiteralPath $E5 -Value $text -Encoding UTF8
if(-not $NoLog){
  $block = "`r`n==============================================================`r`n" + $text
  [IO.File]::AppendAllText($log,$block,(New-Object System.Text.UTF8Encoding($false)))
}
if($fail -eq 0){ exit 0 } else { exit 1 }
