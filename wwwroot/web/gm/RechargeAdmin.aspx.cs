using System;
using System.Data;
using System.Data.SqlClient;
using System.Configuration;
using System.Text;
using System.Web;
using System.Text.RegularExpressions;
using System.Collections.Generic;

public partial class RechargeAdmin : System.Web.UI.Page
{
    // 20261225 G22-369：口令不再硬编码，改为逐次读服务器本地文件
    private static string AdminPw { get { return GmSecret("gm.pass"); } }
    public string MsgHtml = "";
    public string BodyHtml = "";

    private static readonly string ConnStr = System.Configuration.ConfigurationManager.ConnectionStrings["MabiWebShop"].ConnectionString;

    private bool Logged
    {
        get { return Session["RC_ADMIN"] != null && (string)Session["RC_ADMIN"] == "1"; }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        string act = (Request["act"] ?? "").Trim();
        // G22-370：任何动作都必须带 CSRF token，否则拒绝（GET 链接不再能改数据）
        if (act.Length > 0 && !CsrfOk()) { Response.StatusCode = 403; Response.Write("CSRF 校验失败：请刷新页面后重试"); return; }

        if (!GmIpAllowed()) { GmAuthLog("deny-ip"); Response.StatusCode = 404; Response.Write("Not Found"); return; }
        if (AdminPw.Length == 0) { Response.StatusCode = 503; Response.Write("admin password not configured"); return; }

        // 20261225 G22-370：原先的「本机 query 带口令一键进入」入口已整段移除（口令进 URL 会被 IIS 日志、浏览器历史、Referer 记录），一律走表单登录

        if (act == "login")
        {
            if ((Request.Form["pw"] ?? "") == AdminPw)
            {
                Session["RC_ADMIN"] = "1";
                Response.Redirect("RechargeAdmin.aspx", false);
                Context.ApplicationInstance.CompleteRequest();
                return;
            }
            Msg("err", "口令不对。");
        }
        if (act == "logout") { Session.Remove("RC_ADMIN"); Response.Redirect("RechargeAdmin.aspx", false); Context.ApplicationInstance.CompleteRequest(); return; }

        if (!Logged) { BodyHtml = LoginForm(); return; }
        if (AUTHLOG_ERR.Length > 0) Msg("err", "审计日志异常：" + AUTHLOG_ERR);

        if (act == "confirm") { DoConfirm(); return; }
        if (act == "reject") { DoReject(); return; }
        if (act == "void") { DoVoid(); return; }
        if (act == "gen") { DoGen(); return; }
        if (act == "csv") { DoCsv(); return; }
        if (act == "batch") { DoBatch(); return; }

        Render();
    }

    // ===== 20261225 G22-369：/gm 安全加固（口令外置 + IP 白名单 + 认证留痕）=====
    private static readonly string[] GmSecDirs = new string[] { @"D:\g22\_newshop\server\server_gmsecret", @"D:\g22_newshop\server\server_gmsecret" };
    private static string GmDir()
    {
        foreach (string d in GmSecDirs) { try { if (System.IO.Directory.Exists(d)) return d; } catch (Exception) { } }
        return GmSecDirs[0];
    }
    private static string GmSecret(string file)
    {
        try { return System.IO.File.ReadAllText(System.IO.Path.Combine(GmDir(), file), System.Text.Encoding.UTF8).Trim(); }
        catch (Exception) { return ""; }
    }
    // 20261225 G22-377：与 default.aspx / dl.aspx / dlzip.aspx 逐字一致的注释过滤
    // 原缺陷：整串按逗号切分会把 `#` 注释行里的文字与逗号粘到首个 IP 上，使 127.0.0.1 / ::1 永远匹配不到（同 G22-373 F2 同源）
    // 语义保持：空文件 / 全注释 / 读取失败 => 返回空串 => GmIpAllowed 仍 fail-closed 拒绝
    private static string AllowClean(string s)
    {
        if (string.IsNullOrEmpty(s)) return "";
        StringBuilder b = new StringBuilder();
        string[] lines = s.Replace("\r", "").Split('\n');
        foreach (string ln in lines)
        {
            string t = ln.Trim();
            if (t.Length == 0) continue;
            if (t.StartsWith("#")) continue;
            if (b.Length > 0) b.Append(',');
            b.Append(t);
        }
        return b.ToString();
    }
    private static bool GmIpAllowed()
    {
        string allow = AllowClean(GmSecret("gm.allow.txt"));   // 20261225 G22-377：先过滤 # 注释行再按逗号切分
        if (allow.Length == 0) { GmAuthLog("deny-noallow"); return false; }   // 20261225 G22-372：fail-closed，白名单缺失/为空/读取失败一律拒绝（原为 fail-open）
        string ip = Convert.ToString(System.Web.HttpContext.Current.Request.UserHostAddress).Trim();
        if (ip == "::1") ip = "127.0.0.1";
        if (ip.StartsWith("::ffff:", StringComparison.OrdinalIgnoreCase)) ip = ip.Substring(7);
        foreach (string s in allow.Split(','))
        {
            string t = s.Trim();
            if (t.Length == 0) continue;
            if (t.EndsWith("*")) { if (ip.StartsWith(t.Substring(0, t.Length - 1), StringComparison.OrdinalIgnoreCase)) return true; }
            else if (string.Equals(ip, t, StringComparison.OrdinalIgnoreCase)) return true;
        }
        return false;
    }
    // 20261225 G22-372：审计写入失败不再静默吞掉 —— 主落点失败退到 ASP.NET 编译目录(必可写)，再失败留 AUTHLOG_ERR 并通过 Trace 暴露
    private static string AUTHLOG_ERR = "";
    private static void GmAuthLog(string tag)
    {
        string line = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + " | " + tag + " | ip=" + Convert.ToString(System.Web.HttpContext.Current.Request.UserHostAddress) + "\r\n";
        try
        {
            System.IO.File.AppendAllText(System.IO.Path.Combine(GmDir(), "_gm_auth.log"), line, System.Text.Encoding.UTF8);
            return;
        }
        catch (Exception ex1)
        {
            try
            {
                System.IO.File.AppendAllText(System.IO.Path.Combine(System.Web.HttpRuntime.CodegenDir, "g22_gm_auth.log"), line, System.Text.Encoding.UTF8);
                AUTHLOG_ERR = "主审计目录不可写，已退到 CodegenDir（" + ex1.GetType().Name + "）";
            }
            catch (Exception ex2)
            {
                AUTHLOG_ERR = "审计双落点均失败（" + ex1.GetType().Name + " / " + ex2.GetType().Name + "）";
                System.Diagnostics.Trace.TraceError("G22-372 GM 审计写入失败: " + AUTHLOG_ERR);
            }
        }
    }
// ===== 20261225 G22-370：CSRF 双提交（页面内 token <-> HttpOnly Cookie，常量时间比对）=====
    private const string CSRF_CK = "gm_csrf";
    private string Csrf()
    {
        HttpCookie c = Request.Cookies[CSRF_CK];
        if (c != null && c.Value != null && c.Value.Length == 32) return c.Value;
        byte[] b = new byte[16];
        using (System.Security.Cryptography.RNGCryptoServiceProvider rng = new System.Security.Cryptography.RNGCryptoServiceProvider()) rng.GetBytes(b);
        StringBuilder sb = new StringBuilder();
        foreach (byte x in b) sb.Append(x.ToString("x2"));
        string t = sb.ToString();
        HttpCookie n = new HttpCookie(CSRF_CK, t);
        n.Path = "/gm"; n.HttpOnly = true; n.SameSite = System.Web.SameSiteMode.Lax;
        Response.Cookies.Add(n);
        return t;
    }
    private bool CsrfOk()
    {
        HttpCookie c = Request.Cookies[CSRF_CK];
        if (c == null || c.Value == null) return false;
        string f = Request.Form["csrf"];
        if (f == null || f.Length == 0) f = Request["csrf"];
        if (f == null) f = "";
        string y = c.Value;
        if (f.Length != y.Length) return false;
        int d = 0;
        for (int i = 0; i < f.Length; i++) d |= (f[i] ^ y[i]);
        return d == 0;
    }
// ===== 20261225 G22-370：动作改 POST 表单（GET 不再能改数据），带 CSRF token =====
    private string PostBtn(string act, string pname, string pval, string label, bool red)
    {
        string extra = (pname == null || pname.Length == 0) ? "" :
            "<input type='hidden' name='" + pname + "' value='" + HttpUtility.HtmlEncode(pval) + "' />";
        return "<form method='post' action='RechargeAdmin.aspx' style='display:inline'>" +
               "<input type='hidden' name='csrf' value='" + Csrf() + "' />" +
               "<input type='hidden' name='act' value='" + act + "' />" + extra +
               "<button class='btn" + (red ? " red" : "") + "' type='submit'>" + label + "</button></form>";
    }
    private void Msg(string kind, string text) { MsgHtml = "<div class='msg " + kind + "'>" + HttpUtility.HtmlEncode(text) + "</div>"; }

    private void GoSelf(string m)
    {
        Session["RC_ADMIN_MSG"] = m;
        Response.Redirect("RechargeAdmin.aspx", false);
        Context.ApplicationInstance.CompleteRequest();
    }

    private string LoginForm()
    {
        return "<div class='card'><h2>输入管理口令</h2><form method='post' action='RechargeAdmin.aspx'>" +
               "<input type='hidden' name='csrf' value='" + Csrf() + "' />" + "<input type='hidden' name='act' value='login' />" +
               "<input type='password' name='pw' placeholder='口令' /> " +
               "<button type='submit'>进入</button></form></div>";
    }

    private void DoConfirm()
    {
        int id = ToInt(Request["id"]);
        using (SqlConnection c = new SqlConnection(ConnStr))
        {
            c.Open();
            using (SqlTransaction t = c.BeginTransaction())
            {
                try
                {
                    string acc = ""; int pts = 0;
                    using (SqlCommand q = new SqlCommand("SELECT account,points,state FROM recharge_order WITH (UPDLOCK,ROWLOCK) WHERE id=@id", c, t))
                    {
                        q.Parameters.Add("@id", SqlDbType.Int).Value = id;
                        using (SqlDataReader r = q.ExecuteReader())
                        {
                            if (!r.Read()) { r.Close(); t.Rollback(); GoSelf("单号 " + id + " 不存在。"); return; }
                            acc = r.GetString(0); pts = r.GetInt32(1);
                            if (r.GetByte(2) != 0) { r.Close(); t.Rollback(); GoSelf("单号 " + id + " 已经处理过。"); return; }
                        }
                    }
                    using (SqlCommand u = new SqlCommand("UPDATE mabinogi.dbo.account SET points=ISNULL(points,0)+@p WHERE id=@a", c, t))
                    {
                        u.Parameters.Add("@p", SqlDbType.Int).Value = pts;
                        u.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = acc;
                        if (u.ExecuteNonQuery() != 1) { t.Rollback(); GoSelf("账号 " + acc + " 不存在，未加点。"); return; }
                    }
                    using (SqlCommand u2 = new SqlCommand("UPDATE recharge_order SET state=1, confirmtime=GETDATE(), operator='gm' WHERE id=@id AND state=0", c, t))
                    {
                        u2.Parameters.Add("@id", SqlDbType.Int).Value = id;
                        u2.ExecuteNonQuery();
                    }
                    t.Commit();
                    GoSelf("已确认：账号 " + acc + " +" + pts + " 点券。");
                }
                catch (Exception ex) { try { t.Rollback(); } catch (Exception) { } GoSelf("确认失败：" + ex.Message); }
            }
        }
    }

    private void DoReject()
    {
        int id = ToInt(Request["id"]);
        using (SqlConnection c = new SqlConnection(ConnStr))
        using (SqlCommand cmd = new SqlCommand("UPDATE recharge_order SET state=2, confirmtime=GETDATE(), operator='gm' WHERE id=@id AND state=0", c))
        {
            cmd.Parameters.Add("@id", SqlDbType.Int).Value = id;
            c.Open();
            int n = cmd.ExecuteNonQuery();
            GoSelf(n == 1 ? ("已驳回单号 " + id + "。") : ("单号 " + id + " 无法驳回（不存在或已处理）。"));
        }
    }

    private void DoVoid()
    {
        int id = ToInt(Request["cardid"]);
        using (SqlConnection c = new SqlConnection(ConnStr))
        using (SqlCommand cmd = new SqlCommand("UPDATE recharge_card SET state=2 WHERE id=@id AND state=0", c))
        {
            cmd.Parameters.Add("@id", SqlDbType.Int).Value = id;
            c.Open();
            int n = cmd.ExecuteNonQuery();
            GoSelf(n == 1 ? "卡密已作废。" : "卡密无法作废（不存在或已用）。");
        }
    }

    private void DoGen()
    {
        decimal amount;
        int count;
        if (!decimal.TryParse(Request.Form["amount"], out amount) || amount <= 0 || amount > 5000) { GoSelf("面额不对。"); return; }
        if (!int.TryParse(Request.Form["count"], out count) || count <= 0 || count > 500) { GoSelf("数量请填 1~500。"); return; }

        int points;
        using (SqlConnection c0 = new SqlConnection(ConnStr))
        using (SqlCommand q = new SqlCommand("SELECT TOP 1 points FROM recharge_price WHERE amount=@a AND enabled=1", c0))
        {
            q.Parameters.Add("@a", SqlDbType.Decimal).Value = amount;
            c0.Open();
            object o = q.ExecuteScalar();
            points = (o == null || o == DBNull.Value) ? Convert.ToInt32(Math.Floor(amount * 100m)) : Convert.ToInt32(o);
        }

        string batch = DateTime.Now.ToString("yyyyMMddHHmmss");
        const string abc = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
        Random rnd = new Random(Guid.NewGuid().GetHashCode());
        int ok = 0;
        using (SqlConnection c = new SqlConnection(ConnStr))
        {
            c.Open();
            for (int i = 0; i < count; i++)
            {
                string code;
                do
                {
                    StringBuilder sb = new StringBuilder("R");
                    for (int k = 0; k < 15; k++) { sb.Append(abc[rnd.Next(abc.Length)]); }
                    code = sb.ToString();
                } while (CodeExists(c, code));

                using (SqlCommand ins = new SqlCommand("INSERT INTO recharge_card(code,points,amount,state,batchno) VALUES(@c,@p,@m,0,@b)", c))
                {
                    ins.Parameters.Add("@c", SqlDbType.VarChar, 32).Value = code;
                    ins.Parameters.Add("@p", SqlDbType.Int).Value = points;
                    ins.Parameters.Add("@m", SqlDbType.Decimal).Value = amount;
                    ins.Parameters.Add("@b", SqlDbType.VarChar, 20).Value = batch;
                    ins.ExecuteNonQuery();
                    ok++;
                }
            }
        }
        GoSelf("已生成 " + ok + " 张，" + amount.ToString("0.##") + " 元面额（" + points + " 点/张），批次 " + batch + "，可在下方导出 CSV。");
    }

    private static bool CodeExists(SqlConnection c, string code)
    {
        using (SqlCommand q = new SqlCommand("SELECT 1 FROM recharge_card WHERE code=@c", c))
        {
            q.Parameters.Add("@c", SqlDbType.VarChar, 32).Value = code;
            return q.ExecuteScalar() != null;
        }
    }

    private void DoCsv()
    {
        string batch = (Request["batch"] ?? "").Trim();
        StringBuilder sb = new StringBuilder();
        sb.Append("卡密,面额(元),点券,状态\r\n");
        using (SqlConnection c = new SqlConnection(ConnStr))
        using (SqlCommand cmd = new SqlCommand("SELECT code,amount,points,state FROM recharge_card WHERE (@b='' OR batchno=@b) AND state=0 ORDER BY id", c))
        {
            cmd.Parameters.Add("@b", SqlDbType.VarChar, 20).Value = batch;
            c.Open();
            using (SqlDataReader r = cmd.ExecuteReader())
            {
                while (r.Read())
                {
                    sb.Append(r.GetString(0)).Append(',')
                      .Append(r.GetDecimal(1).ToString("0.##")).Append(',')
                      .Append(r.GetInt32(2)).Append(',')
                      .Append("未使用").Append("\r\n");
                }
            }
        }
        Response.Clear();
        Response.ContentType = "text/csv";
        Response.AddHeader("Content-Disposition", "attachment; filename=recharge_cards_" + (batch == "" ? "all" : batch) + ".csv");
        Response.ContentEncoding = Encoding.UTF8;
        Response.BinaryWrite(Encoding.UTF8.GetPreamble());
        Response.Write(sb.ToString());
        Response.Flush();
        try { Response.End(); } catch (System.Threading.ThreadAbortException) { }
    }

    private static int ToInt(string s)
    {
        int v;
        return int.TryParse(s, out v) ? v : 0;
    }

    // 批量对账：把微信账单文字整段粘进来，按转账单号自动匹配待处理订单并到账
    private void DoBatch()
    {
        string text = Request.Form["text"] ?? "";
        if (text.Length > 200000) { text = text.Substring(0, 200000); }

        HashSet<string> tokens = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        foreach (Match mm in Regex.Matches(text, "[0-9A-Za-z_-]{8,64}")) { tokens.Add(mm.Value); }
        if (tokens.Count == 0) { GoSelf("粘贴内容里没有找到任何单号。"); return; }

        List<int> ids = new List<int>();
        List<string> accs = new List<string>();
        List<int> ptss = new List<int>();
        List<string> trs = new List<string>();

        using (SqlConnection c = new SqlConnection(ConnStr))
        {
            c.Open();
            using (SqlCommand cmd = new SqlCommand("SELECT id,account,points,tradeno FROM recharge_order WHERE state=0 AND ordertype='scan' AND tradeno IS NOT NULL ORDER BY id", c))
            using (SqlDataReader r = cmd.ExecuteReader())
            {
                while (r.Read())
                {
                    string tr = r.GetString(3);
                    if (tokens.Contains(tr))
                    {
                        ids.Add(r.GetInt32(0)); accs.Add(r.GetString(1)); ptss.Add(r.GetInt32(2)); trs.Add(tr);
                    }
                }
            }
            if (ids.Count == 0) { GoSelf("待处理订单里没有匹配到粘贴的单号（共识别 " + tokens.Count + " 个单号）。"); return; }

            int ok = 0, pts = 0;
            using (SqlTransaction t = c.BeginTransaction())
            {
                try
                {
                    for (int i = 0; i < ids.Count; i++)
                    {
                        using (SqlCommand u = new SqlCommand("UPDATE mabinogi.dbo.account SET points=ISNULL(points,0)+@p WHERE id=@a", c, t))
                        {
                            u.Parameters.Add("@p", SqlDbType.Int).Value = ptss[i];
                            u.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = accs[i];
                            if (u.ExecuteNonQuery() != 1) { continue; }
                        }
                        using (SqlCommand u2 = new SqlCommand("UPDATE recharge_order SET state=1, confirmtime=GETDATE(), operator='gm-batch', remark=ISNULL(remark,'')+N' 批量对账' WHERE id=@id AND state=0", c, t))
                        {
                            u2.Parameters.Add("@id", SqlDbType.Int).Value = ids[i];
                            if (u2.ExecuteNonQuery() == 1) { ok++; pts += ptss[i]; }
                        }
                    }
                    t.Commit();
                    GoSelf("批量确认 " + ok + " 笔，共 +" + pts + " 点券。");
                }
                catch (Exception ex) { try { t.Rollback(); } catch (Exception) { } GoSelf("批量确认失败，已全部回滚：" + ex.Message); }
            }
        }
    }
    private void Render()
    {
        string m = Session["RC_ADMIN_MSG"] as string;
        Session["RC_ADMIN_MSG"] = null;
        if (!string.IsNullOrEmpty(m)) { Msg("ok", m); }

        StringBuilder sb = new StringBuilder();
        sb.Append("<div class='card'><h2>待核销的扫码充值</h2>");
        sb.Append("<div class='tip' style='margin-bottom:10px'>核对微信/支付宝确实收到这笔钱，再点「确认到账」；点了就立刻加点券，不能撤销（只能手动扣回）。<br/>认「应付金额」那一列：带零头的那串数字就是这笔单子的唯一标识，微信里收到的钱数必须一分不差。</div>");
        sb.Append("<div class='tip' style='margin-bottom:10px'>本页 30 秒自动刷新：<span id='rf'>开</span>　<a class='btn' href='javascript:void(0)' onclick='rfToggle()'>暂停/继续</a>　<span style='color:#98a0b0'>当前 " + DateTime.Now.ToString("HH:mm:ss") + "</span></div>");
        sb.Append("<table><tr><th>单号</th><th>时间</th><th>账号</th><th>应付金额</th><th>点券</th><th>转账单号</th><th>备注</th><th>操作</th></tr>");
        int pending = 0;
        using (SqlConnection c = new SqlConnection(ConnStr))
        {
            c.Open();
            using (SqlCommand cmd = new SqlCommand("SELECT TOP 100 id,createtime,account,amount,ISNULL(payamount,amount) AS payamount,points,tradeno,remark FROM recharge_order WHERE state=0 AND ordertype='scan' ORDER BY id DESC", c))
            using (SqlDataReader r = cmd.ExecuteReader())
            {
                while (r.Read())
                {
                    pending++;
                    int id = r.GetInt32(0);
                    DateTime ct = r.GetDateTime(1);
                    decimal pay = r.GetDecimal(4);
                    bool expired = (DateTime.Now - ct).TotalMinutes > 30;
                    sb.Append("<tr><td>").Append(id)
                      .Append("</td><td>").Append(ct.ToString("MM-dd HH:mm"))
                      .Append("</td><td>").Append(HttpUtility.HtmlEncode(r.GetString(2)))
                      .Append("</td><td><b style='font-size:15px;color:#1f4fd8'>").Append(pay.ToString("0.00")).Append("</b> 元")
                      .Append(expired ? "<br/><span style='color:#a12f2f;font-size:12px'>已过期，别确认</span>" : "")
                      .Append("</td><td>").Append(r.GetInt32(5))
                      .Append("</td><td class='mono'>").Append(HttpUtility.HtmlEncode(r.IsDBNull(6) ? "" : r.GetString(6)))
                      .Append("</td><td>").Append(HttpUtility.HtmlEncode(r.IsDBNull(7) ? "" : r.GetString(7)))
                      .Append("</td><td>").Append(PostBtn("confirm", "id", id.ToString(), "确认到账", false)).Append(PostBtn("reject", "id", id.ToString(), "驳回", true)).Append("</td></tr>");
                }
            }
        }
        if (pending == 0) { sb.Append("<tr><td colspan='8' style='color:#98a0b0'>没有待处理的单子</td></tr>"); }
        sb.Append("</table></div>");

        // 批量对账
        sb.Append("<div class='card'><h2>批量对账（粘贴微信账单自动到账）</h2><form method='post' action='RechargeAdmin.aspx'>");
        sb.Append("<input type='hidden' name='csrf' value='" + Csrf() + "' />"); sb.Append("<input type='hidden' name='act' value='batch' />");
        sb.Append("<textarea name='text' rows='5' style='width:100%;padding:8px;border:1px solid #ccd3e0;border-radius:6px;font-size:13px;font-family:Consolas,monospace' placeholder='把微信「账单详情」里的整段文字复制进来，一条或多条都行'></textarea>");
        sb.Append("<div style='margin-top:10px'><button type='submit'>自动匹配并到账</button> <span class='tip'>只认单号：文本里出现哪个待处理订单的转账单号，就确认哪一笔；对不上的不动。</span></div></form></div>");
        // 生成卡密
        sb.Append("<div class='card'><h2>生成卡密</h2><form method='post' action='RechargeAdmin.aspx'>");
        sb.Append("<input type='hidden' name='csrf' value='" + Csrf() + "' />"); sb.Append("<input type='hidden' name='act' value='gen' />");
        sb.Append("面额(元) <input type='text' name='amount' value='10' style='width:90px' /> ");
        sb.Append("数量 <input type='text' name='count' value='10' style='width:70px' /> ");
        sb.Append("<button type='submit'>生成</button>");
        sb.Append("<span class='tip'> 面额与点券的对应关系取自 recharge_price 表，没有对应档位就按 100 点/元算。</span></form></div>");

        // 卡密列表
        sb.Append("<div class='card'><h2>未使用的卡密（最近 30 张）</h2><table><tr><th>卡密</th><th>面额</th><th>点券</th><th>批次</th><th>生成时间</th><th>操作</th></tr>");
        using (SqlConnection c = new SqlConnection(ConnStr))
        {
            c.Open();
            using (SqlCommand cmd = new SqlCommand("SELECT TOP 30 id,code,amount,points,batchno,createtime FROM recharge_card WHERE state=0 ORDER BY id DESC", c))
            using (SqlDataReader r = cmd.ExecuteReader())
            {
                bool any = false;
                while (r.Read())
                {
                    any = true;
                    sb.Append("<tr><td class='mono'>").Append(r.GetString(1))
                      .Append("</td><td>").Append(r.GetDecimal(2).ToString("0.##")).Append(" 元")
                      .Append("</td><td>").Append(r.GetInt32(3))
                      .Append("</td><td class='mono'>").Append(r.IsDBNull(4) ? "" : r.GetString(4))
                      .Append("</td><td>").Append(r.GetDateTime(5).ToString("MM-dd HH:mm"))
                      .Append("</td><td>").Append(PostBtn("void", "cardid", r.GetInt32(0).ToString(), "作废", true)).Append("</td></tr>");
                }
                if (!any) { sb.Append("<tr><td colspan='6' style='color:#98a0b0'>还没有卡密</td></tr>"); }
            }
        }
        sb.Append("</table>");
        sb.Append("<div style='margin-top:12px'>").Append(PostBtn("csv", "", "", "导出全部未使用卡密 CSV", false)).Append("</div></div>");

        // 已处理记录
        sb.Append("<div class='card'><h2>最近处理的记录</h2><table><tr><th>时间</th><th>账号</th><th>方式</th><th>金额</th><th>点券</th><th>状态</th><th>处理人</th></tr>");
        using (SqlConnection c = new SqlConnection(ConnStr))
        {
            c.Open();
            using (SqlCommand cmd = new SqlCommand("SELECT TOP 30 createtime,account,ordertype,amount,points,state,operator FROM recharge_order WHERE state<>0 ORDER BY id DESC", c))
            using (SqlDataReader r = cmd.ExecuteReader())
            {
                while (r.Read())
                {
                    int st = r.GetByte(5);
                    sb.Append("<tr><td>").Append(r.GetDateTime(0).ToString("MM-dd HH:mm"))
                      .Append("</td><td>").Append(HttpUtility.HtmlEncode(r.GetString(1)))
                      .Append("</td><td>").Append(r.GetString(2) == "card" ? "卡密" : "扫码")
                      .Append("</td><td>").Append(r.GetDecimal(3).ToString("0.##")).Append(" 元")
                      .Append("</td><td>").Append(r.GetInt32(4))
                      .Append("</td><td>").Append(st == 1 ? "已到账" : (st == 2 ? "已驳回" : (st == 3 ? "已取消" : "待确认")))
                      .Append("</td><td>").Append(HttpUtility.HtmlEncode(r.IsDBNull(6) ? "" : r.GetString(6)))
                      .Append("</td></tr>");
                }
            }
        }
        sb.Append("</table></div>");
        sb.Append("<script>var rf=setTimeout(function(){var e=document.activeElement;if(e&&(e.tagName=='TEXTAREA'||e.tagName=='INPUT')){rf=setTimeout(arguments.callee,10000);return;}location.reload();},30000);function rfToggle(){if(rf){clearTimeout(rf);rf=null;document.getElementById('rf').innerText='关';}else{location.reload();}}</script>");
        sb.Append("<div class='card'>").Append(PostBtn("logout", "", "", "退出口令", false)).Append(" ");
        sb.Append("<span class='tip'>玩家充值页：http://rd.343499.xyz:18085/webshop/recharge/Recharge.aspx</span></div>");

        BodyHtml = sb.ToString();
    }
}