# G22-452R verify_posttag.ps1 —— 提交+推送+打 tag 之后的终态四路复核
# 必须在补正提交与 tag g22-452-final-r1 推送完成后再执行；输出落 evidence\E05 并追加 CHECK.log
param([switch]$NoLog)
$ErrorActionPreference = 'Continue'
$Root = Split-Path -Parent $PSScriptRoot
$Repo = 'D:\G22_CENTER\04_Repository\g22-ops'
$Git  = 'C:\Program Files\Git\cmd\git.exe'
$E5   = Join-Path $Root 'evidence\E05_post_tag_verify.txt'
$log  = Join-Path $Root 'CHECK.log'
$GhCmd = '-c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.114.3'

$R = New-Object System.Collections.Generic.List[object]
function Add-Result([string]$n,[bool]$ok,[string]$d){ $R.Add([pscustomobject]@{ Name=$n; Ok=$ok; Detail=$d }) }

$head = (& $Git -C $Repo rev-parse HEAD).Trim()
$r1   = (& $Git -C $Repo rev-parse 'g22-452-final-r1^{commit}').Trim()
$old  = (& $Git -C $Repo rev-parse 'g22-452-final^{commit}').Trim()

# 1 四路引用
$om   = (& $Git -C $Repo ls-remote origin refs/heads/main).Split("`t")[0]
$gm   = (& $Git -C $Repo -c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.114.3 ls-remote github refs/heads/main).Split("`t")[0]
$ot   = (& $Git -C $Repo ls-remote origin 'refs/tags/g22-452-final-r1').Split("`t")[0]
$gt   = (& $Git -C $Repo -c http.version=HTTP/1.1 -c http.curloptResolve=github.com:443:140.82.114.3 ls-remote github 'refs/tags/g22-452-final-r1').Split("`t")[0]

Add-Result "tag g22-452-final-r1 指向 HEAD" ($r1 -eq $head) "r1=$r1 HEAD=$head"
Add-Result "HEAD = origin/main（Gitea）" ($head -eq $om) "origin=$om"
Add-Result "HEAD = github/main（Public 镜像）" ($head -eq $gm) "github=$gm"
Add-Result "双端 tag = HEAD" (($ot -eq $head) -and ($gt -eq $head)) "origin=$ot github=$gt"
Add-Result "旧 tag g22-452-final 未被覆盖（仍 ed2b067）" ($old -eq 'ed2b067183ccf69538bfb55b0adf412f5bafc2f7') "old=$old"

# 2 GitHub API 独立旁证
$apiMain = ''; $apiTag = ''; $apiCommit = ''
try {
  $a = Invoke-RestMethod -Uri 'https://api.github.com/repos/weiwei52o/g22-ops/git/ref/heads/main' -Headers @{'User-Agent'='g22-452r-audit'} -TimeoutSec 30
  $apiMain = $a.object.sha
} catch { $apiMain = 'ERR:' + $_.Exception.Message }
try {
  $b = Invoke-RestMethod -Uri 'https://api.github.com/repos/weiwei52o/g22-ops/git/ref/tags/g22-452-final-r1' -Headers @{'User-Agent'='g22-452r-audit'} -TimeoutSec 30
  $apiTag = $b.object.sha
} catch { $apiTag = 'ERR:' + $_.Exception.Message }
try {
  $c = Invoke-RestMethod -Uri 'https://api.github.com/repos/weiwei52o/g22-ops/commits/main' -Headers @{'User-Agent'='g22-452r-audit'} -TimeoutSec 30
  $apiCommit = $c.sha
} catch { $apiCommit = 'ERR:' + $_.Exception.Message }

Add-Result "GitHub API ref/heads/main = HEAD" ($apiMain -eq $head) "api=$apiMain"
Add-Result "GitHub API ref/tags/g22-452-final-r1 = HEAD" ($apiTag -eq $head) "api=$apiTag"
Add-Result "GitHub API commits/main = HEAD" ($apiCommit -eq $head) "api=$apiCommit"

# 3 工作区与提交内容
$dirty = (& $Git -C $Repo status --porcelain -- docs) -join ';'
Add-Result "docs 工作区干净" ($dirty -eq '') "dirty=$dirty"
$files = (& $Git -C $Repo show --stat --oneline HEAD) -join "`n"
Add-Result "本次提交仅含 G22-452 与 G22-452R 文档" (($files -match 'docs/G22-452') -and ($files -match 'docs/G22-452R') -and (-not ($files -match 'Production|\.bat'))) ''

# 输出
$pass = @($R | Where-Object { $_.Ok }).Count
$fail = @($R | Where-Object { -not $_.Ok }).Count
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine("G22-452R POST-TAG VERIFY  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  HEAD=$head")
[void]$sb.AppendLine("仓库: $Repo")
[void]$sb.AppendLine('--------------------------------------------------------------')
foreach($r in $R){
  $mark = if($r.Ok){'PASS'}else{'FAIL'}
  [void]$sb.AppendLine(("{0,-5} {1,-52} {2}" -f $mark, $r.Name, $r.Detail))
}
[void]$sb.AppendLine('--------------------------------------------------------------')
$verdict = if($fail -eq 0){'POST-TAG VERIFY PASS'}else{'POST-TAG VERIFY FAIL'}
[void]$sb.AppendLine("RESULT  $verdict  PASS=$pass  FAIL=$fail  exit=$(if($fail -eq 0){0}else{1})")
[void]$sb.AppendLine('--------------------------------------------------------------')
$text = $sb.ToString()
Write-Host $text
Set-Content -LiteralPath $E5 -Value $text -Encoding UTF8
if(-not $NoLog){
  $block = "`r`n==============================================================`r`n" + $text
  [IO.File]::AppendAllText($log, $block, (New-Object System.Text.UTF8Encoding($false)))
}
if($fail -eq 0){ exit 0 } else { exit 1 }
