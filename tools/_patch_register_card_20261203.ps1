$ErrorActionPreference='Stop'
$p = 'D:\g22\_newshop\server\wwwroot\web\Register\Register.aspx'
$enc = New-Object System.Text.UTF8Encoding($true)
$txt = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)

$old = "                        tx.Commit();"
$new = @'
                        // 只送 1 张角色卡（人类卡，建角时种族随便选），其它一律不送
                        string sqlCard = "INSERT INTO [mabi_shop].dbo.shop_charactercard (id, tid, type, status, created) VALUES (@id, NEWID(), '100_1002', 0, GETDATE())";
                        using (SqlCommand insCard = new SqlCommand(sqlCard, conn, tx))
                        {
                            insCard.Parameters.AddWithValue("@id", id);
                            insCard.ExecuteNonQuery();
                        }
                        tx.Commit();
'@

if($txt -notmatch [regex]::Escape($old)){ throw 'anchor not found' }
$count = ([regex]::Matches($txt, [regex]::Escape($old))).Count
if($count -ne 1){ throw "anchor count = $count" }
$txt = $txt.Replace($old, $new)
[System.IO.File]::WriteAllText($p, $txt, $enc)
$bytes = [System.IO.File]::ReadAllBytes($p)
Write-Output ("BOM: " + ($bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF))
Write-Output ("size: " + $bytes.Length)
