using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

public partial class GuestBook_GuestBookPrs_nicolas : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        string Name_Server = Request["Server"];
        string ViewName = Request["ViewName"];
        string ViewSession = Request["ViewSession"];
        string HouseName = Request["HouseName"];
        string Page = Request["Page"];
        string Row = Request["Row"];
        string Wdate = Request["Wdate"];
        string GType = Request["GType"];
        string Msg = Request["Msg"];
        string Parent = Request["Parent"];
        string EditSn = Request["EditSn"];
        string DelSn = Request["DelSn"];
        string GreetingEdit = Request["GreetingEdit"];

        if (string.IsNullOrEmpty(Name_Server) || string.IsNullOrEmpty(HouseName) || string.IsNullOrEmpty(ViewName) || string.IsNullOrEmpty(ViewSession))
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

        DateBase.GuestBook_Prs(_Server: Name_Server, _HouseAccount: _houseAccount, _ViewName: ViewName, _ViewAccount: _viewAccount, _Wdate: Convert.ToInt64(Wdate), _GType: Convert.ToByte(GType), _Msg: Msg, _Parent: Convert.ToInt64(Parent), _EditSn: Convert.ToInt64(EditSn), _DelSn: Convert.ToInt64(DelSn), _GreetingEdit: Convert.ToByte(GreetingEdit));
        VisitorBoardInfo _VisitorBoard = DateBase.GetGuestBook(Name_Server, _houseAccount, Convert.ToInt32(Page), Convert.ToInt32(Row));
        if(_VisitorBoard == null)
        {
            Response.Write("null");
            return;
        }
        string DirectoryName = VirtualPathUtility.GetDirectory(Request.Url.AbsolutePath).TrimEnd('/');
        if (string.IsNullOrEmpty(Parent))
        {
            Response.Redirect(string.Format("http://{0}:{1}{2}?Server={3}&ViewName={4}&ViewSession={5}&HouseName={6}&Page={7}&Row={8}",Request.Url.Host, Request.Url.Port, DirectoryName + "/GuestBook_nicolas.aspx", Name_Server, ViewName, ViewSession, HouseName, 1, Convert.ToInt32(Row)));
        }
        else
        {
            Response.Redirect(string.Format("http://{0}:{1}{2}?Server={3}&ViewName={4}&ViewSession={5}&HouseName={6}&NoteID={7}", Request.Url.Host, Request.Url.Port, DirectoryName + "/GuestBookReply_nicolas.aspx", Name_Server, ViewName, ViewSession, HouseName, Convert.ToInt64(Parent)));
            
        }
    }
}