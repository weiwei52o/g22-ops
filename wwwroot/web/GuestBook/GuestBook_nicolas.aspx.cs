using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;
using System.Xml;
using System.IO;
using System.Text;

public partial class GuestBook_GuestBook_nicolas : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        string Name_Server = Request["Server"];
        string ViewName = Request["ViewName"];
        string ViewSession = Request["ViewSession"];
        string HouseName = Request["HouseName"];
        string Page = Request["Page"];
        string Row = Request["Row"];

        if (string.IsNullOrEmpty(Name_Server) || string.IsNullOrEmpty(HouseName) || string.IsNullOrEmpty(ViewName) || string.IsNullOrEmpty(ViewSession) || string.IsNullOrEmpty(Page) || string.IsNullOrEmpty(Row))
        {
            Response.Write("Invalid parameter (1).");
            return;
        }
        string _houseAccount = DateBase.GetAccountForName(Name_Server, HouseName);
        string _viewAccount = DateBase.GetAccountForName(Name_Server, ViewName);
        if (_houseAccount == null || _viewAccount == null)
        {
            Response.Write("Invalid parameter (2)");
            return;
        }
        if (DateBase.GetUserSession(_viewAccount) != ViewSession)
        {
            Response.Write("Invalid parameter (3)");
            return;
        }


        VisitorBoardInfo _VisitorBoard = DateBase.GetGuestBook(Name_Server, _houseAccount, Convert.ToInt32(Page), Convert.ToInt32(Row));
        if(_VisitorBoard == null)
        {
            Response.Write("null");
            return;
        }
        Random rd = new Random();
        string _group = rd.Next(1000, 9999).ToString();
        string _fileName = "GuestBook.xml";
        string _path = Server.MapPath("XML/" + Name_Server + "/" + _group);
        if (!Directory.Exists(_path))
        {
            Directory.CreateDirectory(_path);
        }
        using (var writer = new XmlTextWriter(_path + "/" + _fileName, Encoding.Unicode))
        {
            writer.Formatting = Formatting.Indented;
                writer.WriteStartDocument();
                    writer.WriteStartElement("VisitorBoard");
                        writer.WriteStartElement("Greetings");
                            writer.WriteAttributeString("text", _VisitorBoard.Greetings_text);
                            if (ViewName == HouseName)
                            {
                                writer.WriteAttributeString("editable", "true");
                            }
                            else
                            {
                                writer.WriteAttributeString("editable", "false");
                            }
                        writer.WriteEndElement();
                        writer.WriteStartElement("Page");
                            writer.WriteAttributeString("current", _VisitorBoard.current.ToString());
                            writer.WriteAttributeString("max", _VisitorBoard.max.ToString());
                            writer.WriteAttributeString("notenum", _VisitorBoard.notenum.ToString());
                        writer.WriteEndElement();
                        foreach (var item in _VisitorBoard.notes)
                        {
                            writer.WriteStartElement("Note");
                            writer.WriteAttributeString("id", item.id.ToString());
                            writer.WriteAttributeString("time", item.time.ToString());
                            writer.WriteAttributeString("numreply", item.numreply.ToString());
                            writer.WriteAttributeString("name", item.name);
                            if (item._private)
                            {
                                writer.WriteAttributeString("text", item.text);
                                writer.WriteAttributeString("private", "true");
                            }
                            else if (item.name == ViewName || ViewName == HouseName)
                            {
                                writer.WriteAttributeString("text", item.text);
                                writer.WriteAttributeString("private", "flase");
                            }
                            else
                            {
                                writer.WriteAttributeString("private", "flase");
                            }
                        
                            if (item.name == ViewName || ViewName == HouseName)
                                writer.WriteAttributeString("editable", "true");
                            else
                                writer.WriteAttributeString("editable", "flase");
                                
                            writer.WriteEndElement();
                        }
                    writer.WriteEndElement();
                writer.WriteEndDocument();
        }
        string DirectoryName = VirtualPathUtility.GetDirectory(Request.Url.AbsolutePath).TrimEnd('/');
        Response.Redirect(string.Format("http://{0}:{1}{2}", Request.Url.Host, Request.Url.Port, DirectoryName + "/XML/" + Name_Server + "/" + _group + "/" + _fileName));
    }
}