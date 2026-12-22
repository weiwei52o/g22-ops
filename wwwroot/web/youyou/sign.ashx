<%@ WebHandler Language="C#" Class="YouyouSign" %>
using System;
using System.Web;
using System.Data;
using System.Data.SqlClient;
using System.IO;

public class YouyouSign : IHttpHandler
{
    public bool IsReusable { get { return false; } }

    public void ProcessRequest(HttpContext ctx)
    {
        ctx.Response.ContentType = "application/json";
        ctx.Response.Charset = "utf-8";
        ctx.Response.Cache.SetCacheability(HttpCacheability.NoCache);

        string acc = (ctx.Request["account"] ?? "").Trim();
        string mode = (ctx.Request["mode"] ?? "").Trim().ToLower();

        if (acc.Length == 0 || acc.Length > 50) { ctx.Response.Write("{\"code\":\"BAD\"}"); return; }
        for (int i = 0; i < acc.Length; i++)
        {
            char ch = acc[i];
            if (!(char.IsLetterOrDigit(ch) || ch == '_')) { ctx.Response.Write("{\"code\":\"BAD\"}"); return; }
        }

        string cs = "";
        try
        {
            var cfg = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"];
            if (cfg != null) cs = cfg.ConnectionString;
        }
        catch { }
        if (cs.Length == 0) { ctx.Response.Write("{\"code\":\"CFG\"}"); return; }

        int today = int.Parse(DateTime.Now.ToString("yyyyMMdd"));

        try
        {
            using (SqlConnection conn = new SqlConnection(cs))
            {
                conn.Open();

                if (mode == "query")
                {
                    string sql = "SELECT ISNULL(credits,0), ISNULL(fulitime,0), ISNULL(cumday,0) FROM mabinogi.dbo.account WHERE id=@a AND id NOT LIKE 'npc%'";
                    using (SqlCommand c = new SqlCommand(sql, conn))
                    {
                        c.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
                        using (SqlDataReader r = c.ExecuteReader())
                        {
                            if (!r.Read()) { ctx.Response.Write("{\"code\":\"NOACC\"}"); return; }
                            int cre = r.GetInt32(0), ft = r.GetInt32(1), cm = r.GetInt32(2);
                            ctx.Response.Write("{\"code\":\"OK\",\"credits\":" + cre + ",\"days\":" + cm + ",\"signed\":" + (ft == today ? "true" : "false") + "}");
                            return;
                        }
                    }
                }

                using (SqlCommand c = new SqlCommand("dbo.Web_YouyouSign", conn))
                {
                    c.CommandType = CommandType.StoredProcedure;
                    c.Parameters.Add("@account", SqlDbType.NVarChar, 50).Value = acc;
                    using (SqlDataReader r = c.ExecuteReader())
                    {
                        if (!r.Read()) { ctx.Response.Write("{\"code\":\"ERR\"}"); return; }
                        string code = r.GetString(0);
                        int cre = Convert.ToInt32(r.GetValue(1));
                        int days = Convert.ToInt32(r.GetValue(2));
                        int bonus = Convert.ToInt32(r.GetValue(3));
                        int gain = Convert.ToInt32(r.GetValue(4));
                        ctx.Response.Write("{\"code\":\"" + code + "\",\"credits\":" + cre + ",\"days\":" + days + ",\"bonus\":" + bonus + ",\"gain\":" + gain + "}");
                    }
                }
            }
        }
        catch (Exception ex)
        {
            ctx.Response.Write("{\"code\":\"ERR\"}");
            try
            {
                string dir = @"D:\g22\_logs";
                if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);
                File.AppendAllText(Path.Combine(dir, "youyou_sign_error.log"),
                    DateTime.Now.ToString("s") + "\t" + acc + "\t" + ex.Message + "\r\n");
            }
            catch { }
        }
    }
}
