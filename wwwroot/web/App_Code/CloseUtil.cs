using System;
using System.Data.SqlClient;
using System.Net.Sockets;

// 2026-12-02 重建：原 App_Code\CloseUtil.cs（406B）在误删事故中丢失，
// 按 DataBase.cs 里的调用面（SqlConnection / SqlDataReader / TcpClient）补齐。
public static class CloseUtil
{
    public static void Close(SqlConnection conn)
    {
        if (conn == null) { return; }
        try { conn.Close(); }
        catch { }
    }

    public static void Close(SqlDataReader reader)
    {
        if (reader == null) { return; }
        try { reader.Close(); }
        catch { }
    }

    public static void Close(TcpClient tcp)
    {
        if (tcp == null) { return; }
        try { tcp.Close(); }
        catch { }
    }
}