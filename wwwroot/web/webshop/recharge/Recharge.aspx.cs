using System;
using System.Data;
using System.Data.SqlClient;
using System.Configuration;
using System.Text;
using System.Text.RegularExpressions;
using System.Web;

public partial class Recharge : System.Web.UI.Page
{
    public string WhoHtml = "";
    public string MsgHtml = "";
    public string BodyHtml = "";
    public string ShopUrl = "";

    private static string ConnStr
    {
        get { return ConfigurationManager.ConnectionStrings["webshop"].ConnectionString; }
    }

    private string Acc
    {
        get { return Session["RC_ACC"] as string; }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        string act = (Request.Form["act"] ?? "").Trim();
        // 「去商城买东西」按钮目标：有登录态就用 session 直接进商城，否则回原登录页
        string _k = Session["RC_KEY"] as string ?? "";
        ShopUrl = "../Login.aspx?old=1" + (_k.Length > 0 ? "&key=" + HttpUtility.UrlEncode(_k) : "");
        string _acc0 = Session["RC_ACC"] as string;
        if (!string.IsNullOrEmpty(_acc0))
        {
            string _sess = DataBase.GetUserSession(_acc0);
            if (!string.IsNullOrEmpty(_sess))
                ShopUrl = "../shoplogin.aspx?userid=" + HttpUtility.UrlEncode(_acc0) + "&key=" + _sess + "&type=1&sublocale=ServerGroup01";
        }
        // 从商城页面直接跳过来时复用商城登录态，免二次登录
        if (Session["RC_ACC"] == null && Session["UserInfo"] != null)
            Session["RC_ACC"] = ((UserInfo)Session["UserInfo"]).account;
        // 从游戏内置商城页面进入时带 acc（账号已存在即免密进入，只能充值不能改资料）
        if (Session["RC_ACC"] == null && act == "")
        {
            string accQ = (Request["acc"] ?? "").Trim();
            if (accQ.Length > 0 && accQ.Length <= 50 && BalanceOf(accQ) >= 0)
                Session["RC_ACC"] = accQ;
        }
        if (act == "login") { DoLogin(); return; }
        if (act == "logout") { Session.Remove("RC_ACC"); GoSelf(); return; }
        if (act == "scan") { DoScan(); return; }
        if (act == "cancel") { DoCancel(); return; }
        if (act == "card") { DoCard(); return; }
        Render();
    }

    // ---------- 基础 ----------
    private void GoSelf()
    {
        Response.Redirect("Recharge.aspx", false);
        Context.ApplicationInstance.CompleteRequest();
    }

    private void Flash(string kind, string text)
    {
        Session["RC_FLASH"] = kind + "|" + text;
        GoSelf();
    }

    private static string ClientIp()
    {
        string ip = HttpContext.Current.Request.ServerVariables["HTTP_X_FORWARDED_FOR"];
        if (!string.IsNullOrEmpty(ip)) { ip = ip.Split(',')[0].Trim(); }
        if (string.IsNullOrEmpty(ip)) { ip = HttpContext.Current.Request.UserHostAddress; }
        return ip == null ? "" : ip;
    }

    private static int LockRemain(string ip)
    {
        try
        {
            using (SqlConnection c = new SqlConnection(ConnStr))
            using (SqlCommand cmd = new SqlCommand("SELECT failcount, DATEDIFF(SECOND,lastfail,GETDATE()) FROM shop_login_fail WHERE ip=@ip", c))
            {
                cmd.Parameters.Add("@ip", SqlDbType.VarChar, 64).Value = ip;
                c.Open();
                using (SqlDataReader r = cmd.ExecuteReader())
                {
                    if (r.Read())
                    {
                        int cnt = r.GetInt32(0), diff = r.GetInt32(1);
                        if (cnt >= 5 && diff < 300) { return 300 - diff; }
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
            using (SqlConnection c = new SqlConnection(ConnStr))
            using (SqlCommand cmd = new SqlCommand(
                "MERGE shop_login_fail AS t USING (SELECT @ip AS ip) AS s ON t.ip=s.ip " +
                "WHEN MATCHED THEN UPDATE SET failcount = CASE WHEN DATEDIFF(MINUTE,t.lastfail,GETDATE())>=5 THEN 1 ELSE t.failcount+1 END, lastfail=GETDATE() " +
                "WHEN NOT MATCHED THEN INSERT (ip,failcount,lastfail) VALUES (@ip,1,GETDATE());", c))
            {
                cmd.Parameters.Add("@ip", SqlDbType.VarChar, 64).Value = ip;
                c.Open();
                cmd.ExecuteNonQuery();
            }
        }
        catch (Exception) { }
    }

    private static void ClearFail(string ip)
    {
        try
        {
            using (SqlConnection c = new SqlConnection(ConnStr))
            using (SqlCommand cmd = new SqlCommand("DELETE FROM shop_login_fail WHERE ip=@ip", c))
            {
                cmd.Parameters.Add("@ip", SqlDbType.VarChar, 64).Value = ip;
                c.Open();
                cmd.ExecuteNonQuery();
            }
        }
        catch (Exception) { }
    }

    private static string H(string s)
    {
        if (string.IsNullOrEmpty(s)) { return ""; }
        return HttpUtility.HtmlEncode(s);
    }

    private int PointsFor(decimal amount, bool isCustom)
    {
        if (!isCustom)
        {
            try
            {
                using (SqlConnection c = new SqlConnection(ConnStr))
                using (SqlCommand cmd = new SqlCommand("SELECT TOP 1 points FROM recharge_price WHERE amount=@a AND enabled=1", c))
                {
                    cmd.Parameters.Add("@a", SqlDbType.Decimal).Value = amount;
                    c.Open();
                    object o = cmd.ExecuteScalar();
                    if (o != null && o != DBNull.Value) { return Convert.ToInt32(o); }
                }
            }
            catch (Exception) { }
        }
        return Convert.ToInt32(Math.Floor(amount * 100m));
    }

    private int BalanceOf(string acc)
    {
        try
        {
            using (SqlConnection c = new SqlConnection(ConnStr))
            using (SqlCommand cmd = new SqlCommand("SELECT ISNULL(points,0) FROM mabinogi.dbo.account WHERE id=@a", c))
            {
                cmd.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = acc;
                c.Open();
                object o = cmd.ExecuteScalar();
                if (o != null && o != DBNull.Value) { return Convert.ToInt32(o); }
            }
        }
        catch (Exception) { }
        return -1;
    }

    // ---------- 动作 ----------
    private void DoLogin()
    {
        string id = (Request.Form["id"] ?? "").Trim();
        string pas = Request.Form["pas"] ?? "";
        string ip = ClientIp();
        int remain = LockRemain(ip);
        if (remain > 0) { Flash("err", "密码错误次数过多，请 " + ((remain + 59) / 60) + " 分钟后再试。"); return; }
        if (id.Length == 0) { Flash("err", "请填游戏账号。"); return; }

        UserInfo u = null;
        if (pas.Length == 0)
        {
            u = DataBase.GetUserInfoByUserid(id);
            if (u == null) { Flash("err", "没找到这个账号，检查一下再填。"); return; }
        }
        else
        {
            u = DataBase.GetUserInfo(id, DataBase.md5has(pas));
            if (u == null)
            {
                MarkFail(ip);
                Flash("err", "账号或密码错误。");
                return;
            }
            ClearFail(ip);
        }
        ClearFail(ip);
        Session["RC_ACC"] = string.IsNullOrEmpty(u.account) ? id : u.account;
        try
        {
            HttpCookie ck = new HttpCookie("G22_ACC", Session["RC_ACC"] as string);
            ck.Expires = DateTime.Now.AddDays(180);
            Response.Cookies.Add(ck);
        }
        catch { }
        Flash("ok", "登录成功，当前点券 " + u.points + " 点。");
    }

    private void DoScan()
    {
        string acc = Acc;
        if (string.IsNullOrEmpty(acc)) { Flash("err", "请先登录。"); return; }

        decimal amount;
        string amountRaw = (Request.Form["amount"] ?? "").Trim();
        string customRaw = (Request.Form["customamount"] ?? "").Trim();
        bool isCustom = amountRaw == "custom" || amountRaw.IndexOf("\u81ea\u5b9a\u4e49", StringComparison.Ordinal) >= 0;
        if (isCustom) { amountRaw = customRaw; }
        // 旧版页面在 IE 内核下会把按钮 innerHTML 当值提交（如 "<B>10 \u5143</B><SPAN>100 \u70b9</SPAN>"），只取第一个数字
        if (amountRaw.IndexOf('<') >= 0)
        {
            Match mm = Regex.Match(amountRaw, @"\d+(?:\.\d+)?");
            amountRaw = mm.Success ? mm.Value : "";
        }
        if (!decimal.TryParse(amountRaw, out amount) || amount <= 0 || amount > 5000)
        {
            Flash("err", "金额请填 0.01 ~ 5000 之间的数字。");
            return;
        }
        amount = Math.Round(amount, 2);

        string tn = (Request.Form["tradeno"] ?? "").Trim();
        if (tn.Length > 0 && (tn.Length < 4 || tn.Length > 64 || !Regex.IsMatch(tn, "^[0-9A-Za-z_\\-]+$")))
        {
            Flash("err", "转账单号可以不填；要填就填 4~64 位数字、字母、下划线、减号。");
            return;
        }
        if (tn.Length == 0) { tn = null; }

        string remark = (Request.Form["remark"] ?? "").Trim();
        if (remark.Length > 100) { remark = remark.Substring(0, 100); }

        int points = PointsFor(amount, isCustom);
        decimal pay = MakePayAmount(amount);
        if (pay <= 0m) { Flash("err", "待支付订单太多，过一分钟再提交。"); return; }

        try
        {
            using (SqlConnection c = new SqlConnection(ConnStr))
            using (SqlCommand cmd = new SqlCommand(
                "INSERT INTO recharge_order(ordertype,account,amount,payamount,points,tradeno,state,remark) VALUES('scan',@a,@m,@pay,@p,@t,0,@r)", c))
            {
                cmd.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = acc;
                cmd.Parameters.Add("@m", SqlDbType.Decimal).Value = amount;
                cmd.Parameters.Add("@pay", SqlDbType.Decimal).Value = pay;
                cmd.Parameters.Add("@p", SqlDbType.Int).Value = points;
                cmd.Parameters.Add("@t", SqlDbType.VarChar, 64).Value = (object)tn ?? DBNull.Value;
                cmd.Parameters.Add("@r", SqlDbType.NVarChar, 200).Value = remark;
                c.Open();
                cmd.ExecuteNonQuery();
            }
            Flash("ok", "已生成应付金额 " + pay.ToString("0.00") + " 元，请在下方扫码付款（金额要精确到分）。");
        }
        catch (SqlException ex)
        {
            if (ex.Number == 2601 || ex.Number == 2627) { Flash("err", "这个转账单号已经提交过了，别重复提交。"); }
            else { Flash("err", "提交失败：" + H(ex.Message)); }
        }
    }

    // 取消待支付单，方便换金额
    private void DoCancel()
    {
        string acc = Acc;
        if (string.IsNullOrEmpty(acc)) { Flash("err", "请先登录。"); return; }
        int id;
        if (!int.TryParse(Request.Form["id"], out id)) { Flash("err", "参数不对，请刷新后重试。"); return; }
        try
        {
            using (SqlConnection c = new SqlConnection(ConnStr))
            using (SqlCommand cmd = new SqlCommand("UPDATE recharge_order SET state=3 WHERE id=@id AND account=@a AND state=0 AND ordertype='scan'", c))
            {
                cmd.Parameters.Add("@id", SqlDbType.Int).Value = id;
                cmd.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = acc;
                c.Open();
                int n = cmd.ExecuteNonQuery();
                Flash(n > 0 ? "ok" : "err", n > 0 ? "已取消这笔，可以重新选金额。" : "这笔已经不能取消了，刷新看看。");
            }
        }
        catch (Exception ex) { Flash("err", "取消失败：" + H(ex.Message)); }
    }
    // 生成唯一应付金额：档位金额 + 0.01~0.99 的分位，30 分钟内不与待支付单重复
    private static decimal MakePayAmount(decimal amount)
    {
        Random rnd = new Random(Guid.NewGuid().GetHashCode());
        using (SqlConnection c = new SqlConnection(ConnStr))
        {
            c.Open();
            for (int i = 0; i < 40; i++)
            {
                decimal p = amount + rnd.Next(1, 100) / 100m;
                using (SqlCommand q = new SqlCommand(
                    "SELECT COUNT(*) FROM recharge_order WHERE state=0 AND ordertype='scan' AND payamount=@p AND createtime > DATEADD(MINUTE,-30,GETDATE())", c))
                {
                    q.Parameters.Add("@p", SqlDbType.Decimal).Value = p;
                    if (Convert.ToInt32(q.ExecuteScalar()) == 0) { return p; }
                }
            }
        }
        return 0m;
    }
    private void DoCard()
    {
        string acc = Acc;
        if (string.IsNullOrEmpty(acc)) { Flash("err", "请先登录。"); return; }
        string code = (Request.Form["code"] ?? "").Trim().ToUpperInvariant();
        if (code.Length < 6 || code.Length > 32) { Flash("err", "卡密格式不对。"); return; }

        using (SqlConnection c = new SqlConnection(ConnStr))
        {
            c.Open();
            using (SqlTransaction tran = c.BeginTransaction())
            {
                try
                {
                    int cardId = 0, points = 0; decimal amount = 0m; byte cardState = 0; bool found = false;
                    using (SqlCommand q = new SqlCommand("SELECT id,points,amount,state FROM recharge_card WITH (UPDLOCK,ROWLOCK) WHERE code=@c", c, tran))
                    {
                        q.Parameters.Add("@c", SqlDbType.VarChar, 32).Value = code;
                        using (SqlDataReader r = q.ExecuteReader())
                        {
                            if (r.Read())
                            {
                                found = true;
                                cardId = r.GetInt32(0);
                                points = r.GetInt32(1);
                                amount = r.GetDecimal(2);
                                cardState = r.GetByte(3);
                            }
                        }
                    }
                    if (!found) { tran.Rollback(); Flash("err", "卡密不存在。"); return; }
                    if (cardState != 0) { tran.Rollback(); Flash("err", "这张卡已经被使用或作废了。"); return; }

                    using (SqlCommand u = new SqlCommand("UPDATE recharge_card SET state=1, usedby=@a, usedtime=GETDATE() WHERE id=@id AND state=0", c, tran))
                    {
                        u.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = acc;
                        u.Parameters.Add("@id", SqlDbType.Int).Value = cardId;
                        if (u.ExecuteNonQuery() != 1) { tran.Rollback(); Flash("err", "兑换失败，请重试。"); return; }
                    }

                    using (SqlCommand u2 = new SqlCommand("UPDATE mabinogi.dbo.account SET points=ISNULL(points,0)+@p WHERE id=@a", c, tran))
                    {
                        u2.Parameters.Add("@p", SqlDbType.Int).Value = points;
                        u2.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = acc;
                        if (u2.ExecuteNonQuery() != 1) { tran.Rollback(); Flash("err", "账号不存在，兑换失败。"); return; }
                    }

                    using (SqlCommand ins = new SqlCommand(
                        "INSERT INTO recharge_order(ordertype,account,amount,points,tradeno,cardid,state,confirmtime,operator,remark) " +
                        "VALUES('card',@a,@m,@p,@t,@cid,1,GETDATE(),'self',N'卡密自助兑换')", c, tran))
                    {
                        ins.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = acc;
                        ins.Parameters.Add("@m", SqlDbType.Decimal).Value = amount;
                        ins.Parameters.Add("@p", SqlDbType.Int).Value = points;
                        ins.Parameters.Add("@t", SqlDbType.VarChar, 64).Value = code;
                        ins.Parameters.Add("@cid", SqlDbType.Int).Value = cardId;
                        ins.ExecuteNonQuery();
                    }

                    tran.Commit();
                    Flash("ok", "兑换成功，已到账 " + points + " 点券。");
                }
                catch (Exception ex)
                {
                    try { tran.Rollback(); } catch (Exception) { }
                    Flash("err", "兑换失败：" + H(ex.Message));
                }
            }
        }
    }

    // 待支付卡片：显示唯一应付金额
    private bool AppendPending(StringBuilder sb, string acc)
    {
        try
        {
            using (SqlConnection c = new SqlConnection(ConnStr))
            using (SqlCommand cmd = new SqlCommand(
                "SELECT TOP 1 id,payamount,points,createtime FROM recharge_order WHERE account=@a AND state=0 AND ordertype='scan' AND payamount IS NOT NULL AND createtime > DATEADD(MINUTE,-30,GETDATE()) ORDER BY id DESC", c))
            {
                cmd.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = acc;
                c.Open();
                using (SqlDataReader r = cmd.ExecuteReader())
                {
                    if (!r.Read()) { return false; }
                    int id = r.GetInt32(0);
                    decimal pay = r.GetDecimal(1);
                    int pts = r.GetInt32(2);
                    DateTime t = r.GetDateTime(3);
                    int left = 30 - (int)(DateTime.Now - t).TotalMinutes;
                    if (left < 1) { left = 1; }

                    sb.Append("<div class='card' style='border-color:#2f6feb'><h2>第 2 步：扫码付款（订单 #").Append(id).Append("）</h2>")
                      .Append("<div style='font-size:34px;font-weight:700;color:#1f4fd8;letter-spacing:1px;margin:4px 0 0'>").Append(pay.ToString("0.00")).Append(" <small style='font-size:14px;font-weight:400'>元</small></div>")
                      .Append("<div class='tip' style='margin:0 0 6px'>付款时输入金额要精确到分，多一分少一分都匹配不上。</div>")
                      .Append("<div class='qrbox'>");

                    string qr = Server.MapPath("~/webshop/images/pay/pay.png");
                    if (System.IO.File.Exists(qr))
                        sb.Append("<img src='../images/pay/pay.png?t=").Append(DateTime.Now.ToString("yyyyMMddHHmm")).Append("' alt='收款码' style='width:180px;height:auto' />");
                    else
                        sb.Append("<div class='none'>服主还没上传收款码<br/>请联系服主</div>");

                    sb.Append("</div><div class='tip' style='text-align:center'>扫码付 <b>").Append(pay.ToString("0.00")).Append(" 元</b>，系统自动确认并加 ").Append(pts).Append(" 点券，不用找服主。这笔 ").Append(left).Append(" 分钟内有效。</div>")
                      .Append("<form method='post' action='Recharge.aspx' style='text-align:center;margin:12px 0 0'><input type='hidden' name='act' value='cancel' /><input type='hidden' name='id' value='").Append(id).Append("' /><button class='ghost' type='submit' style='padding:5px 14px;font-size:12px'>取消这笔，重新选金额</button></form>")
                      .Append("</div>");
                    return true;
                }
            }
        }
        catch (Exception) { }
        return false;
    }    // ---------- 渲染 ----------
    private void Render()
    {
        string flash = Session["RC_FLASH"] as string;
        Session["RC_FLASH"] = null;
        if (!string.IsNullOrEmpty(flash))
        {
            int i = flash.IndexOf('|');
            string kind = flash.Substring(0, i);
            string text = flash.Substring(i + 1);
            MsgHtml = "<div class='msg " + kind + "'>" + H(text) + "</div>";
        }

        string acc = Acc;
        if (string.IsNullOrEmpty(acc))
        {
            WhoHtml = "<span>未登录</span>";
            BodyHtml =
                "<div class='card'><h2>填一下你的游戏账号</h2>" +
                "<form method='post' action='Recharge.aspx'>" +
                "<input type='hidden' name='act' value='login' />" +
                "<div class='row'><label>账号</label><input type='text' name='id' maxlength='50' autocomplete='off' /></div>" +
                "<div class='row'><label>密码</label><input type='password' name='pas' maxlength='50' placeholder='可不填' /></div>" +
                "<div class='row'><button type='submit'>登录</button></div>" +
                "</form>" +
                "<div class='tip'>填账号就能充值，密码可以不填（填了会校验）。连续错 5 次锁 5 分钟。</div></div>";
            return;
        }

        int bal = BalanceOf(acc);
        WhoHtml = "<span>账号 <b>" + H(acc) + "</b></span> " +
                  "<form method='post' action='Recharge.aspx' style='display:inline'><input type='hidden' name='act' value='logout' /><button class='ghost' type='submit' style='padding:4px 10px;font-size:12px;margin-left:8px'>退出</button></form>";

        StringBuilder sb = new StringBuilder();

        // 余额
        sb.Append("<div class='card'><h2>当前点券</h2><div class='balance'>")
          .Append(bal < 0 ? "读取失败" : bal.ToString())
          .Append("<small>点</small></div></div>");

        bool hasPending = AppendPending(sb, acc);

                // 第 1 步：选金额（大按钮，一键下单）
        sb.Append("<div class='card'><h2>").Append(hasPending ? "换个金额（重新下单）" : "选充值金额").Append("</h2>");
        if (hasPending)
            sb.Append("<div class='tip' style='margin-bottom:10px'>上面那笔还没付；换金额会生成新的一单，旧单自动作废。</div>");
        else
            sb.Append("<div class='tip' style='margin-bottom:10px'>点一下金额，系统给你一个<b>专属应付金额</b>（带几分零头），下一屏显示收款码。</div>");

        sb.Append("<form method='post' action='Recharge.aspx' id='amtForm'><input type='hidden' name='act' value='scan' /><input type='hidden' name='amount' id='amtField' value='' />");
        sb.Append("<div class='amts'>");
        try
        {
            using (SqlConnection c = new SqlConnection(ConnStr))
            using (SqlCommand cmd = new SqlCommand("SELECT amount,points,label FROM recharge_price WHERE enabled=1 ORDER BY amount", c))
            {
                c.Open();
                using (SqlDataReader r = cmd.ExecuteReader())
                {
                    while (r.Read())
                    {
                        string amt = r.GetDecimal(0).ToString("0.##");
                        string pts = r.IsDBNull(1) ? "" : r.GetInt32(1).ToString();
                        sb.Append("<button type='button' class='amt' onclick=\"document.getElementById('amtField').value='").Append(amt)
                          .Append("';document.getElementById('amtForm').submit();\"><b>").Append(amt).Append(" 元</b><span>")
                          .Append(pts).Append(" 点</span></button>");
                    }
                }
            }
        }
        catch (Exception) { }
        sb.Append("</div>");
        sb.Append("<div style='margin-top:4px'><a href='javascript:;' onclick=\"var d=document.getElementById('adv');d.style.display=(d.style.display=='none'?'block':'none');return false;\" style='font-size:12px;color:#7b8396;text-decoration:none'>更多设置（自定义金额 / 转账单号 / 备注 · 可不填）</a></div>");
        sb.Append("<div id='adv' style='display:none;margin-top:12px;border-top:1px dashed #e3e8f2;padding-top:12px'>");
        sb.Append("<div class='row'><label>自定义</label><input type='text' name='customamount' placeholder='填金额（元），100 点/元' /></div>");
        sb.Append("<div class='row'><label>转账单号</label><input type='text' name='tradeno' maxlength='64' placeholder='可不填' /></div>");
        sb.Append("<div class='row'><label>备注</label><input type='text' name='remark' maxlength='100' placeholder='可不填' /></div>");
        sb.Append("<div class='row'><button type='button' class='ghost' onclick=\"document.getElementById('amtField').value='custom';document.getElementById('amtForm').submit();\">按自定义金额下单</button></div>");
        sb.Append("</div></form></div>");
        // 卡密（默认折叠）
        sb.Append("<div class='card'><h2 style='cursor:pointer' onclick=\"var d=document.getElementById('cardBox');d.style.display=(d.style.display=='none'?'block':'none');\">卡密兑换 <span style='font-weight:normal;font-size:12px;color:#7b8396'>（有卡密点这里）</span></h2>");
        sb.Append("<div id='cardBox' style='display:none'><form method='post' action='Recharge.aspx'>");
        sb.Append("<input type='hidden' name='act' value='card' />");
        sb.Append("<div class='row'><label>卡密</label><input type='text' name='code' maxlength='32' placeholder='输入卡密，提交后立即到账' /></div>");
        sb.Append("<div class='row'><button type='submit'>立即兑换</button></div></form>");
        sb.Append("<div class='tip'>卡密一次性使用，兑换后立刻加点券，不需要等确认。</div></div></div>");
// 记录
        sb.Append("<div class='card'><h2>我的充值记录</h2><table><tr><th>时间</th><th>方式</th><th>金额</th><th>点券</th><th>状态</th></tr>");
        try
        {
            using (SqlConnection c = new SqlConnection(ConnStr))
            using (SqlCommand cmd = new SqlCommand(
                "SELECT TOP 10 createtime, ordertype, amount, points, state FROM recharge_order WHERE account=@a ORDER BY id DESC", c))
            {
                cmd.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = acc;
                c.Open();
                using (SqlDataReader r = cmd.ExecuteReader())
                {
                    bool any = false;
                    while (r.Read())
                    {
                        any = true;
                        int st = r.GetByte(4);
                        string stText = st == 1 ? "<span class='st1'>已到账</span>" : (st == 0 ? "<span class='st0'>等待付款</span>" : (st == 2 ? "<span class='st2'>已驳回</span>" : "<span class='st2'>已取消</span>"));
                        sb.Append("<tr><td>").Append(r.GetDateTime(0).ToString("MM-dd HH:mm"))
                          .Append("</td><td>").Append(r.GetString(1) == "card" ? "卡密" : "扫码")
                          .Append("</td><td>").Append(r.GetDecimal(2).ToString("0.##")).Append(" 元")
                          .Append("</td><td>").Append(r.GetInt32(3))
                          .Append("</td><td>").Append(stText).Append("</td></tr>");
                    }
                    if (!any) { sb.Append("<tr><td colspan='5' style='color:#98a0b0'>还没有记录</td></tr>"); }
                }
            }
        }
        catch (Exception) { sb.Append("<tr><td colspan='5'>读取失败</td></tr>"); }
        sb.Append("</table></div>");

        BodyHtml = sb.ToString();
    }
}