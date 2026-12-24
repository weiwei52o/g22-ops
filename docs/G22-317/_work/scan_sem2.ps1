param(
  [string]$Root = 'D:\G22_CENTER',
  [string]$OutDir = 'D:\G22_CENTER\06_Documentation\G22-317\_work'
)
$ErrorActionPreference = 'Stop'
[System.Text.Encoding]::RegisterProvider([System.Text.CodePagesEncodingProvider]::Instance)
New-Item -ItemType Directory -Path $OutDir -Force | Out-Null

$root = "$Root\01_Server\Production\GameServer64_ch1\data\script"
function Read-Mint([string]$p) {
  $b = [IO.File]::ReadAllBytes($p)
  if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { return [Text.Encoding]::Unicode.GetString($b, 2, $b.Length - 2) }
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { return [Text.Encoding]::UTF8.GetString($b, 3, $b.Length - 3) }
  try { return (New-Object System.Text.UTF8Encoding($false, $true)).GetString($b) }
  catch { return [Text.Encoding]::GetEncoding(949).GetString($b) }
}

$win = New-Object System.Collections.Generic.List[object]
$invMsg = New-Object System.Collections.Generic.List[object]
foreach ($f in Get-ChildItem -LiteralPath $root -Recurse -File -Filter *.mint) {
  $lines = (Read-Mint $f.FullName) -split "`n"
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match 'AddItemEx\s*\(') {
      for ($k = $i + 1; $k -le [Math]::Min($i + 3, $lines.Count - 1); $k++) {
        if ($lines[$k] -match '\.\s*IsNull\s*\(\s*\)') {
          $win.Add([pscustomobject]@{
              文件 = $f.FullName.Replace("$root\", '')
              行   = $i + 1
              建  = ($lines[$i].Trim() -replace '\s+', ' ')
              判  = ($lines[$k].Trim() -replace '\s+', ' ')
              距  = $k - $i
            })
          break
        }
      }
    }
    if ($lines[$i] -match '인벤|背包|가방') {
      $invMsg.Add([pscustomobject]@{ 文件 = $f.FullName.Replace("$root\", ''); 行 = $i + 1; 文本 = ($lines[$i].Trim() -replace '\s+', ' ') })
    }
  }
}
$win | Export-Csv -LiteralPath "$OutDir\additem_then_isnull.csv" -NoTypeInformation -Encoding utf8
$invMsg | Export-Csv -LiteralPath "$OutDir\inventory_msg.csv" -NoTypeInformation -Encoding utf8
Write-Host ("AddItemEx 后 3 行内 IsNull 的窗口: {0}" -f $win.Count)
Write-Host ("含 인벤/背包/가방 的行: {0}（文件 {1}）" -f $invMsg.Count, ($invMsg.文件 | Sort-Object -Unique).Count)
Write-Host '--- 前 25 个窗口 ---'
$win | Select-Object -First 25 | ForEach-Object { "[{0}:{1}] +{2}`n   建: {3}`n   判: {4}" -f $_.文件, $_.行, $_.距, $_.建, $_.判 }
