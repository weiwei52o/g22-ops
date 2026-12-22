using System;
using System.Data;
using System.Data.SqlClient;
using System.Configuration;
using System.IO;
using System.Web;

// 游戏内「点数充值」入口：用客户端带过来的 key（account_session.session）换登录态，再进充值页
public partial class ChargeEntry : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        string key = (Request["key"] ?? "").Trim();
        // 记住上次登录过的账号，下次进充值页免填
        if (Session["RC_ACC"] == null)
        {
            string ck = (Request.Cookies["G22_ACC"] != null ? Request.Cookies["G22_ACC"].Value : "") ?? "";
            if (ck.Length > 0 && ck.Length <= 50 && DataBase.GetUserInfoByUserid(ck) != null)
                Session["RC_ACC"] = ck;
        }
        if (key.Length > 0) Session["RC_KEY"] = key;
        Log(key);

        if (Session["RC_ACC"] == null && Session["UserInfo"] != null)
            Session["RC_ACC"] = ((UserInfo)Session["UserInfo"]).account;
        if (Session["RC_ACC"] != null) { Go("Recharge.aspx"); return; }

        if (key.Length > 0)
        {
            string acc = Lookup(key);
            if (!string.IsNullOrEmpty(acc))
            {
                Session["RC_ACC"] = acc;
                Go("Recharge.aspx");
                return;
            }
        }
        Go("Recharge.aspx?need=1");
    }

    private void Log(string key)
    {
        try
        {
            string dir = Server.MapPath("~/logs");
            if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);
            string ua = Request.UserAgent ?? "";
            string line = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss")
                + " ip=" + (Request.UserHostAddress ?? "")
                + " key=" + (key.Length > 24 ? key.Substring(0, 24) : key)
                + " raw=" + Request.Url.PathAndQuery
                + " ua=" + (ua.Length > 120 ? ua.Substring(0, 120) : ua)
                + "\r\n";
            File.AppendAllText(Path.Combine(dir, "charge_entry.log"), line, System.Text.Encoding.UTF8);
        }
        catch { }
    }

    private void Go(string url)
    {
        Response.Redirect(url, false);
        Context.ApplicationInstance.CompleteRequest();
    }

    private static string Lookup(string key)
    {
        string cs = ConfigurationManager.ConnectionStrings["MabiDB"].ConnectionString;
        try
        {
            using (SqlConnection c = new SqlConnection(cs))
            using (SqlCommand cmd = new SqlCommand("SELECT TOP 1 account FROM account_session WHERE session=@k", c))
            {
                cmd.Parameters.Add("@k", SqlDbType.BigInt).Value = long.Parse(key);
                c.Open();
                object o = cmd.ExecuteScalar();
                if (o == null || o == DBNull.Value) return null;
                return o.ToString();
            }
        }
        catch (Exception) { return null; }
    }
}