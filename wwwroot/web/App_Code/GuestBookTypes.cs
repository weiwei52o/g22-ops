using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Web;

// 留言板（房屋访客簿）类型与数据访问
// 2026-12-02 重写：原 App_Code 里的 DateBase/VisitorBoardInfo 在误删事故中丢失，
// 按 mabinogi.GuestBook / mabinogi.GuestBookComment 表结构重建。
// 表结构（实测）：
//   GuestBook(ID identity, Server, Account, Msg = 打招呼语, valid bit)
//   GuestBookComment(Sn identity, ID -> GuestBook.ID, Server, Account, Name,
//                    Thread 父留言Sn(0=主贴), Depth, Writedate bigint, Type bit(1=私密),
//                    Msg, ReplyNum, Realdate)
// 注意：本文件必须保存为 UTF-8 with BOM，否则 csc 按 GBK 读会乱码报 CS1010。

public class Note
{
    public long id;
    public long time;
    public int numreply;
    public string name = "";
    public bool _private;
    public string text = "";
    public List<Note> visitorReplys = new List<Note>();
}

public class VisitorBoardInfo
{
    public string Greetings_text = "";
    public int current;
    public int max;
    public int notenum;
    public List<Note> notes = new List<Note>();
}

public static class DateBase
{
    private static string Cs
    {
        get
        {
            ConnectionStringSettings c = ConfigurationManager.ConnectionStrings["MabiDB"];
            if (c != null) { return c.ConnectionString; }
            throw new ConfigurationErrorsException("Web.config 缺少连接串 MabiDB（G22-250 已外置到 secrets\\connections.config）");
        }
    }

    private static SqlConnection Open()
    {
        SqlConnection cn = new SqlConnection(Cs);
        cn.Open();
        return cn;
    }

    // 角色名 -> 账号
    public static string GetAccountForName(string server, string name)
    {
        if (string.IsNullOrEmpty(name)) { return null; }
        using (SqlConnection cn = Open())
        {
            string sql = "SELECT TOP 1 id FROM account_character_ref WHERE charactername=@n AND deleted=0";
            if (!string.IsNullOrEmpty(server)) { sql += " AND (server=@s OR server IS NULL OR server='')"; }
            sql += " ORDER BY characterid DESC";
            using (SqlCommand cmd = new SqlCommand(sql, cn))
            {
                cmd.Parameters.AddWithValue("@n", name);
                if (!string.IsNullOrEmpty(server)) { cmd.Parameters.AddWithValue("@s", server); }
                object o = cmd.ExecuteScalar();
                if (o == null || o == DBNull.Value) { return null; }
                return Convert.ToString(o);
            }
        }
    }

    // 会话校验：原实现走 App_Code 里的 DataBase.GetUserSession，该类在事故中丢失，
    // 这里直接读 mabinogi.account_session(account nvarchar32, session bigint)。
    public static string GetUserSession(string account)
    {
        if (string.IsNullOrEmpty(account)) { return null; }
        using (SqlConnection cn = Open())
        using (SqlCommand cmd = new SqlCommand("SELECT TOP 1 session FROM account_session WHERE account=@a", cn))
        {
            cmd.Parameters.AddWithValue("@a", account.Trim());
            object o = cmd.ExecuteScalar();
            if (o == null || o == DBNull.Value) { return null; }
            return Convert.ToString(o).Trim();
        }
    }

    private static int GetOrCreateBookId(SqlConnection cn, SqlTransaction tx, string server, string account)
    {
        string sel = "SELECT TOP 1 ID FROM GuestBook WHERE Server=@s AND Account=@a";
        using (SqlCommand cmd = new SqlCommand(sel, cn, tx))
        {
            cmd.Parameters.AddWithValue("@s", server);
            cmd.Parameters.AddWithValue("@a", account);
            object o = cmd.ExecuteScalar();
            if (o != null && o != DBNull.Value) { return Convert.ToInt32(o); }
        }
        string ins = "INSERT INTO GuestBook(Server,Account,Msg,valid) VALUES(@s,@a,'',1); SELECT CAST(SCOPE_IDENTITY() AS int);";
        using (SqlCommand cmd = new SqlCommand(ins, cn, tx))
        {
            cmd.Parameters.AddWithValue("@s", server);
            cmd.Parameters.AddWithValue("@a", account);
            object o = cmd.ExecuteScalar();
            return Convert.ToInt32(o);
        }
    }

    public static VisitorBoardInfo GetGuestBook(string server, string account, int page, int row)
    {
        if (row <= 0) { row = 10; }
        if (page <= 0) { page = 1; }
        VisitorBoardInfo info = new VisitorBoardInfo();
        using (SqlConnection cn = Open())
        {
            int bookId = 0;
            using (SqlCommand cmd = new SqlCommand("SELECT TOP 1 ID, ISNULL(Msg,'') FROM GuestBook WHERE Server=@s AND Account=@a AND valid=1", cn))
            {
                cmd.Parameters.AddWithValue("@s", server);
                cmd.Parameters.AddWithValue("@a", account);
                using (SqlDataReader rd = cmd.ExecuteReader())
                {
                    if (rd.Read())
                    {
                        bookId = Convert.ToInt32(rd.GetValue(0));
                        info.Greetings_text = Convert.ToString(rd.GetValue(1));
                    }
                }
            }
            if (bookId == 0)
            {
                // 没有建簿：返回空板，页面显示“暂无留言”
                info.current = 1; info.max = 1; info.notenum = 0;
                return info;
            }
            int total = 0;
            using (SqlCommand cmd = new SqlCommand("SELECT COUNT(*) FROM GuestBookComment WHERE ID=@id AND Thread=0", cn))
            {
                cmd.Parameters.AddWithValue("@id", bookId);
                total = Convert.ToInt32(cmd.ExecuteScalar());
            }
            info.notenum = total;
            info.max = (total + row - 1) / row;
            if (info.max < 1) { info.max = 1; }
            info.current = page;
            int skip = (page - 1) * row;
            string sql = @"SELECT Sn,ISNULL(Name,''),ISNULL(Msg,''),ISNULL(ReplyNum,0),ISNULL(Writedate,0),ISNULL(Type,0)
                           FROM GuestBookComment WHERE ID=@id AND Thread=0
                           ORDER BY Sn DESC OFFSET @skip ROWS FETCH NEXT @take ROWS ONLY";
            using (SqlCommand cmd = new SqlCommand(sql, cn))
            {
                cmd.Parameters.AddWithValue("@id", bookId);
                cmd.Parameters.AddWithValue("@skip", skip);
                cmd.Parameters.AddWithValue("@take", row);
                using (SqlDataReader rd = cmd.ExecuteReader())
                {
                    while (rd.Read())
                    {
                        Note n = new Note();
                        n.id = Convert.ToInt64(rd.GetValue(0));
                        n.name = Convert.ToString(rd.GetValue(1));
                        n.text = Convert.ToString(rd.GetValue(2));
                        n.numreply = Convert.ToInt32(rd.GetValue(3));
                        n.time = Convert.ToInt64(rd.GetValue(4));
                        n._private = Convert.ToBoolean(Convert.ToInt32(rd.GetValue(5)));
                        info.notes.Add(n);
                    }
                }
            }
        }
        return info;
    }

    public static Note GuestBook_Reply(string server, string account, long sn)
    {
        Note note = null;
        using (SqlConnection cn = Open())
        {
            int bookId = 0;
            using (SqlCommand cmd = new SqlCommand("SELECT TOP 1 ID FROM GuestBook WHERE Server=@s AND Account=@a", cn))
            {
                cmd.Parameters.AddWithValue("@s", server);
                cmd.Parameters.AddWithValue("@a", account);
                object o = cmd.ExecuteScalar();
                if (o == null || o == DBNull.Value) { return null; }
                bookId = Convert.ToInt32(o);
            }
            using (SqlCommand cmd = new SqlCommand(@"SELECT Sn,ISNULL(Name,''),ISNULL(Msg,''),ISNULL(ReplyNum,0),ISNULL(Writedate,0),ISNULL(Type,0)
                                                     FROM GuestBookComment WHERE Sn=@sn AND ID=@id", cn))
            {
                cmd.Parameters.AddWithValue("@sn", sn);
                cmd.Parameters.AddWithValue("@id", bookId);
                using (SqlDataReader rd = cmd.ExecuteReader())
                {
                    if (!rd.Read()) { return null; }
                    note = new Note();
                    note.id = Convert.ToInt64(rd.GetValue(0));
                    note.name = Convert.ToString(rd.GetValue(1));
                    note.text = Convert.ToString(rd.GetValue(2));
                    note.numreply = Convert.ToInt32(rd.GetValue(3));
                    note.time = Convert.ToInt64(rd.GetValue(4));
                    note._private = Convert.ToBoolean(Convert.ToInt32(rd.GetValue(5)));
                }
            }
            using (SqlCommand cmd = new SqlCommand(@"SELECT Sn,ISNULL(Name,''),ISNULL(Msg,''),ISNULL(Writedate,0),ISNULL(Type,0)
                                                     FROM GuestBookComment WHERE Thread=@thread ORDER BY Sn ASC", cn))
            {
                cmd.Parameters.AddWithValue("@thread", sn);
                using (SqlDataReader rd = cmd.ExecuteReader())
                {
                    while (rd.Read())
                    {
                        Note r = new Note();
                        r.id = Convert.ToInt64(rd.GetValue(0));
                        r.name = Convert.ToString(rd.GetValue(1));
                        r.text = Convert.ToString(rd.GetValue(2));
                        r.time = Convert.ToInt64(rd.GetValue(3));
                        r._private = Convert.ToBoolean(Convert.ToInt32(rd.GetValue(4)));
                        note.visitorReplys.Add(r);
                    }
                }
            }
        }
        return note;
    }

    // _GType: 0 普通留言；_GreetingEdit: 1 = 改打招呼语；_Parent>0 回复；_DelSn>0 删除；_EditSn>0 编辑
    public static void GuestBook_Prs(string _Server, string _HouseAccount, string _ViewName, string _ViewAccount,
                                     long _Wdate, byte _GType, string _Msg, long _Parent,
                                     long _EditSn, long _DelSn, byte _GreetingEdit)
    {
        if (_Msg == null) { _Msg = ""; }
        if (_Msg.Length > 2000) { _Msg = _Msg.Substring(0, 2000); }
        using (SqlConnection cn = Open())
        using (SqlTransaction tx = cn.BeginTransaction())
        {
            try
            {
                int bookId = GetOrCreateBookId(cn, tx, _Server, _HouseAccount);
                if (_GreetingEdit == 1)
                {
                    string up = "UPDATE GuestBook SET Msg=@m, valid=1 WHERE ID=@id";
                    using (SqlCommand cmd = new SqlCommand(up, cn, tx))
                    {
                        cmd.Parameters.AddWithValue("@m", _Msg);
                        cmd.Parameters.AddWithValue("@id", bookId);
                        cmd.ExecuteNonQuery();
                    }
                }
                else if (_DelSn > 0)
                {
                    using (SqlCommand cmd = new SqlCommand("DELETE FROM GuestBookComment WHERE Sn=@sn AND Account=@acc AND ID=@id", cn, tx))
                    {
                        cmd.Parameters.AddWithValue("@sn", _DelSn);
                        cmd.Parameters.AddWithValue("@acc", _ViewAccount);
                        cmd.Parameters.AddWithValue("@id", bookId);
                        int n = cmd.ExecuteNonQuery();
                        if (n > 0)
                        {
                            using (SqlCommand c2 = new SqlCommand("DELETE FROM GuestBookComment WHERE Thread=@sn", cn, tx))
                            {
                                c2.Parameters.AddWithValue("@sn", _DelSn);
                                c2.ExecuteNonQuery();
                            }
                        }
                    }
                }
                else if (_EditSn > 0)
                {
                    using (SqlCommand cmd = new SqlCommand("UPDATE GuestBookComment SET Msg=@m, Realdate=GETDATE() WHERE Sn=@sn AND Account=@acc", cn, tx))
                    {
                        cmd.Parameters.AddWithValue("@m", _Msg);
                        cmd.Parameters.AddWithValue("@sn", _EditSn);
                        cmd.Parameters.AddWithValue("@acc", _ViewAccount);
                        cmd.ExecuteNonQuery();
                    }
                }
                else
                {
                    string ins = @"INSERT INTO GuestBookComment(ID,Server,Account,Name,Thread,Depth,Writedate,Type,Msg,ReplyNum,Realdate)
                                   VALUES(@id,@s,@acc,@name,@thread,@depth,@wdate,@type,@msg,0,GETDATE())";
                    using (SqlCommand cmd = new SqlCommand(ins, cn, tx))
                    {
                        long thread = _Parent > 0 ? _Parent : 0;
                        cmd.Parameters.AddWithValue("@id", bookId);
                        cmd.Parameters.AddWithValue("@s", _Server);
                        cmd.Parameters.AddWithValue("@acc", _ViewAccount);
                        cmd.Parameters.AddWithValue("@name", _ViewName);
                        cmd.Parameters.AddWithValue("@thread", thread);
                        cmd.Parameters.AddWithValue("@depth", thread > 0 ? 1 : 0);
                        cmd.Parameters.AddWithValue("@wdate", _Wdate > 0 ? _Wdate : (long)(DateTime.UtcNow - new DateTime(1970, 1, 1)).TotalSeconds);
                        cmd.Parameters.AddWithValue("@type", Convert.ToInt32(_GType == 1));
                        cmd.Parameters.AddWithValue("@msg", _Msg);
                        cmd.ExecuteNonQuery();
                    }
                    if (_Parent > 0)
                    {
                        using (SqlCommand cmd = new SqlCommand("UPDATE GuestBookComment SET ReplyNum=ReplyNum+1 WHERE Sn=@sn", cn, tx))
                        {
                            cmd.Parameters.AddWithValue("@sn", _Parent);
                            cmd.ExecuteNonQuery();
                        }
                    }
                }
                tx.Commit();
            }
            catch
            {
                try { tx.Rollback(); } catch { }
                throw;
            }
        }
    }
}