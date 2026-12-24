param([string]$Root = 'D:\G22_CENTER')
$ErrorActionPreference = 'Stop'
[System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)
$root = "$Root\01_Server\Production\GameServer64_ch1\data\script"
function Read-Mint([string]$p) {
  $b = [IO.File]::ReadAllBytes($p)
  if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { return [Text.Encoding]::Unicode.GetString($b, 2, $b.Length - 2) }
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { return [Text.Encoding]::UTF8.GetString($b, 3, $b.Length - 3) }
  try { return (New-Object System.Text.UTF8Encoding($false, $true)).GetString($b) } catch { return [Text.Encoding]::GetEncoding(949).GetString($b) }
}
$ids = @('50002014', '50002015', '30000012', '40101001', '40101002', '50100102', '40000043')
$res = New-Object System.Collections.Generic.List[object]
foreach ($f in Get-ChildItem -LiteralPath $root -Recurse -File -Filter *.mint) {
  $lines = (Read-Mint $f.FullName) -split "`n"
  for ($i = 0; $i -lt $lines.Count; $i++) {
    foreach ($id in $ids) {
      if ($lines[$i].Contains($id)) {
        $res.Add([pscustomobject]@{ id = $id; 文件 = $f.FullName.Replace("$root\", ''); 行 = $i + 1; 语句 = ($lines[$i].Trim() -replace '\s+', ' ') })
        break
      }
    }
  }
}
$res | Export-Csv -LiteralPath 'D:\G22_CENTER\06_Documentation\G22-317\_work\id_refs.csv' -NoTypeInformation -Encoding utf8
$res | Group-Object id | Sort-Object Name | ForEach-Object { "{0,-10} 行 {1,4}  文件 {2}" -f $_.Name, $_.Count, (($_.Group.文件 | Sort-Object -Unique).Count) }
$res | Where-Object { $_.id -in @('50002014', '50002015') } | ForEach-Object { "{0} {1}:{2}  {3}" -f $_.id, $_.文件, $_.行, $_.语句 }
