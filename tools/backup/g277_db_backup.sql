-- G22 统一备份中心：数据库在线备份（SQL Server Express 适用）
-- 用法：sqlcmd -S ".\SQLEXPRESS" -E -C -i db_backup.sql -f 65001
-- 注意：SQL Server Express 不支持 WITH COMPRESSION（错误 1844），此处一律不带。
SET NOCOUNT ON;
DECLARE @db sysname, @sql nvarchar(max), @path nvarchar(400), @stamp nvarchar(20);
SET @stamp = REPLACE(CONVERT(nvarchar(10), GETDATE(), 112), ' ', '');

DECLARE cur CURSOR FOR
  SELECT name FROM sys.databases
  WHERE database_id > 4 AND state_desc = 'ONLINE' AND name <> 'tempdb'
  ORDER BY name;
OPEN cur; FETCH NEXT FROM cur INTO @db;
WHILE @@FETCH_STATUS = 0
BEGIN
  SET @path = N'D:\G22_CENTER\01_Server\DB_Backup\' + @db + N'_' + @stamp + N'.bak';
  SET @sql = N'BACKUP DATABASE [' + @db + N'] TO DISK = N''' + @path + N''' WITH INIT, CHECKSUM, STATS = 100;';
  BEGIN TRY
    EXEC sp_executesql @sql;
    PRINT 'OK ' + @db;
  END TRY
  BEGIN CATCH
    PRINT 'FAIL ' + @db + ' : ' + ERROR_MESSAGE();
  END CATCH
  FETCH NEXT FROM cur INTO @db;
END
CLOSE cur; DEALLOCATE cur;
