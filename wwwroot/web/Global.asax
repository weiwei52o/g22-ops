<%@ Application Language="C#" %>
<script runat="server">
    void Application_BeginRequest(object sender, EventArgs e)
    {
        try
        {
            HttpContext ctx = HttpContext.Current;
            string path = ctx.Request.Url.PathAndQuery ?? "";
            string dir = ctx.Server.MapPath("~/logs");
            if (!System.IO.Directory.Exists(dir)) System.IO.Directory.CreateDirectory(dir);

            // 1) 原有：只记 aspx/ashx
            bool isPage = path.IndexOf(".aspx", StringComparison.OrdinalIgnoreCase) >= 0
                       || path.IndexOf(".ashx", StringComparison.OrdinalIgnoreCase) >= 0;
            if (isPage)
            {
                System.IO.File.AppendAllText(System.IO.Path.Combine(dir, "req.log"),
                    DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + " " + path
                    + " ip=" + (ctx.Request.UserHostAddress ?? "")
                    + " ua=" + (ctx.Request.UserAgent ?? "") + "\r\n",
                    System.Text.Encoding.UTF8);
            }

            // 2) 新增：除静态资源外全量记录（含 404 路径），带 Referer
            string ext = System.IO.Path.GetExtension(ctx.Request.Path ?? "").ToLowerInvariant();
            string[] noise = new string[] { ".png", ".jpg", ".jpeg", ".gif", ".bmp", ".ico", ".css", ".js",
                ".mp3", ".wmv", ".bik", ".dds", ".pack", ".pack1", ".pmg", ".spr", ".ani", ".m3d", ".dls",
                ".ini", ".dat", ".font", ".ttf", ".wav", ".ogg" };
            bool skip = false;
            foreach (string n in noise) { if (ext == n) { skip = true; break; } }
            if (!skip)
            {
                System.IO.File.AppendAllText(System.IO.Path.Combine(dir, "all_req.log"),
                    DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + "\t" + path
                    + "\tip=" + (ctx.Request.UserHostAddress ?? "")
                    + "\tref=" + (ctx.Request.UrlReferrer == null ? "" : ctx.Request.UrlReferrer.ToString())
                    + "\tua=" + (ctx.Request.UserAgent ?? "") + "\r\n",
                    System.Text.Encoding.UTF8);
            }
        }
        catch { }
    }
</script>