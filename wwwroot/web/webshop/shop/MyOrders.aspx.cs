using System;
using System.Text;
using System.Data;
using System.Data.SqlClient;
using System.Configuration;
using System.Web;

public partial class shop_MyOrders : System.Web.UI.Page
{
    private const int PageSize = 10;
    protected string K = "";

    protected void Page_Load(object sender, EventArgs e)
    {
        string key = Request["key"];
        if (string.IsNullOrEmpty(key))
        {
            Session["ErrMsg"] = "信息无效，请关闭页面重新打开.";
            Response.Redirect("../err.aspx");
            return;
        }
        if (Session["UserInfo"] == null || ((UserInfo)Session["UserInfo"]).key != key)
        {
            Session["LoginMsg"] = "用户信息过期，请重新登录.";
            Response.Redirect("../Login.aspx?key=" + key);
            return;
        }

        UserInfo user = (UserInfo)Session["UserInfo"];
        UserInfo latest = DataBase.GetUserInfo(user.account, user.password);
        if (latest == null)
        {
            Session["LoginMsg"] = "用户信息过期，请重新登录.";
            Response.Redirect("../Login.aspx?key=" + key);
            return;
        }
        user.points = latest.points;
        user.credits = latest.credits;
        Session["UserInfo"] = user;

        points.InnerText = user.points.ToString();
        credits.InnerText = user.credits.ToString();

        // 导航统一为服务端生成的真实链接（不依赖 javascript:）
        K = Server.HtmlEncode(key);
        charname.HRef = "../selectuser.aspx?key=" + HttpUtility.UrlEncode(key);
        charname.InnerText = string.IsNullOrEmpty(user.selectcharname) ? "未选择" : user.selectcharname;

        int page = 1;
        int.TryParse(Request["page"], out page);
        if (page < 1) page = 1;

        string connString = ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        int total = 0;
        StringBuilder sb = new StringBuilder();

        using (SqlConnection conn = new SqlConnection(connString))
        {
            conn.Open();

            using (SqlCommand cmdCount = new SqlCommand("SELECT COUNT(*) FROM [order] WHERE account=@acc", conn))
            {
                cmdCount.Parameters.Add("@acc", SqlDbType.VarChar, 50).Value = user.account;
                object o = cmdCount.ExecuteScalar();
                if (o != null && o != DBNull.Value) total = Convert.ToInt32(o);
            }

            int maxPage = total == 0 ? 1 : (total + PageSize - 1) / PageSize;
            if (page > maxPage) page = maxPage;

            string sql = "SELECT order_no, productname, quantity, cost, buytype, charname, state, createtime FROM ("
                + "SELECT ROW_NUMBER() OVER (ORDER BY createtime DESC, order_no DESC) AS rn, order_no, productname, quantity, cost, buytype, charname, state, createtime "
                + "FROM [order] WHERE account=@acc) t WHERE rn BETWEEN @s AND @e ORDER BY rn";

            using (SqlCommand cmd = new SqlCommand(sql, conn))
            {
                cmd.Parameters.Add("@acc", SqlDbType.VarChar, 50).Value = user.account;
                cmd.Parameters.Add("@s", SqlDbType.Int).Value = (page - 1) * PageSize + 1;
                cmd.Parameters.Add("@e", SqlDbType.Int).Value = page * PageSize;

                using (SqlDataReader r = cmd.ExecuteReader())
                {
                    if (!r.HasRows)
                    {
                        sb.Append("<div class=\"m-empty\">还没有购买记录，去商城逛逛吧。</div>");
                    }
                    else
                    {
                        sb.Append("<table class=\"m-table\"><tr><th style=\"width:86px;\">订单号</th><th>商品</th>"
                            + "<th style=\"width:46px;\">数量</th><th style=\"width:96px;\">消耗</th>"
                            + "<th style=\"width:96px;\">角色</th><th style=\"width:132px;\">时间</th><th style=\"width:70px;\">状态</th></tr>");
                        while (r.Read())
                        {
                            string orderNo = r["order_no"] == DBNull.Value ? "" : Convert.ToString(r["order_no"]);
                            string pname = r["productname"] == DBNull.Value ? "" : Convert.ToString(r["productname"]);
                            int qty = r["quantity"] == DBNull.Value ? 0 : Convert.ToInt32(r["quantity"]);
                            int cost = r["cost"] == DBNull.Value ? 0 : Convert.ToInt32(r["cost"]);
                            string buytype = r["buytype"] == DBNull.Value ? "" : Convert.ToString(r["buytype"]).Trim();
                            string charName = r["charname"] == DBNull.Value ? "" : Convert.ToString(r["charname"]);
                            int state = r["state"] == DBNull.Value ? -99 : Convert.ToInt32(r["state"]);
                            string time = r["createtime"] == DBNull.Value ? "" : Convert.ToDateTime(r["createtime"]).ToString("yyyy-MM-dd HH:mm");

                            string cur = buytype == "2" ? " 积分" : " 点券";
                            string stateHtml;
                            if (state == 1) stateHtml = "<span class=\"m-ok\">已完成</span>";
                            else if (state == 0) stateHtml = "<span class=\"m-wait\">待发货</span>";
                            else if (state == 2) stateHtml = "<span class=\"m-fail\">已取消</span>";
                            else stateHtml = "<span>状态" + state + "</span>";

                            sb.Append("<tr>");
                            sb.Append("<td>" + HttpUtility.HtmlEncode(orderNo) + "</td>");
                            sb.Append("<td class=\"name\">" + HttpUtility.HtmlEncode(pname) + "</td>");
                            sb.Append("<td>" + qty + "</td>");
                            sb.Append("<td>" + cost.ToString("N0") + cur + "</td>");
                            sb.Append("<td>" + HttpUtility.HtmlEncode(charName) + "</td>");
                            sb.Append("<td>" + time + "</td>");
                            sb.Append("<td>" + stateHtml + "</td>");
                            sb.Append("</tr>");
                        }
                        sb.Append("</table>");
                    }
                }
            }

            orderlist.InnerHtml = sb.ToString();
            pagedh.InnerHtml = BuildPager(page, (total + PageSize - 1) / PageSize, total, key);
        }
    }

    private static string BuildPager(int page, int maxPage, int total, string key)
    {
        if (maxPage <= 1) return total == 0 ? "" : "<div class=\"m-pager\">共 " + total + " 条</div>";

        StringBuilder p = new StringBuilder();
        p.Append("<div class=\"m-pager\">共 " + total + " 条　");
        string baseUrl = "MyOrders.aspx?key=" + HttpUtility.UrlEncode(key) + "&page=";

        if (page > 1) p.Append("<a href=\"" + baseUrl + (page - 1) + "\">上一页</a>");

        int start = page - 3; if (start < 1) start = 1;
        int end = start + 6; if (end > maxPage) end = maxPage;

        for (int i = start; i <= end; i++)
        {
            if (i == page) p.Append("<span class=\"on\">" + i + "</span>");
            else p.Append("<a href=\"" + baseUrl + i + "\">" + i + "</a>");
        }

        if (page < maxPage) p.Append("<a href=\"" + baseUrl + (page + 1) + "\">下一页</a>");
        p.Append("</div>");
        return p.ToString();
    }
}