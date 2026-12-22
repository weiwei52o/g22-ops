$srcs = @('GameServer','Coordinator','LoginServer','Authenticator','MessengerServer','HouseServer','AuctionServer','XmlDb','XMLDB','NpcClient')
foreach($s in $srcs){ if(-not [System.Diagnostics.EventLog]::SourceExists($s)){ try { New-EventLog -LogName Application -Source $s -ErrorAction Stop } catch {} } }
if(-not [System.Diagnostics.EventLog]::Exists('MabiEventLog')){ New-EventLog -LogName MabiEventLog -Source MabiEventLog }
'OK' | Set-Content 'D:\g22\_tools\evt_done.txt'
