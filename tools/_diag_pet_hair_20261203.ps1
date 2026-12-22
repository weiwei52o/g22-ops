$ErrorActionPreference='Continue'
$W='D:\g22\_newshop\server\wwwroot\web'
Write-Output '=== 1. 线上版本 ==='
Write-Output ([IO.File]::ReadAllText((Join-Path $W 'Launcher\version.txt'),[Text.Encoding]::UTF8).Trim())
$ft=[IO.File]::ReadAllLines((Join-Path $W 'Launcher\files.txt'),[Text.Encoding]::UTF8)
Write-Output '--- files.txt 里 selectcolor 相关 ---'
$ft | Where-Object { $_ -like '*selectcolor*' } | ForEach-Object { Write-Output ('  ' + $_) }

Write-Output ''
Write-Output '=== 2. 所有 selectcolor 文件与 y 值 ==='
$roots=@((Join-Path $W 'updates'),'D:\MabinogiPotato','D:\g22\_extract_client\Mabinogi')
foreach($r in $roots){
  Write-Output ("-- $r")
  Get-ChildItem -LiteralPath $r -Recurse -Filter 'selectcolor.xml' -ErrorAction SilentlyContinue | ForEach-Object {
    $t=[IO.File]::ReadAllText($_.FullName,[Text.Encoding]::UTF8)
    $m=[regex]::Matches($t,'y\s*=\s*"(\d+)"') | Select-Object -First 2
    $ys=($m | ForEach-Object { $_.Groups[1].Value }) -join ','
    $h=(Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash.Substring(0,12)
    Write-Output ("   {0}  {1}B  sha={2}  y={3}" -f $_.FullName.Replace($r,'.'),$_.Length,$h,$ys)
  }
}

Write-Output ''
Write-Output '=== 3. 宠物卡面图标检查（客户端表 561 条）==='
$pet='D:\MabinogiPotato\data\db\pet\PetRaceDesc.xml'
$t=[IO.File]::ReadAllText($pet,[Text.Encoding]::Unicode)
$entries=[regex]::Matches($t,'<PetRaceDesc[^>]*>')
$none=0;$miss=0;$okc=0;$missingList=@();$emptyList=@()
foreach($e in $entries){
  $s=$e.Value
  $id=[regex]::Match($s,'ID\s*=\s*"(\d+)"').Groups[1].Value
  $ci=[regex]::Match($s,'Card_Icon\s*=\s*"([^"]*)"').Groups[1].Value
  if([string]::IsNullOrWhiteSpace($ci)){ $none=$none+1; $emptyList += $id; continue }
  $f=Join-Path 'D:\MabinogiPotato\data\gfx\image' $ci
  if(Test-Path -LiteralPath $f){ $okc=$okc+1 } else { $miss=$miss+1; $missingList += ($id+'='+$ci) }
}
Write-Output ("条目 {0}: 有图 {1} / 空Card_Icon {2} / 指向文件不存在 {3}" -f $entries.Count,$okc,$none,$miss)
Write-Output ('空 Card_Icon 的 ID(前50): ' + (($emptyList | Select-Object -First 50) -join ','))
Write-Output ('文件不存在的(前20): ' + (($missingList | Select-Object -First 20) -join ' | '))

Write-Output ''
Write-Output '=== 4. 最近启动器同步日志 ==='
Get-ChildItem 'D:\g22\_audit' -Filter 'launcher_*.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 5 Name,Length,LastWriteTime | Format-Table -AutoSize | Out-String -Width 160
