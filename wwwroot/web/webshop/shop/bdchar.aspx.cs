using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

public partial class bdchar : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        string bdchar = Request.Form["bdchar"];
        string key = Request.Form["tpkey"];

       if (string.IsNullOrEmpty(key))
        {
            Session["ErrMsg"] = "信息无效，.";
            Response.Redirect("../err.aspx");
            return;
        }
        else if (Session["UserInfo"] == null || ((UserInfo)Session["UserInfo"]).key != key)
        {
            Session["LoginMsg"] = "用户信息过期，请重新登录.";
            Response.Redirect("../Login.aspx?key=" + key);
            return;
        }

        //更新下用户信息
        UserInfo _temp = (UserInfo)Session["UserInfo"];
        UserInfo _userinfo = DataBase.GetUserInfo(_temp.account, _temp.password);
        if (_userinfo != null)
        {
            _temp.points = _userinfo.points;
            _temp.credits = _userinfo.credits;
        }
        else
        {
            Session["LoginMsg"] = "用户信息过期，请重新登录.";
            Response.Redirect("../Login.aspx?key=" + key);
            return;
        }
        
      string isbdchar;
	isbdchar = DataBase.BDChar(_temp.account, bdchar);
	if(isbdchar == "1")
	{
		Session["PageMsg"] = "绑定成功！";
            Response.Redirect("../msg.aspx?key=" + key);
            return;
	}
	else
	{
		Session["PageMsg"] = "绑定失败！";
            Response.Redirect("../msg.aspx?key=" + key);
            return;
	}

        
    }
}