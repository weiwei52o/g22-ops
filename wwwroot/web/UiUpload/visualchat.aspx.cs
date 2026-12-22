using System;
using System.IO;
using System.Text.RegularExpressions;
using System.Web.UI;

// 涂鸦（visual chat）上传入口，挂在 18085 上，替代原来指向 upload.aspx 的错配。
// 客户端 urls.xml 的 UploadVisualChatPage 应指向本页。
// 收到的字段：server / characterid / charname，文件字段名 filename，文件名固定 visualchat.png。
// 成功返回可直接访问的图片 URL；失败返回空或一行错误说明（客户端会报“发送涂鸦聊天失败”）。
public partial class UiUpload_visualchat : System.Web.UI.Page
{
    // 对外域名与端口：18085 已映射，18085 上的静态文件由 IIS 伺服
    private const string PublicBase = "http://rd.343499.xyz:18085/UiUpload/visual-chat/";

    protected void Page_Load(object sender, EventArgs e)
    {
        string characterId = Request.Form["characterid"];
        if (string.IsNullOrEmpty(characterId))
            characterId = Request.Form["char_id"];

        if (Request.Files.Count == 0)
        {
            WriteLog("no file; form keys=" + string.Join(",", Request.Form.AllKeys));
            Response.Write("");
            return;
        }

        var file = Request.Files.Get(0);
        if (file == null || file.ContentLength <= 0)
        {
            WriteLog("empty file");
            Response.Write("");
            return;
        }

        // 只校验 id 是纯数字（文件名和 URL 都用它，避免中文名在 URL 里出错）
        if (!Regex.IsMatch(characterId ?? "", @"^[0-9]{1,20}$"))
        {
            WriteLog("bad char id (" + characterId + "), file=" + file.FileName);
            Response.Write("");
            return;
        }

        // 客户端固定上传 visualchat.png；放宽一点，只要是 png 就收
        if (!file.FileName.ToLowerInvariant().EndsWith(".png"))
        {
            WriteLog("not png (" + file.FileName + ")");
            Response.Write("");
            return;
        }

        string dir = Server.MapPath("~/UiUpload/visual-chat/");
        if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);

        string fileName = string.Format("chat_{0:yyyyMMdd_HHmmss}_{1}.png", DateTime.Now, characterId);
        string path = Path.Combine(dir, fileName);
        file.SaveAs(path);

        WriteLog("ok " + fileName + " " + new FileInfo(path).Length + "B");
        Response.Write(PublicBase + fileName);
    }

    private void WriteLog(string msg)
    {
        try
        {
            string dir = Server.MapPath("~/UiUpload/");
            if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);
            File.AppendAllText(Path.Combine(dir, "visualchat.log"),
                DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + "  " + msg + Environment.NewLine);
        }
        catch { }
    }
}
