using System;
using System.IO;
using System.Web;

public partial class Beacon : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        try
        {
            string dir = Server.MapPath("~/logs");
            if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);
            string line = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss")
                + " p=" + (Request["p"] ?? "")
                + " r=" + (Request["r"] ?? "")
                + " ua=" + (Request["ua"] ?? "")
                + "\r\n";
            File.AppendAllText(Path.Combine(dir, "beacon.log"), line, System.Text.Encoding.UTF8);
        }
        catch { }
        Response.Clear();
        Response.ContentType = "image/gif";
        Response.BinaryWrite(Convert.FromBase64String("R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7"));
        Response.End();
    }
}