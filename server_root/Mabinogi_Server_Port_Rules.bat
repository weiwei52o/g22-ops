@echo off
chcp 65001 > nul
echo ==============================================
echo  洛奇服务端端口规则（按需优化版）
echo ==============================================
echo.

:: 仅需入站规则（外部→服务器）
echo 正在设置入站规则...
netsh advfirewall firewall add rule name="登录服务器端口_12021_TCP" dir=in action=allow protocol=TCP localport=12021 enable=yes description="客户端登录连接端口（仅入站）"
netsh advfirewall firewall add rule name="网页服务端口_8080_TCP" dir=in action=allow protocol=TCP localport=8080 enable=yes description="Chronicle网页功能端口（仅入站�?
netsh advfirewall firewall add rule name="网页服务端口_8081_TCP" dir=in action=allow protocol=TCP localport=8081 enable=yes description="网页备用端口（仅入站�?
netsh advfirewall firewall add rule name="网页服务端口_80_TCP" dir=in action=allow protocol=TCP localport=80 enable=yes description="PASSPORT网页服务端口（仅入站�?
netsh advfirewall firewall add rule name="登录服务主端口_21000_TCP" dir=in action=allow protocol=TCP localport=21000 enable=yes description="登录主入口端口（仅入站）"

:: 仅需出站规则（服务器→外部）
echo 正在设置仅出站规�?..
netsh advfirewall firewall add rule name="Redis服务端口_6379_TCP" dir=out action=allow protocol=TCP localport=6379 enable=yes description="游戏服务连接Redis（仅出站�?

:: 需双向规则（入�?出站�?
echo 正在设置双向通信规则...
:: 入站
netsh advfirewall firewall add rule name="协调服务器端口_11100_TCP_in" dir=in action=allow protocol=TCP localport=11100 enable=yes description="协调服务双向通信（入站）"
netsh advfirewall firewall add rule name="数据库服务器端口_13001_TCP_in" dir=in action=allow protocol=TCP localport=13001 enable=yes description="数据库响应请求（入站�?
netsh advfirewall firewall add rule name="认证服务器端口_15001_TCP_in" dir=in action=allow protocol=TCP localport=15001 enable=yes description="认证服务响应验证（入站）"
netsh advfirewall firewall add rule name="拍卖系统端口_11700_TCP_in" dir=in action=allow protocol=TCP localport=11700 enable=yes description="拍卖服务接收请求（入站）"
netsh advfirewall firewall add rule name="道具商城端口_11200_TCP_in" dir=in action=allow protocol=TCP localport=11200 enable=yes description="商城接收请求（入站）"
netsh advfirewall firewall add rule name="前端服务端口_11002_TCP_in" dir=in action=allow protocol=TCP localport=11002 enable=yes description="前端服务接收请求（入站）"
netsh advfirewall firewall add rule name="游戏服务端口_21020_TCP_in" dir=in action=allow protocol=TCP localport=21020 enable=yes description="游戏世界交互（入站）"
netsh advfirewall firewall add rule name="游戏NPC端口_11022_TCP_in" dir=in action=allow protocol=TCP localport=11022 enable=yes description="NPC交互（入站）"
netsh advfirewall firewall add rule name="房屋服务端口_11031_TCP_in" dir=in action=allow protocol=TCP localport=11031 enable=yes description="房屋服务接收请求（入站）"
netsh advfirewall firewall add rule name="房屋NPC端口_11033_TCP_in" dir=in action=allow protocol=TCP localport=11033 enable=yes description="房屋NPC交互（入站）"
netsh advfirewall firewall add rule name="信使服务端口_8002_TCP_in" dir=in action=allow protocol=TCP localport=8002 enable=yes description="信使服务接收消息（入站）"
netsh advfirewall firewall add rule name="客户端日志端口_11000_TCP_in" dir=in action=allow protocol=TCP localport=11000 enable=yes description="接收客户端日志（入站�?

:: 出站
netsh advfirewall firewall add rule name="协调服务器端口_11100_TCP_out" dir=out action=allow protocol=TCP localport=11100 enable=yes description="协调服务双向通信（出站）"
netsh advfirewall firewall add rule name="数据库服务器端口_13001_TCP_out" dir=out action=allow protocol=TCP localport=13001 enable=yes description="服务连接数据库（出站�?
netsh advfirewall firewall add rule name="认证服务器端口_15001_TCP_out" dir=out action=allow protocol=TCP localport=15001 enable=yes description="登录服务请求认证（出站）"
netsh advfirewall firewall add rule name="拍卖系统端口_11700_TCP_out" dir=out action=allow protocol=TCP localport=11700 enable=yes description="拍卖数据同步（出站）"
netsh advfirewall firewall add rule name="道具商城端口_11200_TCP_out" dir=out action=allow protocol=TCP localport=11200 enable=yes description="商城数据同步（出站）"
netsh advfirewall firewall add rule name="前端服务端口_11002_TCP_out" dir=out action=allow protocol=TCP localport=11002 enable=yes description="前端数据同步（出站）"
netsh advfirewall firewall add rule name="游戏服务端口_21020_TCP_out" dir=out action=allow protocol=TCP localport=21020 enable=yes description="游戏世界数据同步（出站）"
netsh advfirewall firewall add rule name="游戏NPC端口_11022_TCP_out" dir=out action=allow protocol=TCP localport=11022 enable=yes description="NPC状态同步（出站�?
netsh advfirewall firewall add rule name="房屋服务端口_11031_TCP_out" dir=out action=allow protocol=TCP localport=11031 enable=yes description="房屋数据同步（出站）"
netsh advfirewall firewall add rule name="房屋NPC端口_11033_TCP_out" dir=out action=allow protocol=TCP localport=11033 enable=yes description="房屋NPC状态同步（出站�?
netsh advfirewall firewall add rule name="信使服务端口_8002_TCP_out" dir=out action=allow protocol=TCP localport=8002 enable=yes description="信使服务发送消息（出站�?
netsh advfirewall firewall add rule name="客户端日志端口_11000_TCP_out" dir=out action=allow protocol=TCP localport=11000 enable=yes description="日志转发（出站）"

echo.
echo ==============================================
echo 所有端口规则设置完成！
echo 按通信方向优化，减少冗余规则，提升安全性�?
echo ==============================================