<%@ Page Language="C#" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<script runat="server">
    protected string CharId = "0";
    protected string ServerName = "";
    protected string Err = "";
    protected DataTable Rows;

    protected void Page_Load(object sender, EventArgs e)
    {
        Response.ContentEncoding = System.Text.Encoding.UTF8;
        Response.Charset = "utf-8";
        CharId = Request.QueryString["Char_ID"] ?? "0";
        ServerName = Request.QueryString["Name_Server"] ?? "";
        long cid = 0;
        long.TryParse(CharId, out cid);
        Rows = new DataTable();
        string cs = System.Configuration.ConfigurationManager.ConnectionStrings["MabiChronicle"].ConnectionString;
        try
        {
            using (SqlConnection conn = new SqlConnection(cs))
            {
                conn.Open();
                using (SqlCommand cmd = new SqlCommand(
                    "SELECT c.questID, ISNULL(i.questName,'(未知)') AS questName, c.createTime " +
                    "FROM chronicle c LEFT JOIN chronicle_Info i ON i.questID = c.questID " +
                    "WHERE c.charID = @cid ORDER BY c.createTime DESC", conn))
                {
                    cmd.Parameters.AddWithValue("@cid", cid);
                    using (SqlDataAdapter da = new SqlDataAdapter(cmd)) da.Fill(Rows);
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
<title>探查年表</title>
<style>
body { font-family:"Microsoft YaHei"; margin:0; padding:8px; background:#eef2f6; font-size:13px; }
h1 { font-size:17px; margin:4px 0 10px; text-align:center; color:#2c3e50; }
.bar { background:#fff; border-radius:4px; padding:6px 10px; margin-bottom:8px; color:#666; }
table { width:100%; border-collapse:collapse; background:#fff; }
th,td { border-bottom:1px solid #eee; padding:5px 6px; text-align:left; }
th { background:#f7f9fb; color:#555; font-weight:500; }
.empty,.err { background:#fff; padding:24px; text-align:center; color:#999; border-radius:4px; }
.err { color:#c0392b; }
</style>
</head>
<body>
<h1>探查年表</h1>
<div class="bar">角色 ID：<b><%= CharId %></b>　服务器：<b><%= ServerName %></b>　记录：<b><%= (Rows == null ? 0 : Rows.Rows.Count) %></b> 条</div>
<% if (!string.IsNullOrEmpty(Err)) { %>
<div class="err">读取失败：<%= Server.HtmlEncode(Err) %></div>
<% } else if (Rows == null || Rows.Rows.Count == 0) { %>
<div class="empty">暂无探险记录。<br>完成带有年表记录的任务后，这里会自动出现内容。</div>
<% } else { %>
<table>
<tr><th style="width:54%">记录</th><th style="width:46%">时间</th></tr>
<% foreach (DataRow r in Rows.Rows) { %>
<tr><td><%= Server.HtmlEncode(r["questName"].ToString()) %></td><td><%= r["createTime"] %></td></tr>
<% } %>
</table>
<% } %>
</body>
</html>
