<%@ Page Language="C#" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<script runat="server">
    protected string QuestId = "0";
    protected string SortMode = "time";
    protected string ServerName = "";
    protected string QuestName = "";
    protected string Err = "";
    protected DataTable First;
    protected DataTable Latest;

    protected void Page_Load(object sender, EventArgs e)
    {
        Response.ContentEncoding = System.Text.Encoding.UTF8;
        Response.Charset = "utf-8";
        QuestId = Request.QueryString["questid"] ?? "0";
        SortMode = Request.QueryString["sort"] ?? "time";
        ServerName = Request.QueryString["Name_Server"] ?? "";
        int qid = 0;
        int.TryParse(QuestId, out qid);
        First = new DataTable();
        Latest = new DataTable();
        string cs = System.Configuration.ConfigurationManager.ConnectionStrings["MabiChronicle"].ConnectionString;
        try
        {
            using (SqlConnection conn = new SqlConnection(cs))
            {
                conn.Open();
                using (SqlCommand c1 = new SqlCommand("SELECT TOP 1 ISNULL(questName,'') FROM chronicle_Info WHERE questID=@q", conn))
                {
                    c1.Parameters.AddWithValue("@q", qid);
                    object o = c1.ExecuteScalar();
                    QuestName = o == null ? "" : o.ToString();
                }
                using (SqlCommand c2 = new SqlCommand(
                    "SELECT TOP 10 [rank], [charName], [rankTime] FROM chronicle_LatestRank " +
                    "WHERE questID=@q AND [charID] > 0 AND (@s='' OR serverName=@s) ORDER BY [rankTime] DESC", conn))
                {
                    c2.Parameters.AddWithValue("@q", qid);
                    c2.Parameters.AddWithValue("@s", ServerName);
                    using (SqlDataAdapter da = new SqlDataAdapter(c2)) da.Fill(Latest);
                }
                using (SqlCommand c3 = new SqlCommand(
                    "SELECT TOP 10 [charName], [rankTime] FROM chronicle_FirstRank " +
                    "WHERE questID=@q AND [charID] > 0 AND (@s='' OR serverName=@s) ORDER BY [rankTime]", conn))
                {
                    c3.Parameters.AddWithValue("@q", qid);
                    c3.Parameters.AddWithValue("@s", ServerName);
                    using (SqlDataAdapter da = new SqlDataAdapter(c3)) da.Fill(First);
                }
            }
        }
        catch (Exception ex) { Err = ex.Message; }
    }
</script>
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<title>年表排行</title>
<style>
body { font-family:"Microsoft YaHei"; margin:0; padding:8px; background:#eef2f6; font-size:13px; }
h1 { font-size:16px; margin:4px 0 8px; text-align:center; color:#2c3e50; }
.bar { background:#fff; border-radius:4px; padding:6px 10px; margin-bottom:8px; color:#666; }
h2 { font-size:13px; margin:10px 0 4px; color:#409eff; }
table { width:100%; border-collapse:collapse; background:#fff; }
th,td { border-bottom:1px solid #eee; padding:5px 6px; text-align:left; }
th { background:#f7f9fb; color:#555; font-weight:500; width:50%; }
.empty,.err { background:#fff; padding:16px; text-align:center; color:#999; border-radius:4px; margin-bottom:6px; }
.err { color:#c0392b; }
</style>
</head>
<body>
<h1>年表排行</h1>
<div class="bar">任务：<b><%= Server.HtmlEncode(QuestName) %></b>（ID <%= QuestId %>）　排序：<b><%= SortMode %></b></div>
<% if (!string.IsNullOrEmpty(Err)) { %>
<div class="err">读取失败：<%= Server.HtmlEncode(Err) %></div>
<% } else { %>
<h2>最速前十</h2>
<% if (First.Rows.Count == 0) { %><div class="empty">暂无记录</div><% } else { %>
<table><tr><th>角色</th><th>时间</th></tr>
<% foreach (DataRow r in First.Rows) { %>
<tr><td><%= Server.HtmlEncode(r["charName"].ToString()) %></td><td><%= r["rankTime"] %></td></tr>
<% } %>
</table>
<% } %>
<h2>最近十位</h2>
<% if (Latest.Rows.Count == 0) { %><div class="empty">暂无记录</div><% } else { %>
<table><tr><th>角色</th><th>时间</th></tr>
<% foreach (DataRow r in Latest.Rows) { %>
<tr><td><%= Server.HtmlEncode(r["charName"].ToString()) %></td><td><%= r["rankTime"] %></td></tr>
<% } %>
</table>
<% } %>
<% } %>
</body>
</html>
