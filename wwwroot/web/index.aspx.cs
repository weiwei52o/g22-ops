using System;
using System.Web;

public partial class RootIndex : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        // 根路径直接输出荣耀榜内容，不做任何跳转：客户端取到 / 就已经是榜单
        Response.Cache.SetCacheability(HttpCacheability.NoCache);
        Response.Cache.SetNoStore();
        Response.Cache.SetExpires(DateTime.Now.AddDays(-1));
        try
        {
            Server.Transfer("/dungeonboard/dungeonboard.aspx?from=root", true);
        }
        catch
        {
            Response.Redirect("/dungeonboard/dungeonboard.aspx?from=root", true);
        }
    }
}