using System;
using System.Data;
using System.Data.SqlClient;
using System.Text;
using System.Web.UI;

public partial class Dungeonboard_HallOfFame : Page
{
    public string BodyHtml = "";
    public string TabsHtml = "";
    public string NowTab = "1";

    protected void Page_Load(object sender, EventArgs e)
    {
        Probe();
        Response.ContentEncoding = Encoding.UTF8;
        Response.Charset = "utf-8";
        Response.Cache.SetCacheability(System.Web.HttpCacheability.NoCache);
        Response.Cache.SetNoStore();
        NowTab = Request.QueryString["t"];
        if (string.IsNullOrEmpty(NowTab)) NowTab = "1";

        TabsHtml = BuildTabs(NowTab);

        string cs = System.Configuration.ConfigurationManager.ConnectionStrings["MabiDB"].ConnectionString;
        try
        {
            using (SqlConnection conn = new SqlConnection(cs))
            {
                conn.Open();
                if (NowTab == "1") BodyHtml = Build(conn, "累计等级", "cumulatedlevel", "cumulatedlevel DESC", "级");
                else if (NowTab == "2") BodyHtml = Build(conn, "等级", "level", "cumulatedlevel DESC", "级");
                else if (NowTab == "3") BodyHtml = Build(conn, "财富", "wealth", "wealth DESC", "金");
                else BodyHtml = Build(conn, "探险等级", "exploLevel", "exploLevel DESC", "级");
            }
        }
        catch (Exception ex)
        {
            BodyHtml = "<div class='err'>榜单暂时读取失败：" + Server.HtmlEncode(ex.Message) + "</div>";
        }
    }

    string BuildTabs(string now)
    {
        string[] ids = { "1", "2", "3", "4" };
        string[] names = { "累计等级", "当前等级", "财富", "探险" };
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < ids.Length; i++)
        {
            string cls = ids[i] == now ? "on" : "";
            if (i == ids.Length - 1) cls = cls + " last";
            sb.Append("<a href=\"?t=" + ids[i] + "\" class=\"" + cls.Trim() + "\">" + names[i] + "</a>");
        }
        return sb.ToString();
    }

    string Build(SqlConnection conn, string title, string col, string order, string unit)
    {
        StringBuilder sb = new StringBuilder();
        sb.Append("<table class='rk'><tr><th class='c1'>名次</th><th class='c2'>角色</th><th class='c3'>" + title + "</th><th class='c4'>档案</th></tr>");
        string sql = "SELECT TOP 10 name, " + col + " AS v, level, cumulatedlevel, rebirthcount, playtime, exploLevel, discoverCount FROM dbo.Character WHERE delete_time IS NULL AND name <> '' AND name NOT IN ('洛奇管理') ORDER BY " + order;
        int i = 0;
        using (SqlCommand cmd = new SqlCommand(sql, conn))
        using (SqlDataReader r = cmd.ExecuteReader())
        {
            while (r.Read())
            {
                i++;
                string nm = Server.HtmlEncode(Convert.ToString(r["name"]));
                long v = Convert.ToInt64(r["v"]);
                string remark = "";
                if (col == "cumulatedlevel") remark = "当前 " + r["level"] + " 级 · 重生 " + r["rebirthcount"] + " 次";
                else if (col == "level") remark = "累计 " + r["cumulatedlevel"] + " 级";
                else if (col == "wealth") remark = "重生 " + r["rebirthcount"] + " 次";
                else remark = "发现 " + r["discoverCount"] + " 处";
                string cls = i <= 3 ? "top" : "";
                string mcl = i == 1 ? "m1" : i == 2 ? "m2" : i == 3 ? "m3" : "";
                string medal = i <= 3 ? i.ToString() : i.ToString();
                sb.Append("<tr class='" + cls + "'><td class='c1'><span class='md " + mcl + "'>" + medal
                    + "</span></td><td class='c2'><span class='nm'>" + nm + "</span></td><td class='c3'><span class='val'>"
                    + v.ToString("N0") + "<em>" + unit + "</em></span></td><td class='c4'>" + remark + "</td></tr>");
            }
        }
        if (i == 0) sb.Append("<tr><td colspan='4' class='empty'>还没有记录</td></tr>");
        for (int g = i + 1; g <= 7; g++)
        {
            sb.Append("<tr class='ghost'><td class='c1'><span class='md'>–</span></td><td class='c2'><span class='nm'>—</span></td><td class='c3'><span class='val'>—</span></td><td class='c4'>—</td></tr>");
        }
        sb.Append("</table>");
        if (i < 8)
        {
            sb.Append("<div class='note'><b>榜单说明</b>");
            sb.Append("<p>四个榜单各取前十名，数据直接读取角色档案，每次打开实时刷新。</p>");
            sb.Append("<p>累计等级为重生后叠加的总等级；探险榜按发现地点数量排序。</p></div>");
        }
        return sb.ToString();
    }

    void Probe()
    {
        try
        {
            string line = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss.fff") + "\t"
                + Convert.ToString(Request.UserHostAddress) + "\t"
                + Convert.ToString(Request.ServerVariables["HTTP_X_FORWARDED_FOR"]) + "\t"
                + Convert.ToString(Request.UserAgent) + "\t"
                + Convert.ToString(Request.RawUrl) + "\t"
                + "host=" + Convert.ToString(Request.Url.Host) + ":" + Convert.ToString(Request.Url.Port) + "\r\n";
            string[] paths = new string[] {
                @"D:\g22\_audit\dungeonboard_hits.log",
                System.IO.Path.Combine(System.IO.Path.GetTempPath(), "dungeonboard_hits.log")
            };
            foreach (string p in paths)
            {
                try { System.IO.File.AppendAllText(p, line, Encoding.UTF8); return; }
                catch { }
            }
        }
        catch { }
    }
}
