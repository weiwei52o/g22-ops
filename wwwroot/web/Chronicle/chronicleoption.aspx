<%@ Page Language="C#" %>
<script runat="server">
    protected string CharId = "0";
    protected string ServerName = "";
    protected string Flag = "公开";

    protected void Page_Load(object sender, EventArgs e)
    {
        Response.ContentEncoding = System.Text.Encoding.UTF8;
        Response.Charset = "utf-8";
        CharId = Request.QueryString["Char_ID"] ?? "0";
        ServerName = Request.QueryString["Name_Server"] ?? "";
        string opt = Request.QueryString["opt"];
        if (opt == "0") Flag = "非公开";
        else if (opt == "1") Flag = "公开";
    }
</script>
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8">
<title>年表公开设置</title>
<style>
body { font-family:"Microsoft YaHei"; margin:0; padding:10px; background:#eef2f6; font-size:13px; }
h1 { font-size:16px; margin:4px 0 12px; text-align:center; color:#2c3e50; }
.box { background:#fff; border-radius:4px; padding:14px; line-height:2; }
.box b { color:#409eff; }
.tip { margin-top:12px; color:#999; font-size:12px; }
</style>
</head>
<body>
<h1>年表公开设置</h1>
<div class="box">
角色 ID：<b><%= CharId %></b><br>
服务器：<b><%= ServerName %></b><br>
当前状态：<b><%= Flag %></b>
<div class="tip">该设置在游戏内「探查年表」界面切换后生效。</div>
</div>
</body>
</html>
