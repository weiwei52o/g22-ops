-- 切换到msdb数据库（SQL Server代理任务默认存储库）
USE msdb;
GO

-- =============================================
-- 1. 创建标准渠道流转任务（WebShop_Trigger_20000_Normal）
-- 功能：每10秒触发标准渠道订单20000自动流转与实时发放
-- =============================================
-- 1.1 创建作业
EXEC dbo.sp_add_job
    @job_name = N'WebShop_Trigger_20000_Normal',  -- 作业名称
    @enabled = 1,                              -- 1=启用作业
    @description = N'标准渠道订单20000自动流转与实时发放（每10秒执行）';

-- 1.2 添加作业步骤（执行存储过程）
EXEC dbo.sp_add_jobstep
    @job_name = N'WebShop_Trigger_20000_Normal',
    @step_name = N'执行标准渠道20000流转',
    @subsystem = N'TSQL',                      -- 执行类型：Transact-SQL脚本
    @database_name = N'webshop',               -- 目标数据库
    @command = N'EXEC [webshop].[dbo].[ssp_trigger_20000_auto_deliver_normal];',  -- 执行的存储过程
    @on_success_action = 1,                   -- 成功后：退出（0=成功，1=失败）
    @on_fail_action = 2;                      -- 失败后：终止作业

-- 1.3 创建调度计划（每10秒执行）
EXEC dbo.sp_add_schedule
    @schedule_name = N'Schedule_WebShop_Normal_10s',
    @freq_type = 4,                           -- 4=按分钟调度（因SQL Server不支持直接按秒，通过分钟+间隔实现）
    @freq_interval = 1,                       -- 每1分钟
    @freq_subday_type = 2,                    -- 2=按秒
    @freq_subday_interval = 10,               -- 每10秒执行一次
    @active_start_time = 000000,              -- 开始时间：00:00:00（立即生效）
    @active_end_time = 235959,                -- 结束时间：23:59:59
    @active_start_date = NULL,                -- 开始日期：当前日期
    @active_end_date = 99991231;              -- 结束日期：9999-12-31（无限期）

-- 1.4 绑定调度到作业
EXEC dbo.sp_attach_schedule
    @job_name = N'WebShop_Trigger_20000_Normal',
    @schedule_name = N'Schedule_WebShop_Normal_10s';

-- 1.5 绑定作业到目标服务器（本地服务器）
EXEC dbo.sp_add_jobserver
    @job_name = N'WebShop_Trigger_20000_Normal',
    @server_name = @@SERVERNAME;              -- @@SERVERNAME=当前SQL Server实例名


-- =============================================
-- 2. 创建CP渠道流转任务（WebShop_Trigger_20000_CP）
-- 功能：每10秒触发CP渠道订单20000自动流转与实时发放
-- =============================================
-- 2.1 创建作业
EXEC dbo.sp_add_job
    @job_name = N'WebShop_Trigger_20000_CP',
    @enabled = 1,
    @description = N'CP渠道订单20000自动流转与实时发放（每10秒执行）';

-- 2.2 添加作业步骤
EXEC dbo.sp_add_jobstep
    @job_name = N'WebShop_Trigger_20000_CP',
    @step_name = N'执行CP渠道20000流转',
    @subsystem = N'TSQL',
    @database_name = N'webshop',
    @command = N'EXEC [webshop].[dbo].[ssp_trigger_20000_auto_deliver_cp];',
    @on_success_action = 1,
    @on_fail_action = 2;

-- 2.3 绑定已有调度（复用10秒调度计划，无需重复创建）
EXEC dbo.sp_attach_schedule
    @job_name = N'WebShop_Trigger_20000_CP',
    @schedule_name = N'Schedule_WebShop_Normal_10s';

-- 2.4 绑定作业到服务器
EXEC dbo.sp_add_jobserver
    @job_name = N'WebShop_Trigger_20000_CP',
    @server_name = @@SERVERNAME;


-- =============================================
-- 3. 创建发放失败重试任务（WebShop_Retry_Deliver）
-- 功能：每5分钟重试发放失败的订单
-- =============================================
-- 3.1 创建作业
EXEC dbo.sp_add_job
    @job_name = N'WebShop_Retry_Deliver',
    @enabled = 1,
    @description = N'重试发放失败的订单（每5分钟执行）';

-- 3.2 添加作业步骤
EXEC dbo.sp_add_jobstep
    @job_name = N'WebShop_Retry_Deliver',
    @step_name = N'执行订单发放重试',
    @subsystem = N'TSQL',
    @database_name = N'webshop',
    @command = N'EXEC [webshop].[dbo].[ssp_retry_deliver_item];',
    @on_success_action = 1,
    @on_fail_action = 2;

-- 3.3 创建调度计划（每5分钟执行）
EXEC dbo.sp_add_schedule
    @schedule_name = N'Schedule_WebShop_Retry_5min',
    @freq_type = 4,                           -- 4=按分钟调度
    @freq_interval = 5,                       -- 每5分钟执行一次
    @active_start_time = 000000,
    @active_end_time = 235959,
    @active_start_date = NULL,
    @active_end_date = 99991231;

-- 3.4 绑定调度到作业
EXEC dbo.sp_attach_schedule
    @job_name = N'WebShop_Retry_Deliver',
    @schedule_name = N'Schedule_WebShop_Retry_5min';

-- 3.5 绑定作业到服务器
EXEC dbo.sp_add_jobserver
    @job_name = N'WebShop_Retry_Deliver',
    @server_name = @@SERVERNAME;


-- 执行结果提示
PRINT '✅ 所有定时任务创建完成！';
PRINT '任务1：WebShop_Trigger_20000_Normal（标准渠道，每10秒执行）';
PRINT '任务2：WebShop_Trigger_20000_CP（CP渠道，每10秒执行）';
PRINT '任务3：WebShop_Retry_Deliver（发放重试，每5分钟执行）';
GO