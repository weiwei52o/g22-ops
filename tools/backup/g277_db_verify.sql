-- G22 统一备份中心：备份可用性校验（逐库 RESTORE VERIFYONLY WITH CHECKSUM）
-- 用法：sqlcmd -S ".\SQLEXPRESS" -E -C -i db_verify.sql -f 65001
SET NOCOUNT ON;
DECLARE @f nvarchar(400), @sql nvarchar(max);
DECLARE cur CURSOR FOR
  SELECT physical_device_name FROM msdb.dbo.backupset bs
  INNER JOIN msdb.dbo.backupmediafamily mf ON bs.media_set_id = mf.media_set_id
  WHERE mf.physical_device_name LIKE 'D:\G22_CENTER\01_Server\DB_Backup\%'
  ORDER BY bs.backup_finish_date DESC;
OPEN cur; FETCH NEXT FROM cur INTO @f;
WHILE @@FETCH_STATUS = 0
BEGIN
  SET @sql = N'RESTORE VERIFYONLY FROM DISK = N''' + @f + N''' WITH CHECKSUM;';
  BEGIN TRY
    EXEC sp_executesql @sql;
    PRINT 'PASS ' + @f;
  END TRY
  BEGIN CATCH
    PRINT 'FAIL ' + @f + ' : ' + ERROR_MESSAGE();
  END CATCH
  FETCH NEXT FROM cur INTO @f;
END
CLOSE cur; DEALLOCATE cur;
