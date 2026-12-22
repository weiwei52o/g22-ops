$ErrorActionPreference='Stop'
$mem='C:\Users\youyou\AppData\Local\Doubao\User Data\Profile 3\.doubao\agent_mode\workspace\.user_skills\g22-permanent-memory\scripts\mem.ps1'
$launcher='D:\g22\_newshop\server\wwwroot\web\Launcher'
& $mem log -Type change -TaskId 'T-096' -Title '1.2.92：清单删除 appearancechangeframe 散文件行，靠启动器镜像清理移除客户端原版布局' `
 -Reason '查明建角发色面板是「包内版 + 客户端 data 原版」两份叠画，data 那份从未被更新/删除，导致缩框后下半截原版色块漏出' `
 -Files "$launcher\files.txt;$launcher\files.txt.sig;$launcher\version.txt;D:\g22\_tools\补丁看板.txt" `
 -Method '删除清单中 data/db/layout2/equipmentcollection/firstlayer/secondlayer/appearancechangeframe.xml 一行（1640→1639），version=1.2.92，重新签名；去掉看板该条并换成说明注释' `
 -BackupPath "$launcher\files.txt.bak_deldata_20261203_205549" `
 -Rollback '把该行按 13800|de759e2e… 加回 files.txt，version 重签，启动器会重新下发该文件' `
 -Test 'Invoke-WebRequest 复核 version=1.2.92、sig 344B；校验补丁看板 4/0 通过' `
 -Result '清单/签名/版本已上线；实机效果待玩家下次启动启动器验证（预期 launcher.log 出现 MIRROR DEL 该路径）' `
 -Status '待验证' -Evidence 'sha files.txt=f8f044b44d792ee9；sig 344B；version.txt=1.2.92'
