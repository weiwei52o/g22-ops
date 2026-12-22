@echo off
chcp 936 >nul
title G22 - 停止全部
echo 正在停止 G22 全部服务端 ...
for %%N in ("GameServer(x64).exe" "ClientD.exe" "LoginServer2.exe" "Coordinator.exe" "MabinogiCashShop.exe" "redis-server.exe" "Auction.exe" "XMLDB.exe" "MabiMessengerServer.exe" "Authenticator_Console.exe") do taskkill /F /T /IM %%N >nul 2>&1
echo 完成。AbioticFactorServer 未受影响。
timeout 3 >nul