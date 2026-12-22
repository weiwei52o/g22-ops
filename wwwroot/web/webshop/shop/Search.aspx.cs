using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Text;
using System.Web;
using System.Web.UI;

public partial class shop_Search : System.Web.UI.Page
{
    // 供 aspx 内联使用
    protected string K = "";
    protected string Q = "";
    protected string T = "";

    const int PageSize = 12;

    protected void Page_Load(object sender, EventArgs e)
    {
        string key = Request["key"];
        string qraw = GetRawQuery("q").Trim();
        string t = (Request["t"] ?? "").Trim();
        int page = 1;
        int.TryParse(Request["page"], out page);
        if (page < 1) page = 1;

        K = Server.HtmlEncode(key ?? "");
        Q = Server.HtmlEncode(qraw);
        T = Server.HtmlEncode(t);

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
        UserInfo _temp = (UserInfo)Session["UserInfo"];
        UserInfo _userinfo = DataBase.GetUserInfo(_temp.account, _temp.password);
        if (_userinfo != null)
        {
            _temp.points = _userinfo.points;
            _temp.credits = _userinfo.credits;
            Session["UserInfo"] = _temp;
        }
        else
        {
            Session["LoginMsg"] = "用户信息过期，请重新登录.";
            Response.Redirect("../Login.aspx?key=" + key);
            return;
        }
        charname.InnerText = string.IsNullOrEmpty(_temp.selectcharname) ? "未选择" : _temp.selectcharname;
        charname.HRef = "../selectuser.aspx?key=" + key;
        points.InnerText =  _temp.points.ToString();
        credits.InnerText =  _temp.credits.ToString();

        // 关键词为空：给提示和常用分类
        if (qraw.Length == 0)
        {
            shoplist.InnerHtml = "<div class=\"s-empty\">输入商品名字，在全部在售商品里搜索。<br/>例如：雷姆、女仆、独角兽、梦魇、裙子、帽子</div>";
            RenderTabs(key, t, -1, qraw);
            return;
        }

        string conn = ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        string like = qraw.Replace("[", "[[]").Replace("%", "[%]").Replace("_", "[_]");
        string typeFilter = "";
        byte tbyte = 0;
        if (byte.TryParse(t, out tbyte) && tbyte >= 1 && tbyte <= 7)
            typeFilter = " AND type=@t ";

        int total = 0;
        List<Row> rows = new List<Row>();

        using (SqlConnection c = new SqlConnection(conn))
        {
            c.Open();
            using (SqlCommand cmd = new SqlCommand())
            {
                cmd.Connection = c;
                cmd.CommandText = "SELECT COUNT(*) FROM dbo.Product WHERE state=1 AND name LIKE @kw ESCAPE '\\'" + typeFilter;
                cmd.Parameters.Add("@kw", SqlDbType.NVarChar, 220).Value = "%" + like + "%";
                if (typeFilter.Length > 0) cmd.Parameters.Add("@t", SqlDbType.TinyInt).Value = tbyte;
                object o = cmd.ExecuteScalar();
                if (o != null && o != DBNull.Value) total = Convert.ToInt32(o);
            }

            int pages = total == 0 ? 1 : (int)Math.Ceiling(total / (double)PageSize);
            if (page > pages) page = pages;
            int offset = (page - 1) * PageSize;

            using (SqlCommand cmd = new SqlCommand())
            {
                cmd.Connection = c;
                cmd.CommandText = "SELECT salecode,type,name,count,price,img,isCP,isLimit FROM dbo.Product "
                    + "WHERE state=1 AND name LIKE @kw ESCAPE '\\'" + typeFilter
                    + " ORDER BY type, price, salecode OFFSET @off ROWS FETCH NEXT @take ROWS ONLY";
                cmd.Parameters.Add("@kw", SqlDbType.NVarChar, 220).Value = "%" + like + "%";
                if (typeFilter.Length > 0) cmd.Parameters.Add("@t", SqlDbType.TinyInt).Value = tbyte;
                cmd.Parameters.Add("@off", SqlDbType.Int).Value = offset;
                cmd.Parameters.Add("@take", SqlDbType.Int).Value = PageSize;
                using (SqlDataReader r = cmd.ExecuteReader())
                {
                    while (r.Read())
                    {
                        Row row = new Row();
                        row.salecode = r.GetInt64(0);
                        row.type = r.GetByte(1);
                        row.name = r.GetString(2);
                        row.count = r.GetInt16(3);
                        row.price = r.GetInt32(4);
                        row.img = !r.IsDBNull(5) ? r.GetString(5) : "";
                        row.isCP = r.GetBoolean(6);
                        row.isLimit = r.GetBoolean(7);
                        rows.Add(row);
                    }
                }
            }

            RenderTabs(key, t, total, qraw);
            RenderList(key, qraw, rows, total);
            RenderPager(key, qraw, t, page, pages, total);
        }
    }

    /// <summary>
    /// 从原始 URL 里取参数并按 UTF-8 解码；若不是合法 UTF-8 则回退 GBK。
    /// 本机 ASP.NET 默认按 GBK 解析查询串，中文会变乱码，故此处自行解码。
    /// </summary>
    private string GetRawQuery(string name)
    {
        string url = Request.RawUrl ?? "";
        int qi = url.IndexOf('?');
        if (qi < 0) return "";
        string qs = url.Substring(qi + 1);
        string val = null;
        foreach (string part in qs.Split('&'))
        {
            int eq = part.IndexOf('=');
            string n = eq < 0 ? part : part.Substring(0, eq);
            if (string.Equals(n, name, StringComparison.OrdinalIgnoreCase))
            {
                val = eq < 0 ? "" : part.Substring(eq + 1);
                break;
            }
        }
        if (val == null) return "";
        string s;
        try { s = HttpUtility.UrlDecode(val, Encoding.UTF8); }
        catch { s = val; }
        if (s == null) s = "";
        if (s.IndexOf('\uFFFD') >= 0)
        {
            try { s = HttpUtility.UrlDecode(val, Encoding.GetEncoding(936)); } catch { }
        }
        return s;
    }

    private static string TypeName(byte type)
    {
        switch (type)
        {
            case 1: return "服务";
            case 2: return "角色卡";
            case 3: return "宠物卡";
            case 4: return "道具";
            case 5: return "道具";
            case 6: return "道具";
            case 7: return "道具";
            default: return "商品";
        }
    }

    private class Row
    {
        public long salecode;
        public byte type;
        public string name;
        public short count;
        public int price;
        public string img;
        public bool isCP;
        public bool isLimit;
    }

    private void RenderTabs(string key, string t, int total, string qraw)
    {
        StringBuilder sb = new StringBuilder();
        string[] labels = { "全部", "角色卡", "宠物卡", "道具" };
        string[] vals = { "", "2", "3", "4" };
        for (int i = 0; i < labels.Length; i++)
        {
            string cls = (t == vals[i] || (t == "" && vals[i] == "")) ? "on" : "";
            string href = "Search.aspx?key=" + HttpUtility.UrlEncode(key) + "&q=" + HttpUtility.UrlEncode(qraw);
            if (vals[i].Length > 0) href += "&t=" + vals[i];
            sb.Append("<a class=\"" + cls + "\" href=\"" + href + "\">" + labels[i] + "</a>");
        }
        if (total >= 0)
            sb.Append("<span class=\"s-hit\">共 " + total + " 件</span>");
        tabs.InnerHtml = sb.ToString();
    }

    private void RenderList(string key, string qraw, List<Row> rows, int total)
    {
        if (rows.Count == 0)
        {
            shoplist.InnerHtml = "<div class=\"s-empty\">没有找到「" + Server.HtmlEncode(qraw) + "」相关的商品。<br/>换个关键词试试，或点左边的分类慢慢看。</div>";
            return;
        }
        StringBuilder sb = new StringBuilder();
        sb.Append("<ul>");
        foreach (Row p in rows)
        {
            string name = p.name;
            if (p.count > 1) name = name + "(x" + p.count + ")";
            string imgurl = "../images/itemimg/" + p.img;
            string buyurl = "ProductDetail.aspx?salecode=" + p.salecode + "&buytype=1&key=" + HttpUtility.UrlEncode(key);
            sb.Append("<li class=\"s-li s-yellowRimInset\" data-product=\"" + p.salecode + "\">");
            sb.Append("<a class=\"s-buyBtn\" href=\"" + buyurl + "\">");
            sb.Append("<div class=\"s-img bg-brown\"><img src=\"" + imgurl + "\"/></div>");
            sb.Append("<p title =\"" + Server.HtmlEncode(name) + "\">" + Server.HtmlEncode(name) + "</p>");
            sb.Append("<span class=\"s-btn btn-yellow\">" + p.price + "</span>");
            sb.Append("</a></li>");
        }
        sb.Append("</ul>");
        shoplist.InnerHtml = sb.ToString();
    }

    private void RenderPager(string key, string qraw, string t, int page, int pages, int total)
    {
        if (total == 0 || pages <= 1)
        {
            pagedh.InnerHtml = "";
            return;
        }
        string baseUrl = "Search.aspx?key=" + HttpUtility.UrlEncode(key) + "&q=" + HttpUtility.UrlEncode(qraw);
        if (t.Length > 0) baseUrl += "&t=" + HttpUtility.UrlEncode(t);

        StringBuilder sb = new StringBuilder();
        if (page == 1)
            sb.Append("<a class=\"disabled homeBtn\">首页</a><a class=\"disabled prevBtn\">上一页</a>");
        else
        {
            sb.Append("<a class=\"homeBtn\" href=\"" + baseUrl + "&page=1\">首页</a>");
            sb.Append("<a class=\"prevBtn\" href=\"" + baseUrl + "&page=" + (page - 1) + "\">上一页</a>");
        }

        int start = page > 3 ? page - 3 : 1;
        int end = page > 3 ? page + 5 : 9;
        if (end > pages) end = pages;
        for (int i = start; i <= end; i++)
        {
            if (i == page) sb.Append("<a class=\"s-pBtn\">" + i + "</a>");
            else sb.Append("<a class=\"active s-pBtn\" href=\"" + baseUrl + "&page=" + i + "\">" + i + "</a>");
        }

        if (page >= pages)
            sb.Append("<a class=\"disabled nextBtn\">下一页</a><a class=\"disabled endBtn\">末页</a>");
        else
        {
            sb.Append("<a class=\"nextBtn\" href=\"" + baseUrl + "&page=" + (page + 1) + "\">下一页</a>");
            sb.Append("<a class=\"endBtn\" href=\"" + baseUrl + "&page=" + pages + "\">末页</a>");
        }

        pagedh.InnerHtml = sb.ToString();
    }
}
