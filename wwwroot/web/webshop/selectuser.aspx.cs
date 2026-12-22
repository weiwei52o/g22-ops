using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

public partial class selectuser : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        string key = Request["key"];
        if (string.IsNullOrEmpty(key))
        {
            Session["ErrMsg"] = "信息无效，请关闭页面重新打开.";
            Response.Redirect("err.aspx");
            return;
        }
        else if (Session["UserInfo"] == null || ((UserInfo)Session["UserInfo"]).key != key)
        {
            Session["LoginMsg"] = "用户信息过期，请重新登录.";
            Response.Redirect("Login.aspx?key=" + key);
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
		
        //----------------------------------------------------------------

        //---------------------------------------------------------------
        charname.InnerText = string.IsNullOrEmpty(_temp.selectcharname) ? "未选择" : _temp.selectcharname;
        ((UserInfo)Session["UserInfo"]).server = "Shenqi";
        List<UserChar> _userchar = DataBase.GetUserChar(((UserInfo)Session["UserInfo"]).account, ((UserInfo)Session["UserInfo"]).server);
                // 2026-12-03：角色记忆 —— 设备记忆优先，其次 Cookie，命中直接进商城
        string _rememberChar = ((UserInfo)Session["UserInfo"]).selectcharname;
        if (string.IsNullOrEmpty(_rememberChar))
        {
            HttpCookie _ckChar = Request.Cookies["G22_CHAR"];
            if (_ckChar != null && !string.IsNullOrEmpty(_ckChar.Value))
                _rememberChar = HttpUtility.UrlDecode(_ckChar.Value);
        }
        if (!string.IsNullOrEmpty(_rememberChar))
        {
            for (int ci = 0; ci < _userchar.Count; ci++)
            {
                if (_userchar[ci].name == _rememberChar)
                {
                    ((UserInfo)Session["UserInfo"]).selectcharname = _rememberChar;
                    DataBase.RememberDeviceChar(_temp.account, _rememberChar);
                    Response.Redirect("shop/ProductHot.aspx?key=" + key + "&type=0&page=1");
                    return;
                }
            }
        }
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
            Response.Redirect("selectuser.aspx?key=" + key);
            return;
        }
        else if (Session["UserInfo"] == null || ((UserInfo)Session["UserInfo"]).key != key)
        {
            Session["LoginMsg"] = "用户信息过期，请重新登录.";
            Response.Redirect("Login.aspx?key=" + key);
            return;
        }
        ((UserInfo)Session["UserInfo"]).selectcharname = username;
        HttpCookie ckSave = new HttpCookie("G22_CHAR", HttpUtility.UrlEncode(username));
        ckSave.Expires = DateTime.Now.AddDays(180);
        Response.Cookies.Add(ckSave);
        try { DataBase.RememberDeviceChar(((UserInfo)Session["UserInfo"]).account, username); } catch (Exception) { }
        Response.Redirect("shop/ProductHot.aspx?key=" + key + "&type=0" + "&page=1");
    }
}