using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;
using System.Text.RegularExpressions;
using System.IO;


public partial class UiUpload_upload : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        string char_id = Request.Form["char_id"];
        if (string.IsNullOrEmpty(char_id)) char_id = Request.Form["characterid"];
        string name_server = Request.Form["name_server"];
        string ui_load_success = Request.Form["ui_load_success"];
		if (Request.Files.Count ==0)
		{
			Response.Write("0");
            return;
		}
        var ui = Request.Files.Get(0);

        if (ui == null)
        {
            Response.Write("1");
            return;
        }

        // 20261212 涂鸦聊天：客户端 pack 内 urls.xml 的 UploadVisualChatPage 指向本页，
        // 传上来的是一张 PNG。这里分流到涂鸦图床，返回可直接访问的图片 URL。
        if (ui.FileName.ToLower().EndsWith(".png"))
        {
            string cid = Regex.IsMatch(char_id ?? "", @"^[0-9]{1,20}$") ? char_id : "0";
            string vdir = Server.MapPath("~/UiUpload/visual-chat/");
            if (!Directory.Exists(vdir)) Directory.CreateDirectory(vdir);
            string vname = "chat_" + DateTime.Now.ToString("yyyyMMdd_HHmmss") + "_" + cid + ".png";
            ui.SaveAs(Path.Combine(vdir, vname));
            try
            {
                File.AppendAllText(Server.MapPath("~/UiUpload/visualchat.log"),
                    DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + "  [upload.aspx] ok " + vname + " " + ui.ContentLength + "B\r\n",
                    System.Text.Encoding.UTF8);
            }
            catch { }
            Response.Write("http://rd.343499.xyz:18085/UiUpload/visual-chat/" + vname);
            return;
        }

        if (!Regex.IsMatch(ui.FileName, @"^[0-9]{16}\.xml$"))
        {
            Response.Write("2");
            return;
        }

        if (!Regex.IsMatch(char_id, @"^[0-9]{16}$"))
        {
            Response.Write("3");
            return;
        }
        var group = char_id.Substring(char_id.Length - 3);
        string _path = Server.MapPath("ui/" + name_server + "/" + group + "/" + ui.FileName);
        MoveTo(ui, _path);
        Response.Write("0");
    }
    public bool MoveTo(HttpPostedFile _file, string filePath)
    {
        string directoryName = Path.GetDirectoryName(filePath);
        if (!Directory.Exists(directoryName))
        {
            Directory.CreateDirectory(directoryName);
        }
        using (Stream stream = _file.InputStream)
        {
            using (FileStream stream2 = new FileStream(filePath, FileMode.Create, FileAccess.Write))
            {
                stream.CopyTo(stream2);
            }
        }
        return true;
    }
}