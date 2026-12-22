using System;
using System.Data;
using System.Data.SqlClient;
using System.Configuration;
using System.Globalization;
using System.Text;
using System.Web;

public partial class PayNotify : System.Web.UI.Page
{
    // 与监听端约定，改动需两边同步
    private static readonly string Token = ConfigurationManager.AppSettings["PayToken"];

    private static string ConnStr
    {
        get { return ConfigurationManager.ConnectionStrings["webshop"].ConnectionString; }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        Response.ContentType = "text/plain";
        Response.ContentEncoding = Encoding.UTF8;

        string token = (Request.Form["token"] ?? Request.QueryString["token"] ?? "").Trim();
        if (token != Token) { Response.Write("FAIL:token"); return; }

        string amtRaw = (Request.Form["amount"] ?? Request.QueryString["amount"] ?? "").Trim()
                        .Replace("￥", "").Replace("元", "").Replace(",", "").Replace(" ", "");
        decimal amt;
        if (!decimal.TryParse(amtRaw, NumberStyles.Number, CultureInfo.InvariantCulture, out amt) || amt <= 0)
        { Response.Write("FAIL:amount"); return; }
        amt = Math.Round(amt, 2);

        string raw = (Request.Form["raw"] ?? "").Trim();
        if (raw.Length > 150) { raw = raw.Substring(0, 150); }

        try { Response.Write(Confirm(amt, raw)); }
        catch (Exception ex)
        {
            Response.Write("FAIL:" + ex.Message.Replace("\r", " ").Replace("\n", " "));
        }
    }

    private static string Confirm(decimal amt, string raw)
    {
        using (SqlConnection c = new SqlConnection(ConnStr))
        {
            c.Open();
            using (SqlTransaction tran = c.BeginTransaction())
            {
                int id = 0; string acc = null; int pts = 0; int n = 0;
                using (SqlCommand q = new SqlCommand(
                    "SELECT TOP 3 id,account,points FROM recharge_order WITH (UPDLOCK,ROWLOCK) " +
                    "WHERE state=0 AND ordertype='scan' AND payamount=@p AND createtime > DATEADD(MINUTE,-30,GETDATE()) ORDER BY id", c, tran))
                {
                    q.Parameters.Add("@p", SqlDbType.Decimal).Value = amt;
                    using (SqlDataReader r = q.ExecuteReader())
                    {
                        while (r.Read())
                        {
                            n++;
                            if (n == 1) { id = r.GetInt32(0); acc = r.GetString(1); pts = r.GetInt32(2); }
                        }
                    }
                }
                if (n == 0)
                {
                    // 兜底：玩家付晚了，放宽到 24 小时内，仍要求唯一
                    using (SqlCommand q2 = new SqlCommand(
                        "SELECT TOP 3 id,account,points FROM recharge_order WITH (UPDLOCK,ROWLOCK) " +
                        "WHERE state=0 AND ordertype='scan' AND payamount=@p AND createtime > DATEADD(HOUR,-24,GETDATE()) ORDER BY id", c, tran))
                    {
                        q2.Parameters.Add("@p", SqlDbType.Decimal).Value = amt;
                        using (SqlDataReader r2 = q2.ExecuteReader())
                        {
                            while (r2.Read())
                            {
                                n++;
                                if (n == 1) { id = r2.GetInt32(0); acc = r2.GetString(1); pts = r2.GetInt32(2); }
                            }
                        }
                    }
                }
                if (n == 0) { tran.Rollback(); return "NOMATCH"; }
                if (n > 1) { tran.Rollback(); return "AMBIG"; }

                using (SqlCommand u = new SqlCommand(
                    "UPDATE recharge_order SET state=1, confirmtime=GETDATE(), operator='auto', " +
                    "remark=LEFT(ISNULL(remark,'')+N' | 自动到账:'+@r, 200) WHERE id=@id AND state=0", c, tran))
                {
                    u.Parameters.Add("@id", SqlDbType.Int).Value = id;
                    u.Parameters.Add("@r", SqlDbType.NVarChar, 150).Value = raw;
                    if (u.ExecuteNonQuery() != 1) { tran.Rollback(); return "RACE"; }
                }

                using (SqlCommand u2 = new SqlCommand("UPDATE mabinogi.dbo.account SET points=ISNULL(points,0)+@p WHERE id=@a", c, tran))
                {
                    u2.Parameters.Add("@p", SqlDbType.Int).Value = pts;
                    u2.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = acc;
                    if (u2.ExecuteNonQuery() != 1) { tran.Rollback(); return "NOACCOUNT"; }
                }

                tran.Commit();
                return "SUCCESS:" + id;
            }
        }
    }
}