param([switch]$Commit)

$ErrorActionPreference = 'Stop'
$cs = "Server=127.0.0.1;Database=mabinogi;User Id=sa;Password=$g22SqlPwd;TrustServerCertificate=True;Connect Timeout=15"
$cn = New-Object System.Data.SqlClient.SqlConnection $cs
$cn.Open()
$tx = $cn.BeginTransaction()

function ExecN($sql, $params) {
    $cmd = $cn.CreateCommand()
    $cmd.Transaction = $tx
    $cmd.CommandText = $sql
    $cmd.CommandTimeout = 60
    foreach ($k in $params.Keys) {
        $cmd.Parameters.AddWithValue($k, $params[$k]) | Out-Null
    }
    return $cmd.ExecuteNonQuery()
}
function Scalar($sql) {
    $cmd = $cn.CreateCommand(); $cmd.Transaction = $tx; $cmd.CommandText = $sql; $cmd.CommandTimeout = 90
    return $cmd.ExecuteScalar()
}

$receiverId = [long]4503599627935496
$receiverName = '幽幽宝宝'
$sender = 'GM'

$items = @(
  @{cls=60010031; cnt=1; price=0;         note='1000点券礼箱'},
  @{cls=50100950; cnt=1; price=0;         note='1万点券礼箱'},
  @{cls=93848;    cnt=1; price=4000000;   note='学生时代礼包-男'},
  @{cls=93849;    cnt=1; price=10000;     note='学生时代礼包-女'},
  @{cls=92394;    cnt=1; price=40000000;  note='测试宝箱92394'},
  @{cls=92395;    cnt=1; price=200000000; note='测试宝箱92395'},
  @{cls=92396;    cnt=1; price=100000000; note='测试宝箱92396'}
)
# --- G22-250 凭据外置：口令从库外凭据库读取（D:\g22\_secrets，不入 Git） ---
if (-not (Get-Command Get-G22Secret -ErrorAction SilentlyContinue)) {
    $__g22secrets = Join-Path $PSScriptRoot 'g22_secrets.ps1'
    if (-not (Test-Path -LiteralPath $__g22secrets)) { $__g22secrets = 'D:\g22\_tools\g22_secrets.ps1' }
    . $__g22secrets
}
$g22SqlPwd = Get-G22Secret -Name 'SqlSaPassword'


$maxItem = Scalar "SELECT MAX(m) FROM (SELECT MAX(itemID) m FROM CharItemSmall UNION ALL SELECT MAX(itemID) FROM CharItemLarge UNION ALL SELECT MAX(itemID) FROM CharItemHuge UNION ALL SELECT MAX(itemID) FROM CharItemQuest UNION ALL SELECT MAX(itemID) FROM BankItemLarge UNION ALL SELECT MAX(itemID) FROM mailBoxItem) t"
$maxPost = Scalar "SELECT ISNULL(MAX(postID),0) FROM mailBoxReceive"
$baseItem = [long]$maxItem + 1000
$basePost = [long]$maxPost + 1
Write-Output "maxItemID=$maxItem -> 新起始 $baseItem ; maxPostID=$maxPost -> 新起始 $basePost"

$now = Get-Date
$i = 0
foreach ($it in $items) {
    $itemId = $baseItem + $i
    $postId = $basePost + $i
    Write-Output ("  {0}  class={1} itemID={2} postID={3}" -f $it.note, $it.cls, $itemId, $postId)
    if ($Commit) {
        ExecN @"
INSERT INTO mailBoxItem
 (receiverCharID,senderCharID,itemID,itemLoc,storedType,class,
  color_01,color_02,color_03,price,bundle,linked_pocket,figure,flag,
  durability,durability_max,origin_durability_max,attack_min,attack_max,
  wattack_min,wattack_max,balance,critical,defence,protect,effective_range,
  attack_speed,down_hit_count,experience,exp_point,upgraded,upgrade_max,
  grade,prefix,suffix,data,[option],sellingprice,expiration,update_time,
  color_05,color_06,color_07)
VALUES (@r,0,@item,3,2,@cls, 8421504,8421504,8421504,@price,@cnt,0,0,1,
  0,0,0,0,0, 0,0,0,0,0,0,0, 2,2,0,0,0,0, 0,0,0,'','',0,0,@now, 0,0,0)
"@ @{r=$receiverId; item=$itemId; cls=$it.cls; price=$it.price; cnt=[int]$it.cnt; now=$now} | Out-Null

        ExecN @"
INSERT INTO mailBoxReceive
 (receiverCharID,receiverCharName,senderCharID,senderCharName,
  itemID,itemCharge,senderMsg,sendDate,postType,location,status)
VALUES (@r,@rname,0,@sender, @item,0,@msg,@now,2,'',1)
"@ @{post=$postId; r=$receiverId; rname=$receiverName; sender=$sender; item=$itemId; msg=("测试物品：" + $it.note); now=$now} | Out-Null
    }
    $i++
}

if ($Commit) { $tx.Commit(); Write-Output '已提交' } else { $tx.Rollback(); Write-Output '预览模式，已回滚（加 -Commit 真写）' }
$cn.Close()