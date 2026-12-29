# G22-464 verify_v2 : 函数外字节一致性 + 编码/BOM/换行 + 哈希
$ErrorActionPreference = 'Stop'
$prod = 'D:\G22_CENTER\01_Server\Production'
$out  = 'D:\G22_CENTER\07_Deploy\G22-464'
$ev   = "$out\evidence"
$r2   = "$out\candidate_r2"

function Get-Enc([byte[]]$b) {
  if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { return @{ enc='utf8'; bom=3 } }
  if ($b.Length -ge 2 -and $b[0] -eq 0xFF -and $b[1] -eq 0xFE) { return @{ enc='utf16'; bom=2 } }
  return @{ enc='raw'; bom=0 }
}
function Get-Text([byte[]]$b, [int]$bom, [string]$enc) {
  if ($enc -eq 'utf8') { return [Text.Encoding]::UTF8.GetString($b, $bom, $b.Length - $bom) }
  if ($enc -eq 'utf16') { return [Text.Encoding]::Unicode.GetString($b, $bom, $b.Length - $bom) }
  return [Text.Encoding]::UTF8.GetString($b)
}
function Get-ByteOffset([string]$text, [int]$charIdx, [int]$bom, [string]$enc) {
  $sub = $text.Substring(0, $charIdx)
  if ($enc -eq 'utf8') { return $bom + [Text.Encoding]::UTF8.GetByteCount($sub) }
  if ($enc -eq 'utf16') { return $bom + [Text.Encoding]::Unicode.GetByteCount($sub) }
  return $bom + [Text.Encoding]::UTF8.GetByteCount($sub)
}
function Get-Sha([byte[]]$b) {
  $sha = [Security.Cryptography.SHA256]::Create()
  return ([BitConverter]::ToString($sha.ComputeHash($b))).Replace('-','')
}
function Compare-Bytes([byte[]]$a, [int]$ao, [byte[]]$b, [int]$bo, [int]$len) {
  for ($i = 0; $i -lt $len; $i++) { if ($a[$ao + $i] -ne $b[$bo + $i]) { return $i } }
  return $len
}

$cases = @(
  @{ name='comReward'; prod="$prod\GameServer64_ch1\data\script\dungeon2\comReward.mint"; r2="$r2\ch1\comReward.mint"; startMark='server void RewardMessage'; tailMark='server void AddSaodangData' },
  @{ name='prop_event'; prod="$prod\GameServer64_ch1\data\script\Event\prop_event.mint"; r2="$r2\ch1\prop_event.mint"; startMark='server void OnExchangeWishToGift'; tailMark=$null }
)

$lines = @()
$lines += "# G22-464 FUNCTION_EXTERNAL_EQUALITY"
$lines += "生成时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  （只读比对，未写入任何生产文件）"
$lines += ""
$rows = @()

foreach ($c in $cases) {
  $pb = [IO.File]::ReadAllBytes($c.prod)
  $rb = [IO.File]::ReadAllBytes($c.r2)
  $pe = Get-Enc $pb; $re = Get-Enc $rb
  $pt = Get-Text $pb $pe.bom $pe.enc
  $rt = Get-Text $rb $re.bom $re.enc

  $ps = $pt.IndexOf($c.startMark)
  $rs = $rt.IndexOf($c.startMark)
  if ($ps -lt 0 -or $rs -lt 0) { throw "mark missing for $($c.name)" }

  $pStart = Get-ByteOffset $pt $ps $pe.bom $pe.enc
  $rStart = Get-ByteOffset $rt $rs $re.bom $re.enc
  $preLen = [Math]::Min($pStart, $rStart)
  $preDiff = Compare-Bytes $pb 0 $rb 0 $preLen
  $preEq = ($pStart -eq $rStart) -and ($preDiff -eq $preLen)

  if ($c.tailMark) { $tailCharP = $pt.IndexOf($c.tailMark); $tailCharR = $rt.IndexOf($c.tailMark) }
  else {
    $j = $pt.IndexOf('server void', $ps + 10); $tailCharP = $j
    $k = $rt.IndexOf('server void', $rs + 10); $tailCharR = $k
  }
  $pTail = Get-ByteOffset $pt $tailCharP $pe.bom $pe.enc
  $rTail = Get-ByteOffset $rt $tailCharR $re.bom $re.enc
  $pTailLen = $pb.Length - $pTail
  $rTailLen = $rb.Length - $rTail
  $tailEq = $false; $tailDiff = -1
  if ($pTailLen -eq $rTailLen) { $tailDiff = Compare-Bytes $pb $pTail $rb $rTail $pTailLen; $tailEq = ($tailDiff -eq $pTailLen) }

  $pcrlf = ([regex]::Matches($pt, "`r`n")).Count
  $rclrf = ([regex]::Matches($rt, "`r`n")).Count
  $pv = ([regex]::Matches($pt, "(?<!`r)`n")).Count
  $rv = ([regex]::Matches($rt, "(?<!`r)`n")).Count
  $pBomBytes = ($pb[0..($pe.bom-1)] -join ',')
  $rBomBytes = ($rb[0..($re.bom-1)] -join ',')

  $lines += "== $($c.name)"
  $lines += "生产原件: $($c.prod)"
  $lines += "  bytes=$($pb.Length)  enc=$($pe.enc)  BOM=[$pBomBytes]  CRLF=$pcrlf  裸LF=$pv  SHA256=$(Get-Sha $pb)"
  $lines += "修订候选: $($c.r2)"
  $lines += "  bytes=$($rb.Length)  enc=$($re.enc)  BOM=[$rBomBytes]  CRLF=$rclrf  裸LF=$rv  SHA256=$(Get-Sha $rb)"
  $lines += "  函数首字节偏移: 生产=$pStart  候选=$rStart"
  $lines += "  【函数前】字节一致 = $preEq （比较 $preLen 字节，首个差异位置=$preDiff）"
  $lines += "  函数后（从 $($(if($c.tailMark){$c.tailMark}else{'下一个 server void'})) 起）: 生产偏移=$pTail/$pTailLen 字节  候选偏移=$rTail/$rTailLen 字节"
  $lines += "  【函数后】字节一致 = $tailEq （首个差异位置=$tailDiff；尾部 SHA256=$(if($tailEq){Get-Sha ($pb[$pTail..($pb.Length-1)])}else{'n/a'})）"
  $lines += ""

  $rows += [pscustomobject]@{
    file = $c.name
    prod_bytes = $pb.Length
    r2_bytes = $rb.Length
    prod_sha256 = (Get-Sha $pb)
    r2_sha256 = (Get-Sha $rb)
    r2_enc = $re.enc
    r2_bom = $rBomBytes
    r2_crlf = $rclrf
    r2_bare_lf = $rv
    prefix_equal = $preEq
    prefix_bytes = $preLen
    suffix_equal = $tailEq
    suffix_bytes = $pTailLen
  }
}

[IO.File]::WriteAllLines("$ev\FUNCTION_EXTERNAL_EQUALITY.txt", $lines, (New-Object Text.UTF8Encoding($false)))
$rows | Export-Csv -Path "$ev\R2_BUILD_STATS.csv" -NoTypeInformation -Encoding UTF8
$lines | ForEach-Object { Write-Host $_ }
