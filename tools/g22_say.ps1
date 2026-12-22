param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Text,

    # 可选：公告里「涂鸦聊天」点开要打开的地址（http/https）。
    # 不填 = 自动取 UiUpload/visual-chat 下最新一张涂鸦图。
    [Parameter(Position = 1)]
    [string]$Url = ''
)

# G22 全服公告：写进消息服目录的命令文件，watcher 1.5 秒内取走并下发。
# 命令文件格式：第一行=正文，第二行=链接地址（可省略）。
$dir = 'D:\g22\_newshop\server\MessengerServer'
$file = Join-Path $dir '_g22_say.txt'

if (-not (Test-Path $dir)) { throw "消息服目录不存在: $dir" }
if ([string]::IsNullOrWhiteSpace($Text)) { throw '公告内容不能为空' }

$body = $Text.Trim()
$content = if ([string]::IsNullOrWhiteSpace($Url)) { $body } else { $body + "`n" + $Url.Trim() }

[IO.File]::WriteAllText($file, $content, [Text.Encoding]::UTF8)
Start-Sleep -Seconds 4

Write-Output "已投递公告: $body"
if (-not [string]::IsNullOrWhiteSpace($Url)) { Write-Output "链接: $($Url.Trim())" }
Get-Content 'D:\g22\_logs\Messenger.log' -Tail 30 | Select-String 'G22-SAY' | Select-Object -Last 3 | ForEach-Object { $_.Line }