using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;
using System.Data;
using System.Data.SqlClient;
using System.Configuration;

public partial class UserLogin : System.Web.UI.Page
{
    // 登录失败锁定：同一 IP 5 分钟内错 5 次，锁 5 分钟
    private const int MaxFail = 5;
    private const int LockSeconds = 300;

    private static string ConnStr
    {
        get { return ConfigurationManager.ConnectionStrings["webshop"].ConnectionString; }
    }

    private static string ClientIp()
    {
        string ip = HttpContext.Current.Request.ServerVariables["HTTP_X_FORWARDED_FOR"];
        if (!string.IsNullOrEmpty(ip))
        {
            ip = ip.Split(',')[0].Trim();
        }
        if (string.IsNullOrEmpty(ip))
        {
            ip = HttpContext.Current.Request.UserHostAddress;
        }
        return ip == null ? "" : ip;
    }

    private static int LockRemainSeconds(string ip)
    {
        try
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            using (SqlCommand cmd = new SqlCommand("SELECT failcount, DATEDIFF(SECOND, lastfail, GETDATE()) FROM shop_login_fail WHERE ip=@ip", conn))
            {
                cmd.Parameters.Add("@ip", SqlDbType.VarChar, 64).Value = ip;
                conn.Open();
                using (SqlDataReader r = cmd.ExecuteReader())
                {
                    if (r.Read())
                    {
                        int cnt = r.GetInt32(0);
                        int diff = r.GetInt32(1);
                        if (cnt >= MaxFail && diff < LockSeconds)
                        {
                            return LockSeconds - diff;
                        }
                    }
                }
            }
        }
        catch (Exception) { }
        return 0;
    }

    private static void MarkFail(string ip)
    {
        try
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            using (SqlCommand cmd = new SqlCommand(
                "MERGE shop_login_fail AS t USING (SELECT @ip AS ip) AS s ON t.ip = s.ip " +
                "WHEN MATCHED THEN UPDATE SET failcount = CASE WHEN DATEDIFF(MINUTE, t.lastfail, GETDATE()) >= 5 THEN 1 ELSE t.failcount + 1 END, lastfail = GETDATE() " +
                "WHEN NOT MATCHED THEN INSERT (ip, failcount, lastfail) VALUES (@ip, 1, GETDATE());", conn))
            {
                cmd.Parameters.Add("@ip", SqlDbType.VarChar, 64).Value = ip;
                conn.Open();
                cmd.ExecuteNonQuery();
            }
        }
        catch (Exception) { }
    }

    private static void ClearFail(string ip)
    {
        try
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            using (SqlCommand cmd = new SqlCommand("DELETE FROM shop_login_fail WHERE ip=@ip", conn))
            {
                cmd.Parameters.Add("@ip", SqlDbType.VarChar, 64).Value = ip;
                conn.Open();
                cmd.ExecuteNonQuery();
            }
        }
        catch (Exception) { }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        string id = Request.Form["id"];
        string pas = Request.Form["pas"];
        string key = Request.Form["tempkey"];
        if (string.IsNullOrEmpty(key))
        {
            Session["ErrMsg"] = "信息无效，请关闭页面重新打开.";
            Response.Redirect("err.aspx");
            return;
        }

        string ip = ClientIp();
        int remain = LockRemainSeconds(ip);
        if (remain > 0)
        {
            Session["LoginMsg"] = "密码错误次数过多，请 " + ((remain + 59) / 60) + " 分钟后再试.";
            Response.Redirect("Login.aspx?key=" + key);
            return;
        }

        if (!string.IsNullOrEmpty(id) && !string.IsNullOrEmpty(pas))
        {
            UserInfo _userInfo = DataBase.GetUserInfo(id, DataBase.md5has(pas));
            if (_userInfo == null)
            {
                MarkFail(ip);
                if (LockRemainSeconds(ip) > 0)
                {
                    Session["LoginMsg"] = "密码连续错误 5 次，已锁定 5 分钟.";
                }
                else
                {
                    Session["LoginMsg"] = "帐号或密码错误...";
                }
            }
            else
            {
                ClearFail(ip);
                // 2026-12-03：记住这台设备，下次点商城不用再输账号
                try { DataBase.RememberDevice(id); } catch (Exception) { }
                HttpCookie ckAcc = new HttpCookie("G22_ACC", id);
                ckAcc.Expires = DateTime.Now.AddDays(180);
                Response.Cookies.Add(ckAcc);
                _userInfo.key = key;
                Session["UserInfo"] = _userInfo;
                Response.Redirect("selectuser.aspx?key=" + key);
                return;
            }
        }
        else
        {
            Session["LoginMsg"] = "帐号或密码不能为空.";
        }
        Response.Redirect("Login.aspx?key=" + key);
    }
}