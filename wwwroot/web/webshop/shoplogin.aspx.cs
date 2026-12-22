using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

public partial class shoplogin : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        try {
            string lg = Server.MapPath("~/logs");
            if (!System.IO.Directory.Exists(lg)) System.IO.Directory.CreateDirectory(lg);
            System.IO.File.AppendAllText(System.IO.Path.Combine(lg, "shoplogin.log"),
                DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + " url=" + Request.Url.PathAndQuery
                + " ip=" + (Request.UserHostAddress ?? "") + " ua=" + (Request.UserAgent ?? "") + "\r\n",
                System.Text.Encoding.UTF8);
        } catch { }
        string key = Request["key"];
        string userid = Request["userid"];
        string sublocale = Request["sublocale"];
        if (string.IsNullOrEmpty(key))
        {
            Session["ErrMsg"] = "信息无效，请关闭页面重新打开.";
            Response.Redirect("err.aspx");
            return;
        }
		
		if (!string.IsNullOrEmpty(userid))
		{
			string userSession = DataBase.GetUserSession(userid);
			if (userSession == key)
			{
				UserInfo _userInfo = DataBase.GetUserInfoByUserid(userid);
				if (_userInfo== null)
				{
					Session["LoginMsg"] = "异常的角色信息.";
					Response.Redirect("../webshop/Login.aspx?key=" + key);
					return;
				}
				else
				{
					_userInfo.key = key;
					Session["UserInfo"] = _userInfo;
					//----------------------------------------------------------------

					//---------------------------------------------------------------

			        charname.InnerText = string.IsNullOrEmpty(_userInfo.selectcharname) ? "未选择" : _userInfo.selectcharname;
					((UserInfo)Session["UserInfo"]).server = "Shenqi";
					List<UserChar> _userchar = DataBase.GetUserChar(((UserInfo)Session["UserInfo"]).account, ((UserInfo)Session["UserInfo"]).server);
			        string html = "<option style=\"font-size:14px;background:#ffffff;margin-top:120px;padding:10px; margin-left:140px; margin-right:140px;border:1px solid #808080;border-radius:10px;\" value=\"" + "请选择接收物品的角色" + "\">" + "请选择接收物品的角色" + "</option>";
					for (int i = 0; i < _userchar.Count; i++)
					{
						string name = _userchar[i].name;
						string server = _userchar[i].server;
			            html = html + "<option style=\"font-size:14px;background:#ffffff;margin-top:120px;padding:10px; margin-left:140px; margin-right:140px;border:1px solid #808080;border-radius:10px;\" value=\"" + name + "\">" + name + "</option>";
					}
					
					
			        usernameselect.InnerHtml = "<select style=\"font-size:14px;background:#ffffff;margin-top:120px;padding:10px; margin-left:140px; margin-right:140px;border:1px solid #808080;border-radius:10px;\" id=\"selectinfo\" name =\"username\" runat=\"server\">" + html + "</select>";
					//tempkey.Value = key;
				}
			}
			
		}
		else
		{
			Session["LoginMsg"] = "错误的角色信息！";
			Response.Redirect("../webshop/Login.aspx?key=" + key);
			return;
		}
		 
        
        
    }
    protected void selectchar(object sender, EventArgs e)
    {
        string username = Request["username"];
        string key = Request["key"];
        if (string.IsNullOrEmpty(key))
        {
            Session["ErrMsg"] = "信息无效，请关闭页面重新打开.";
            Response.Redirect("err.aspx");
            return;
        }
		else if (username == "请选择接收物品的角色")
        {
            Session["ErrorMsg"] = "未选择角色";
            Response.Redirect("shoplogin.aspx?key=" + key+"&userid="+((UserInfo)Session["UserInfo"]).account);
            return;
        }
        else if (Session["UserInfo"] == null || ((UserInfo)Session["UserInfo"]).key != key)
        {
            Session["LoginMsg"] = "用户信息过期，请重新登录.";
            Response.Redirect("Login.aspx?key=" + key);
            return;
        }
        ((UserInfo)Session["UserInfo"]).selectcharname = username;
        HttpCookie ckC = new HttpCookie("G22_CHAR", HttpUtility.UrlEncode(username));
        ckC.Expires = DateTime.Now.AddDays(180);
        Response.Cookies.Add(ckC);
        HttpCookie ckA = new HttpCookie("G22_ACC", ((UserInfo)Session["UserInfo"]).account);
        ckA.Expires = DateTime.Now.AddDays(180);
        Response.Cookies.Add(ckA);
        Response.Redirect("shop/ProductHot.aspx?key=" + key + "&type=0" + "&page=1");
    }
}