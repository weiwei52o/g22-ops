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

    void Fail(string text) { msg = text; bad = true; }

    protected void Page_Load(object sender, EventArgs e)
    {
        // 站点 web.config 是 gb2312，这里强制 UTF-8，否则启动器按 UTF-8 解码会乱码误判「注册被拒」
        Response.ContentEncoding = Encoding.UTF8;
        Response.Charset = "utf-8";
        if (!string.Equals(Request.HttpMethod, "POST", StringComparison.OrdinalIgnoreCase)) return;
        string id = (Request.Form["Id"] ?? "").Trim();
        string pw = Request.Form["PassWord"] ?? "";
        string confirm = Request.Form["Confirm"] ?? "";
        string email = (Request.Form["email"] ?? "").Trim();
        string yqz = (Request.Form["yqz"] ?? "").Trim();

        if (id.Length < 2 || id.Length > 12 || !Regex.IsMatch(id, "^[A-Za-z0-9_]+$")) { Fail("账号要 2-12 位，只能用字母、数字、下划线"); return; }
        if (pw.Length < 6 || pw.Length > 20) { Fail("密码要 6 到 20 位"); return; }
        if (!Regex.IsMatch(pw, "[A-Za-z]") || !Regex.IsMatch(pw, "[0-9]")) { Fail("密码必须同时包含字母和数字"); return; }
        if (string.Equals(pw, id, StringComparison.OrdinalIgnoreCase)) { Fail("密码不能和账号一样"); return; }
        if (pw != confirm) { Fail("两次输入的密码不一样"); return; }
        if (email.Length == 0) { Fail("邮箱不能为空，找回账号要用"); return; }
        if (!Regex.IsMatch(email, @"^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$")) { Fail("邮箱格式不对"); return; }
        if (yqz.Length > 0 && (yqz.Length > 12 || !Regex.IsMatch(yqz, "^[A-Za-z0-9_]+$"))) { Fail("邀请人账号格式不对"); return; }

        try
        {
            using (SqlConnection conn = new SqlConnection(ConnStr))
            {
                conn.Open();
                using (SqlCommand dup = new SqlCommand("SELECT COUNT(*) FROM account WHERE id = @id", conn))
                {
                    dup.Parameters.AddWithValue("@id", id);
                    int exists = Convert.ToInt32(dup.ExecuteScalar());
                    if (exists > 0) { Fail("用户名已存在，换一个吧"); return; }
                }

                using (SqlTransaction tx = conn.BeginTransaction())
                {
                    try
                    {
                        string sql = "INSERT INTO account (id, password, name, serialnumber, email, flag, blocking_date, blocking_duration, authority, points, credits, CumPoints, CumCredits, fulitime, cumday, leijicz, yqzname) "
                                   + "VALUES (@id, @pw, @name, '111111-1111111', @email, -1, GETDATE(), 0, 0, 0, 0, 0, 0, '20210101', 0, 0, @yqz)";
                        using (SqlCommand ins = new SqlCommand(sql, conn, tx))
                        {
                            ins.Parameters.AddWithValue("@id", id);
                            ins.Parameters.AddWithValue("@pw", Md5Upper(pw));
                            ins.Parameters.AddWithValue("@name", id);
                            ins.Parameters.AddWithValue("@email", email);
                            ins.Parameters.AddWithValue("@yqz", yqz.Length == 0 ? (object)DBNull.Value : yqz);
                            ins.ExecuteNonQuery();
                        }
                        // 建一条空白会员记录，避免商城读不到记录；不带任何会员权益
                        string sql2 = "IF NOT EXISTS (SELECT 1 FROM [mabi_shop].dbo.Shop_premiumpack WHERE id = @id) "
                                    + "INSERT INTO [mabi_shop].dbo.Shop_premiumpack (id) VALUES (@id)";
                        using (SqlCommand ins2 = new SqlCommand(sql2, conn, tx))
                        {
                            ins2.Parameters.AddWithValue("@id", id);
                            ins2.ExecuteNonQuery();
                        }
                        // 只送 1 张角色卡（人类卡，建角时种族随便选），其它一律不送
                        string sqlCard = "INSERT INTO [mabi_shop].dbo.shop_charactercard (id, tid, type, status, created) VALUES (@id, NEWID(), '100_1002', 0, GETDATE())";
                        using (SqlCommand insCard = new SqlCommand(sqlCard, conn, tx))
                        {
                            insCard.Parameters.AddWithValue("@id", id);
                            insCard.ExecuteNonQuery();
                        }
                        tx.Commit();
                        msg = "注册成功，账号 " + id + "，直接用它在客户端登录就行。";
                        bad = false;
                    }
                    catch (Exception exIn)
                    {
                        try { tx.Rollback(); } catch { }
                        Fail("注册失败：" + exIn.Message);
                    }
                }
            }
        }
        catch (Exception ex)
        {
            Fail("服务器出错：" + ex.Message);
        }
    }
</script>
<!DOCTYPE html>
<html lang="zh-CN">
<head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <title>幽幽服 · 注册账号</title>
    <style>
        html, body { margin: 0; padding: 0; }
        body { min-height: 100vh; background: radial-gradient(1200px 600px at 50% -10%, #1b1710 0%, #0b0a08 55%, #080706 100%); color: #e9e2d3; font-family: "Microsoft YaHei", "PingFang SC", "Helvetica Neue", Arial, sans-serif; }
        .g22-wrap { min-height: 100vh; display: flex; align-items: center; justify-content: center; padding: 40px 16px 70px; box-sizing: border-box; }
        .g22-card { width: 440px; max-width: 100%; background: linear-gradient(180deg, #17140f 0%, #100e0a 100%); border: 1px solid #453720; border-radius: 16px; padding: 26px 30px 22px; box-shadow: 0 24px 60px rgba(0,0,0,.55); }
        .g22-head { display: flex; align-items: center; justify-content: space-between; margin-bottom: 14px; }
        .g22-logo { font-size: 13px; letter-spacing: 3px; color: #e3c583; font-weight: 700; }
        .g22-link { font-size: 12px; color: #9a8b6f; text-decoration: none; border-bottom: 1px solid rgba(154,139,111,.4); padding-bottom: 1px; }
        .g22-link:hover { color: #e3c583; border-color: #e3c583; }
        .g22-title { font-size: 24px; font-weight: 700; color: #f3e6c8; margin: 2px 0 8px; letter-spacing: 2px; }
        .g22-sub { font-size: 13px; color: #8b7c62; margin-bottom: 6px; line-height: 1.7; }
        .g22-label { display: block; font-size: 13px; color: #c3ad85; margin: 14px 0 7px; }
        .g22-input { width: 100%; box-sizing: border-box; background: #0a0907; border: 1px solid #3a2f1f; border-radius: 9px; color: #f2ecdf; font-size: 14px; padding: 11px 13px; outline: none; }
        .g22-input::placeholder { color: #6f6350; }
        .g22-input:focus { border-color: #b8955a; box-shadow: 0 0 0 3px rgba(184,149,90,.14); }
        .g22-btn { width: 100%; margin-top: 22px; border: 1px solid #c9a463; border-radius: 10px; background: linear-gradient(180deg, #d3ad6a 0%, #a9853f 100%); color: #20170a; font-size: 15px; font-weight: 700; letter-spacing: 3px; padding: 12px 0; cursor: pointer; }
        .g22-btn:hover { filter: brightness(1.08); }
        .g22-hint { margin-top: 14px; font-size: 12px; line-height: 1.9; color: #7d7159; }
        .g22-alert { margin: 0 0 16px; padding: 11px 14px; border-radius: 9px; background: rgba(111,143,82,.14); border: 1px solid rgba(111,143,82,.55); color: #cfe0b8; font-size: 13px; line-height: 1.7; }
        .g22-alert.bad { background: rgba(160,60,50,.14); border-color: rgba(184,87,76,.5); color: #e7a79b; }
        .g22-footer { text-align: center; font-size: 12px; color: #5c5344; padding: 0 0 26px; letter-spacing: 1px; }
    </style>
</head>
<body>
    <div class="g22-wrap">
        <div class="g22-card">
            <div class="g22-head">
                <span class="g22-logo">G22 幽幽服</span>
                <a class="g22-link" href="/Register/ChangeP.aspx">修改密码</a>
            </div>
            <div class="g22-title">注册账号</div>
            <div class="g22-sub">填好账号密码就能用，注册后直接在客户端登录。</div>
            <% if (msg != "") { %>
            <div class="g22-alert <%= bad ? "bad" : "" %>"><%= Server.HtmlEncode(msg) %></div>
            <% } %>
            <form method="post" action="/Register/Register.aspx">
                <label class="g22-label">账号</label>
                <input class="g22-input" name="Id" maxlength="12" placeholder="2-12 位字母 / 数字 / 下划线" />
                <label class="g22-label">密码</label>
                <input class="g22-input" name="PassWord" maxlength="20" type="password" placeholder="6-20 位，须含字母和数字" />
                <label class="g22-label">确认密码</label>
                <input class="g22-input" name="Confirm" maxlength="20" type="password" placeholder="再输一次，防止打错" />
                <label class="g22-label">邮箱（必填，找回账号用）</label>
                <input class="g22-input" name="email" maxlength="64" placeholder="example@163.com" />
                <label class="g22-label">邀请人账号（选填）</label>
                <input class="g22-input" name="yqz" maxlength="12" placeholder="没有就不填" />
                <button type="submit" class="g22-btn">立即注册</button>
                <div class="g22-hint">
                    · 账号只能用字母、数字、下划线，2-12 位<br />
                    · 密码 6-20 位，必须同时含字母和数字，不能与账号相同<br />
                    · 注册完直接用账号登录游戏
                </div>
            </form>
        </div>
    </div>
    <div class="g22-footer">G22 幽幽服 · 洛奇私服</div>
</body>
</html>
