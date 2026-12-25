# G22-382 三端 HEAD 只读核对（提交前）
$ErrorActionPreference = 'Continue'
$out = New-Object System.Collections.Generic.List[string]
$out.Add('G22-382 三端 HEAD 核对（提交前基线）  ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
$git = 'C:\Program Files\Git\cmd\git.exe'
$repo = '<REPO-ROOT>'
$out.Add('  本地 HEAD      = ' + (& $git -C $repo rev-parse HEAD))
$out.Add('  本地 状态      = ' + ((& $git -C $repo status --porcelain) -join ' ; '))
$inp = "protocol=http`nhost=<GITEA-HOST>:3000`npath=wenwen/g22-ops.git`n`n"
$cred = $inp | & $git credential fill 2>$null
$u = ($cred | Where-Object { $_ -like 'username=*' }) -replace '^username=', ''
$p = ($cred | Where-Object { $_ -like 'password=*' }) -replace '^password=', ''
$h = @{ Authorization = 'Basic ' + [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("$u`:$p")) }
try { $b = Invoke-RestMethod -Uri 'http://<GITEA-HOST>:3000/api/v1/repos/wenwen/g22-ops/branches/main' -Headers $h -TimeoutSec 20; $out.Add('  Gitea main     = ' + $b.commit.id) } catch { $out.Add('  Gitea main     = ERR ' + $_.Exception.Message) }
try {
  $m = Invoke-RestMethod -Uri 'http://<GITEA-HOST>:3000/api/v1/repos/wenwen/g22-ops/push_mirrors' -Headers $h -TimeoutSec 20
  foreach ($x in $m) { $out.Add('  push_mirror    = remote=' + $x.remote_address + ' last_update=' + $x.last_update + ' last_error=' + $x.last_error) }
} catch { $out.Add('  push_mirror    = ERR ' + $_.Exception.Message) }
try {
  $g = Invoke-RestMethod -Uri 'https://api.github.com/repos/weiwei52o/g22-ops/commits/main' -Headers @{ 'User-Agent' = 'g22-audit' } -TimeoutSec 25
  $out.Add('  GitHub main    = ' + $g.sha + '  (' + $g.commit.message.Split("`n")[0] + ')')
} catch { $out.Add('  GitHub main    = ERR ' + $_.Exception.Message) }
$out -join "`r`n" | Set-Content -LiteralPath '<DEPLOY-ROOT>\G22-382B\EVIDENCE\06-three-heads-precommit.txt' -Encoding utf8
