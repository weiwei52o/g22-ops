# G22-464 make_manifest : 候选件修订清单（生产原件 / G22-463 v1 / G22-464 v2）
$ErrorActionPreference = 'Stop'
$prod = 'D:\G22_CENTER\01_Server\Production'
$out  = 'D:\G22_CENTER\07_Deploy\G22-464'
$v1   = 'D:\G22_CENTER\07_Deploy\G22-463\candidate'

function Info([string]$p, [string]$role, [string]$sys, [string]$label) {
  $b = [IO.File]::ReadAllBytes($p)
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { $enc='UTF-8'; $bom='EF BB BF'; $t=[Text.Encoding]::UTF8.GetString($b,3,$b.Length-3) }
  elseif ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { $enc='UTF-16LE'; $bom='FF FE'; $t=[Text.Encoding]::Unicode.GetString($b,2,$b.Length-2) }
  else { $enc='UTF-8(no BOM)'; $bom=''; $t=[Text.Encoding]::UTF8.GetString($b) }
  return [pscustomobject]@{
    role = $role
    system = $sys
    label = $label
    path = $p
    bytes = $b.Length
    encoding = $enc
    bom = $bom
    crlf = ([regex]::Matches($t,"`r`n")).Count
    bare_lf = ([regex]::Matches($t,"(?<!`r)`n")).Count
    sha256 = (Get-FileHash -Algorithm SHA256 -LiteralPath $p).Hash
    mtime = (Get-Item -LiteralPath $p).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
  }
}

$rows = @()
foreach ($sys in @('ch1','house')) {
  $rows += Info "$prod\GameServer64_$sys\data\script\dungeon2\comReward.mint" '生产原件(PRODUCTION)' $sys 'data\script\dungeon2\comReward.mint'
  $rows += Info "$out\candidate_r2\$sys\comReward.mint" '修订候选(R2)' $sys 'candidate_r2\comReward.mint'
  $rows += Info "$v1\$sys\comReward.mint" '上轮候选(R1-463)' $sys 'G22-463\candidate\comReward.mint'
  $rows += Info "$prod\GameServer64_$sys\data\script\Event\prop_event.mint" '生产原件(PRODUCTION)' $sys 'data\script\Event\prop_event.mint'
  $rows += Info "$out\candidate_r2\$sys\prop_event.mint" '修订候选(R2)' $sys 'candidate_r2\prop_event.mint'
  $rows += Info "$v1\$sys\prop_event.mint" '上轮候选(R1-463)' $sys 'G22-463\candidate\prop_event.mint'
}
$rows | Sort-Object system, label, role | Export-Csv -Path "$out\P1_CANDIDATE_REVISION_MANIFEST.csv" -NoTypeInformation -Encoding UTF8
$rows | Sort-Object system, label, role | Format-Table -AutoSize role,system,bytes,encoding,crlf,bare_lf | Out-String -Width 140
$rows | Where-Object { $_.role -eq '修订候选(R2)' } | ForEach-Object { Write-Host ($_.sha256 + '  ' + $_.system + '  ' + $_.label) }
