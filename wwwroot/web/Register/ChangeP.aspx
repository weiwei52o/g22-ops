<%@ Page Language="C#" ValidateRequest="false" %>
<%@ Import Namespace="System" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="System.Security.Cryptography" %>
<%@ Import Namespace="System.Text" %>
<%@ Import Namespace="System.Text.RegularExpressions" %>
<script runat="server">
    string msg = "";
    bool bad = false;
    string ConnStr = System.Configuration.ConfigurationManager.ConnectionStrings["Account"].ConnectionString;

    static string Md5Upper(string s)
    {
        using (MD5 md5 = MD5.Create())
        {
            byte[] h = md5.ComputeHash(Encoding.UTF8.GetBytes(s));
            StringBuilder sb = new StringBuilder();
            foreach (byte b in h) sb.Append(b.ToString("X2"));
            return sb.ToString();
        }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        Response.ContentEncoding = Encoding.UTF8;
        Response.Charset = "utf-8";
        Response.Cache.SetCacheability(HttpCacheability.NoCache);
        if (!string.Equals(Request.HttpMethod, "POST", StringComparison.OrdinalIgnoreCase)) return;
        string id = (Request.Form["Id"] ?? "").Trim();
        string org = Request.Form["OrgPassWord"] ?? "";
        string pw = Request.Form["PassWord"] ?? "";
        string confirm = Request.Form["Confirm"] ?? "";

        if (id.Length == 0) { Fail("请填写账号"); return; }
        if (org.Length == 0) { Fail("请填写原始密码"); return; }
        if (!Regex.IsMatch(id, "^[A-Za-z0-9_]{2,12}$")) { Fail("账号格式不对，只能用字母、数字、下划线，2-12 位"); return; }
        if (pw.Length < 6 || pw.Length > 20) { Fail("新密码需 6-20 位"); return; }
        if (!Regex.IsMatch(pw, "[A-Za-z]") || !Regex.IsMatch(pw, "[0-9]")) { Fail("新密码必须同时包含字母和数字"); return; }
        if (pw != confirm) { Fail("两次输入的新密码不一样"); return; }
        if (string.Equals(pw, id, StringComparison.OrdinalIgnoreCase)) { Fail("新密码不能与账号相同"); return; }

        try
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                conn.Open();
                using (SqlCommand cmd = new SqlCommand("UPDATE account SET password=@newpw WHERE id=@id AND password=@orgpw", conn))
                {
                    cmd.Parameters.AddWithValue("@newpw", Md5Upper(pw));
                    cmd.Parameters.AddWithValue("@id", id);
                    cmd.Parameters.AddWithValue("@orgpw", Md5Upper(org));
                    int rows = cmd.ExecuteNonQuery();
                    if (rows > 0) { msg = "密码已修改，直接用新密码登录游戏就行。"; bad = false; }
                    else { Fail("账号不存在，或原始密码不对"); }
                }
            }
        }
        catch (Exception ex)
        {
            Fail("服务器出错：" + ex.Message);
        }
    }

    void Fail(string text) { msg = text; bad = true; }
</script>
<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="utf-8" />
    <meta http-equiv="X-UA-Compatible" content="IE=edge" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>幽幽服 · 修改密码</title>
    <style type="text/css">
        html, body { margin: 0; padding: 0; height: 100%; background-color: #0b0a08; }
        body {
            min-height: 100%;
            background-color: #0b0a08;
            background-image: -moz-radial-gradient(center -10%, #1b1710 0%, #0b0a08 55%, #080706 100%);
            background-image: -webkit-radial-gradient(center -10%, #1b1710 0%, #0b0a08 55%, #080706 100%);
            background-image: radial-gradient(1200px 600px at 50% -10%, #1b1710 0%, #0b0a08 55%, #080706 100%);
            background-repeat: no-repeat;
            color: #e9e2d3;
            font-family: "Microsoft YaHei", "PingFang SC", "Helvetica Neue", Arial, sans-serif;
        }
        .g22-wrap { padding: 44px 16px 60px; text-align: center; }
        .g22-card {
            width: 440px;
            max-width: 100%;
            margin: 0 auto;
            background-color: #12100b;
            background-image: -webkit-linear-gradient(top, #17140f 0%, #100e0a 100%);
            background-image: linear-gradient(180deg, #17140f 0%, #100e0a 100%);
            border: 1px solid #453720;
            border-radius: 14px;
            padding: 26px 30px 22px;
            text-align: left;
        }
        .g22-head { margin-bottom: 14px; }
        .g22-logo { font-size: 13px; letter-spacing: 3px; color: #e3c583; font-weight: bold; }
        .g22-link { float: right; font-size: 12px; color: #9a8b6f; text-decoration: none; border-bottom: 1px solid #5b4d34; padding-bottom: 1px; }
        .g22-link:hover { color: #e3c583; border-color: #e3c583; }
        .g22-title { font-size: 24px; font-weight: bold; color: #f3e6c8; margin: 4px 0 6px; letter-spacing: 2px; }
        .g22-sub { font-size: 13px; color: #a2947a; margin: 0 0 16px; line-height: 1.7; }
        .g22-label { display: block; font-size: 13px; color: #c3ad85; margin: 14px 0 7px; }
        .g22-input {
            width: 100%;
            box-sizing: border-box;
            background-color: #0a0907;
            border: 1px solid #3a2f1f;
            border-radius: 8px;
            color: #f2ecdf;
            font-size: 14px;
            padding: 11px 13px;
            outline: none;
        }
        .g22-input:focus { border-color: #b8955a; }
        .g22-btn {
            width: 100%;
            margin-top: 22px;
            border: 1px solid #c9a463;
            border-radius: 9px;
            background-color: #c9a463;
            background-image: -webkit-linear-gradient(top, #d3ad6a 0%, #a9853f 100%);
            background-image: linear-gradient(180deg, #d3ad6a 0%, #a9853f 100%);
            color: #20170a;
            font-size: 15px;
            font-weight: bold;
            letter-spacing: 3px;
            padding: 12px 0;
            cursor: pointer;
        }
        .g22-btn:hover { filter: brightness(1.08); }
        .g22-hint { margin-top: 14px; font-size: 12px; line-height: 1.9; color: #8a7d64; }
        .g22-alert { margin: 0 0 16px; padding: 11px 14px; border-radius: 8px; background-color: #17230f; border: 1px solid #4d6b3a; color: #cfe0b8; font-size: 13px; line-height: 1.7; }
        .g22-alert.bad { background-color: #2a1512; border-color: #7a3a31; color: #e7a79b; }
        .g22-footer { text-align: center; font-size: 12px; color: #6b6152; padding: 0 0 26px; letter-spacing: 1px; }
    </style>
</head>
<body bgcolor="#0b0a08">
    <div class="g22-wrap">
        <div class="g22-card">
            <div class="g22-head">
                <span class="g22-logo">G22 幽幽服</span>
                <a class="g22-link" href="/Register">注册新账号</a>
            </div>
            <div class="g22-title">修改密码</div>
            <div class="g22-sub">输入原密码和新密码，改完直接用新密码登录。</div>
            <% if (msg != "") { %>
            <div class="g22-alert <%= bad ? "bad" : "" %>"><%= Server.HtmlEncode(msg) %></div>
            <% } %>
            <form method="post" action="/Register/ChangeP.aspx">
                <label class="g22-label">账号</label>
                <input class="g22-input" name="Id" maxlength="12" placeholder="注册时用的账号" />
                <label class="g22-label">原始密码</label>
                <input class="g22-input" name="OrgPassWord" maxlength="20" type="password" placeholder="现在用的密码" />
                <label class="g22-label">新的密码</label>
                <input class="g22-input" name="PassWord" maxlength="20" type="password" placeholder="6-20 位，须含字母和数字" />
                <label class="g22-label">确认新密码</label>
                <input class="g22-input" name="Confirm" maxlength="20" type="password" placeholder="再输一次新密码" />
                <button type="submit" class="g22-btn">确认修改</button>
                <div class="g22-hint">改完直接用新密码登录游戏，不用重启服务器。<br />原密码忘了的话，找服主手动帮你重置。</div>
            </form>
        </div>
    </div>
    <div class="g22-footer">G22 幽幽服 · 洛奇私服</div>
</body>
</html>
