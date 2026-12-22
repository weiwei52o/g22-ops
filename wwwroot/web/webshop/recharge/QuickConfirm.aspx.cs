using System;
using System.Data;
using System.Data.SqlClient;
using System.Configuration;
using System.Security.Cryptography;
using System.Text;
using System.Web;

public partial class QuickConfirm : System.Web.UI.Page
{
    private static readonly string Secret = ConfigurationManager.AppSettings["QcToken"];

    private static string ConnStr
    {
        get { return ConfigurationManager.ConnectionStrings["webshop"].ConnectionString; }
    }

    public static string Sign(int id)
    {
        using (MD5 md5 = MD5.Create())
        {
            byte[] b = md5.ComputeHash(Encoding.UTF8.GetBytes("qc|" + id + "|" + Secret));
            StringBuilder sb = new StringBuilder();
            foreach (byte x in b) { sb.Append(x.ToString("x2")); }
            return sb.ToString();
        }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        Response.ContentType = "text/html";
        Response.ContentEncoding = Encoding.UTF8;

        int id;
        if (!int.TryParse(Request.QueryString["id"], out id) || id <= 0) { Msg("链接不完整", "缺少订单号。", false); return; }
        string sig = (Request.QueryString["sig"] ?? "").Trim().ToLowerInvariant();
        if (sig != Sign(id)) { Msg("链接无效", "签名不对，请从推送消息里重新打开。", false); return; }

        string act = (Request.Form["act"] ?? "").Trim();
        if (act == "ok" || act == "no") { DoAct(id, act == "ok"); return; }
        Show(id);
    }

    private void DoAct(int id, bool ok)
    {
        string acc = null; int points = 0; byte state = 0;
        using (SqlConnection c = new SqlConnection(ConnStr))
        {
            c.Open();
            using (SqlTransaction tran = c.BeginTransaction())
            {
                using (SqlCommand q = new SqlCommand("SELECT account,points,state FROM recharge_order WITH (UPDLOCK,ROWLOCK) WHERE id=@id", c, tran))
                {
                    q.Parameters.Add("@id", SqlDbType.Int).Value = id;
                    using (SqlDataReader r = q.ExecuteReader())
                    {
                        if (!r.Read()) { tran.Rollback(); Msg("订单不存在", "这笔单已经不在库里了（测试单被清理，或玩家取消后删掉了）。到 GM 后台「充值」页看当前的待核销单子。", false); return; }
                        acc = r.GetString(0); points = r.GetInt32(1); state = r.GetByte(2);
                    }
                }
                if (state != 0) { tran.Rollback(); Msg("已经处理过了", "订单 #" + id + " 当前状态不是待确认，未重复操作。", false); return; }

                using (SqlCommand u = new SqlCommand("UPDATE recharge_order SET state=@s, confirmtime=GETDATE(), operator='phone' WHERE id=@id AND state=0", c, tran))
                {
                    u.Parameters.Add("@s", SqlDbType.TinyInt).Value = ok ? (byte)1 : (byte)2;
                    u.Parameters.Add("@id", SqlDbType.Int).Value = id;
                    if (u.ExecuteNonQuery() != 1) { tran.Rollback(); Msg("操作失败", "状态已变化，请刷新后台。", false); return; }
                }

                if (ok)
                {
                    using (SqlCommand u2 = new SqlCommand("UPDATE mabinogi.dbo.account SET points=ISNULL(points,0)+@p WHERE id=@a", c, tran))
                    {
                        u2.Parameters.Add("@p", SqlDbType.Int).Value = points;
                        u2.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = acc;
                        if (u2.ExecuteNonQuery() != 1) { tran.Rollback(); Msg("账号不存在", "未找到账号 " + acc + "，未加点。", false); return; }
                    }
                }
                tran.Commit();
            }
        }
        if (ok) { Msg("已到账", "订单 #" + id + "：账号 " + acc + " 加 " + points + " 点券，已即时生效。", true); }
        else { Msg("已驳回", "订单 #" + id + " 已标记驳回，未加点。", false); }
    }

    private void Show(int id)
    {
        string acc = ""; decimal amount = 0, pay = 0; int points = 0; DateTime t = DateTime.Now; int state = 0;
        using (SqlConnection c = new SqlConnection(ConnStr))
        using (SqlCommand q = new SqlCommand("SELECT account,amount,ISNULL(payamount,amount),points,createtime,state FROM recharge_order WHERE id=@id", c))
        {
            q.Parameters.Add("@id", SqlDbType.Int).Value = id;
            c.Open();
            using (SqlDataReader r = q.ExecuteReader())
            {
                if (!r.Read()) { Msg("订单不存在", "这笔单已经不在库里了（测试单被清理，或玩家取消后删掉了）。到 GM 后台「充值」页看当前的待核销单子。", false); return; }
                acc = r.GetString(0); amount = r.GetDecimal(1); pay = r.GetDecimal(2); points = r.GetInt32(3); t = r.GetDateTime(4); state = r.GetByte(5);
            }
        }
        string sig = Sign(id);
        StringBuilder sb = new StringBuilder();
        sb.Append("<!DOCTYPE html><html><head><meta charset='utf-8'/><meta name='viewport' content='width=device-width,initial-scale=1'/><title>充值确认</title>")
          .Append("<style>*{box-sizing:border-box}html,body{max-width:100%;overflow-x:hidden}body{margin:0;background:#f2f4f8;font-family:-apple-system,'Segoe UI',sans-serif;color:#1d2433}")
          .Append(".wrap{max-width:460px;width:100%;margin:0 auto;padding:18px}")
          .Append(".card{background:#fff;border-radius:14px;padding:20px;max-width:100%;box-shadow:0 2px 12px rgba(20,30,60,.08)}")
          .Append("h1{font-size:17px;margin:0 0 12px}")
          .Append(".big{font-size:32px;font-weight:700;color:#1f4fd8;margin:10px 0}")
          .Append(".row{font-size:14px;color:#5a6478;margin:6px 0}")
          .Append(".row b{color:#1d2433}")
          .Append("button{width:100%;padding:14px;border:0;border-radius:10px;font-size:16px;margin-top:14px}")
          .Append(".ok{background:#1f6feb;color:#fff}.no{background:#eef1f7;color:#5a6478}")
          .Append(".tip{font-size:12px;color:#98a0b0;margin-top:12px;line-height:1.6}</style></head><body><div class='wrap'><div class='card'>");

        if (state == 0)
        {
            sb.Append("<h1>确认这笔充值到账？</h1>")
              .Append("<div class='big'>").Append(pay.ToString("0.00")).Append(" <small style='font-size:14px;font-weight:400'>元</small></div>")
              .Append("<div class='row'>订单 <b>#").Append(id).Append("</b> · ").Append(t.ToString("MM-dd HH:mm")).Append("</div>")
              .Append("<div class='row'>账号 <b>").Append(H(acc)).Append("</b></div>")
              .Append("<div class='row'>加 <b>").Append(points).Append("</b> 点券（面额 ").Append(amount.ToString("0.##")).Append(" 元档）</div>")
              .Append("<form method='post' action='QuickConfirm.aspx?id=").Append(id).Append("&sig=").Append(sig).Append("'>")
              .Append("<button class='ok' name='act' value='ok' type='submit'>确认到账</button>")
              .Append("<button class='no' name='act' value='no' type='submit'>驳回</button></form>")
              .Append("<div class='tip'>确认前请先看一眼微信账单里确实有 ").Append(pay.ToString("0.00")).Append(" 元这笔。点了立即加点，不可撤销。</div>");
        }
        else
        {
            string st = state == 1 ? "已到账" : (state == 2 ? "已驳回" : (state == 3 ? "已取消" : "状态异常"));
            sb.Append("<h1>订单 #").Append(id).Append(" ").Append(st).Append("</h1>")
              .Append("<div class='row'>账号 <b>").Append(H(acc)).Append("</b>，").Append(points).Append(" 点券</div>")
              .Append("<div class='tip'>这笔已经处理过，不用再点。</div>");
        }
        sb.Append("</div></div></body></html>");
        Response.Write(sb.ToString());
    }

    private void Msg(string title, string text, bool ok)
    {
        string color = ok ? "#1f7a3d" : "#a03a2f";
        StringBuilder sb = new StringBuilder();
        sb.Append("<!DOCTYPE html><html><head><meta charset='utf-8'/><meta name='viewport' content='width=device-width,initial-scale=1'/><style>")
          .Append("body{margin:0;background:#f2f4f8;font-family:-apple-system,'Segoe UI',sans-serif}.wrap{max-width:460px;width:100%;margin:0 auto;padding:18px}")
          .Append(".card{background:#fff;border-radius:14px;padding:22px;box-shadow:0 2px 12px rgba(20,30,60,.08)}")
          .Append("h1{font-size:18px;margin:0 0 10px;color:").Append(color).Append("}p{font-size:14px;color:#5a6478;line-height:1.6;margin:0}")
          .Append("</style></head><body><div class='wrap'><div class='card'><h1>").Append(H(title)).Append("</h1><p>").Append(H(text)).Append("</p></div></div></body></html>");
        Response.Write(sb.ToString());
    }
    private static string H(string s)
    {
        return (s ?? "").Replace("&", "&amp;").Replace("<", "&lt;").Replace(">", "&gt;").Replace("\"", "&quot;");
    }
}