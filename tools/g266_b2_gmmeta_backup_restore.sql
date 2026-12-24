-- ============================================================
-- G22-266 测试B（B2 方案）：G22GM 白名单临时失效—恢复 脚本包
-- 状态：仅准备，未执行。必须在用户确认的维护窗口内按 S0→S5 顺序执行。
-- 保护对象：账号 <受保护账号> / G22GM / b / true（唯一一行）
-- ============================================================
-- 红线：
--   * 只碰 account_meta 中 (id='<受保护账号>' AND mcode='G22GM') 这一行
--   * 不碰其他 mcode、不碰其他账号、不动角色物品
--   * S3（移除）与 S5（恢复）必须在同一维护窗口内完成
--   * 任何中断 → 立即执行 S4 恢复
-- ============================================================

-- ---------- S0 前置核对（只读）----------
-- 期望：恰好 1 行，值为 b / true
SELECT id, mcode, mtype, mdata
FROM dbo.account_meta
WHERE id = '<受保护账号>' AND mcode = 'G22GM';

-- ---------- S1 备份（只读，结果导出为文件留证）----------
-- 执行时用：sqlcmd ... -i 本文件 -o D:\G22_DIAG\audit\g266_b2_meta_backup.txt
SELECT GETDATE() AS backup_time, id, mcode, mtype, mdata
FROM dbo.account_meta
WHERE id = '<受保护账号>' AND mcode = 'G22GM';

-- ---------- S2 行数保险（只读）----------
-- 期望 1。若不为 1，停止，不要继续。
SELECT COUNT(*) AS row_count
FROM dbo.account_meta
WHERE id = '<受保护账号>' AND mcode = 'G22GM';

-- ============================================================
-- 以下为写操作，仅维护窗口内、且 S1/S2 通过后执行
-- ============================================================

-- ---------- S3 临时移除（写）----------
-- 逐行安全：带 mcode 与 mdata 双重条件，避免误删
-- BEGIN TRAN;
-- DELETE FROM dbo.account_meta
-- WHERE id = '<受保护账号>' AND mcode = 'G22GM' AND mtype = 'b' AND mdata = 'true';
-- -- 期望受影响行数 = 1
-- SELECT @@ROWCOUNT AS deleted_rows;
-- COMMIT;
--
-- 移除后立即可查：应返回 0 行
-- SELECT * FROM dbo.account_meta WHERE id = '<受保护账号>' AND mcode = 'G22GM';

-- ========== 此时由用户在客户端用幽幽宝宝使用 50002003 ==========
-- 预期：白名单判断不通过，输出拒绝信息；审计行出现在控制台/日志
-- 若脚本未按预期拒绝 → 立即跳到 S4 恢复，然后停止并记录现场

-- ---------- S4 恢复（写）----------
-- 恢复为原始值 b / true
-- BEGIN TRAN;
-- INSERT INTO dbo.account_meta (id, mcode, mtype, mdata)
-- VALUES ('<受保护账号>', 'G22GM', 'b', 'true');
-- SELECT @@ROWCOUNT AS inserted_rows;
-- COMMIT;

-- ---------- S5 恢复后复查（只读）----------
-- 必须与 S1 备份完全一致：b / true，且恰好 1 行
SELECT id, mcode, mtype, mdata
FROM dbo.account_meta
WHERE id = '<受保护账号>' AND mcode = 'G22GM';

SELECT COUNT(*) AS row_count_after
FROM dbo.account_meta
WHERE id = '<受保护账号>' AND mcode = 'G22GM';

-- 顺带确认 <受保护账号> 的 meta 总条数回到 19（移除前基线）
SELECT COUNT(*) AS total_meta_<受保护账号>
FROM dbo.account_meta WHERE id = '<受保护账号>';
