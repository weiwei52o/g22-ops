using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

public partial class qiandao : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        string key = Request["key"];
        if (string.IsNullOrEmpty(key))
        {
            Session["ErrMsg"] = "信息无效，请关闭页面重新打开..";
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
            
            
			
            Session["UserInfo"] = _temp;
        }
        else
        {
            Session["LoginMsg"] = "用户信息过期，请重新登录.";
            Response.Redirect("../Login.aspx?key=" + key);
            return;
        }
        
      string isbdchar;
	isbdchar = DataBase.QianDao(_temp.account);
	if(isbdchar == "1")
	{
		Session["PageMsg"] = "签到完成！积分增加50点";
            Response.Redirect("../msg.aspx?key=" + key);
            return;
	}
	else
	{
		Session["PageMsg"] = "今日已签到，不能重复签到！";
            Response.Redirect("../msg.aspx?key=" + key);
            return;
	}

        
    }
}