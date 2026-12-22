# G22 服务端 CPU 亲和性（应急补正用，平时不需要跑）
#
# 正常情况下【不用运行本脚本】：各服启动 bat 已内置 /AFFINITY，起服即自动绑核：
#   01~05 辅助服      -> core5   (0x20)
#   06 频道1          -> core3+4 (0x18)
#   07 房屋服         -> core5   (0x20)
#   08 NPC客端 频道1  -> core1+2 (0x6)
#   08b NPC客端 房屋  -> core5   (0x20)
#
# 本脚本只在「进程已跑起来但亲和性乱了」或「手工起的进程没带参数」时做一次性纠正。
# 注意必须按进程路径区分：频道服与房屋服同名 GameServer(x64).exe，两个 NPC 客端同名 ClientD.exe。
#
# core0 不分配给任何 G22 进程（留给另一台游戏服 AbioticFactor + 系统）。
# sqlservr 不绑核（实测负载 0%，绑死单核反而限制其并行查询与备份）。

$rules = @(
  @{ Match = 'GameServer64_ch1';   Mask = 0x18; Name = '频道1 GameServer' },
  @{ Match = 'GameServer64_house'; Mask = 0x20; Name = '房屋服 GameServer' },
  @{ Match = 'NpcClient_ch1';      Mask = 0x6;  Name = 'NPC客端 频道1' },
  @{ Match = 'NpcClient_house';    Mask = 0x20; Name = 'NPC客端 房屋' },
  @{ Match = 'DB_XMLServer';       Mask = 0x20; Name = 'XMLDB' },
  @{ Match = 'MessengerServer';    Mask = 0x20; Name = 'MabiMessengerServer' },
  @{ Match = 'Authenticator';      Mask = 0x20; Name = 'Authenticator_Console' },
  @{ Match = 'LoginServer64';      Mask = 0x20; Name = 'LoginServer2' },
  @{ Match = 'Coordinator64';      Mask = 0x20; Name = 'Coordinator' }
)

$names = 'GameServer(x64)', 'ClientD', 'XMLDB', 'MabiMessengerServer', 'Authenticator_Console', 'LoginServer2', 'Coordinator'
$applied = 0
$skipped = 0

foreach ($n in $names) {
  Get-Process -Name $n -ErrorAction SilentlyContinue | ForEach-Object {
    $proc = $_
    $hit = $rules | Where-Object { $proc.Path -and $proc.Path -like ('*' + $_.Match + '*') } | Select-Object -First 1
    if (-not $hit) {
      Write-Host ("SKIP {0,-22} PID {1,-7} 路径未匹配规则" -f $proc.ProcessName, $proc.Id)
      $skipped++
      return
    }
    try {
      $proc.ProcessorAffinity = [IntPtr]$hit.Mask
      Write-Host ("OK   {0,-22} PID {1,-7} -> 0x{2}  ({3})" -f $proc.ProcessName, $proc.Id, [Convert]::ToString($hit.Mask, 16), $hit.Name)
      $applied++
    } catch {
      Write-Host ("FAIL {0,-22} PID {1,-7} {2}" -f $proc.ProcessName, $proc.Id, $_.Exception.Message)
      $skipped++
    }
  }
}

Write-Host ''
Write-Host ("完成：成功 {0} 个，跳过 {1} 个。" -f $applied, $skipped)
Write-Host '--- 回读 ---'
foreach ($n in $names) {
  Get-Process -Name $n -ErrorAction SilentlyContinue | ForEach-Object {
    Write-Host ("  {0,-22} PID {1,-7} 0x{2}" -f $_.ProcessName, $_.Id, [Convert]::ToString([int]$_.ProcessorAffinity, 16))
  }
}
