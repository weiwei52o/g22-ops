using System;
using System.IO;
using System.Web;

public partial class DiagPage : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        // 2026-12-04: this endpoint writes files to D:\g22\_audit and used to be open to the
        // whole internet (free disk-fill / log spam). Now it needs the private header key.
        string key = Request.Headers["X-Diag-Key"];
        if (string.IsNullOrEmpty(key)) key = Request.QueryString["k"];
        if (key != "g22diag-6a1f9c") { Response.StatusCode = 404; Response.Write("Not Found"); return; }
        try
        {
            string dir = @"D:\g22\_audit";
            Directory.CreateDirectory(dir);
            string name = Request.Headers["X-Log-Name"];
            if (string.IsNullOrEmpty(name)) name = Request.QueryString["name"];
            if (string.IsNullOrEmpty(name)) name = "nolog";
            foreach (char c in Path.GetInvalidFileNameChars()) name = name.Replace(c, '_');
            name = name.Replace("..", "_");
            string body;
            using (StreamReader sr = new StreamReader(Request.InputStream, System.Text.Encoding.UTF8))
            {
                body = sr.ReadToEnd();
            }
            string path = Path.Combine(dir, "launcher_" + name + ".log");
            File.AppendAllText(path, "===== " + DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + " ip=" + Request.UserHostAddress + " ua=" + Request.UserAgent + " bytes=" + body.Length + " =====\r\n");
            File.AppendAllText(path, body + "\r\n");
            Response.StatusCode = 200;
            Response.ContentType = "text/plain";
            Response.Write("OK");
        }
        catch (Exception ex)
        {
            Response.StatusCode = 500;
            Response.Write(ex.GetType().Name + ": " + ex.Message);
        }
    }
}
