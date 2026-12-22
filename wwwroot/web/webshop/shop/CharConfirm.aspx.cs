using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

public partial class CharConfirm : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
		string key = Request.Form["tempkey"];
		string bdname = Request.Form["bdcname"];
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
            
            
			
            Session["UserInfo"] = _temp;
        }
        else
        {
            Session["LoginMsg"] = "用户信息过期，请重新登录.";
            Response.Redirect("../Login.aspx?key=" + key);
            return;
        }
        
	
		string isvalidchar;
		isvalidchar = DataBase.CheckCharName(_temp.account,bdname);
		if(isvalidchar == "0")
		{
			Session["PageMsg"] = "角色不存在.";
	            Response.Redirect("../msg.aspx?key=" + key);
	            return;
		}
		else if(isvalidchar == "2")
		{
			Session["PageMsg"] = "不能填写自己为推荐人.";
	            Response.Redirect("../msg.aspx?key=" + key);
	            return;
		}
		else if(isvalidchar == "3")
		{
			Session["PageMsg"] = "对方已填写你为推荐人，不可互相推荐.";
	            Response.Redirect("../msg.aspx?key=" + key);
	            return;
		}
		
		
        //----------------------------------------------------------------

        //---------------------------------------------------------------
        charname.InnerText = string.IsNullOrEmpty(_temp.selectcharname) ? "未选择" : _temp.selectcharname;
        points.InnerText = "点券:" + _temp.points.ToString();
        credits.InnerText = "积分:" + _temp.credits.ToString();

        hotUrl.HRef = "ProductHot.aspx?key=" + key + "&page=1";
        serviceUrl.HRef = "ProductService.aspx?key=" + key + "&page=1";
        highServiceUrl.HRef = "ProductService1.aspx?key=" + key + "&page=1";
        charcardUrl.HRef = "ProductCharacter.aspx?key=" + key + "&page=1";
        petcardUrl.HRef = "ProductPet.aspx?key=" + key + "&page=1";
        itemshopUrl3.HRef = "ProductItem3.aspx?key=" + key + "&page=1";
        itemshopUrl4.HRef = "ProductItem4.aspx?key=" + key + "&page=1";
        itemshopUrl.HRef = "ProductItem.aspx?key=" + key + "&page=1"; 
        creditshopUrl.HRef = "ProductCP.aspx?key=" + key + "&page=1";
        
		charname.HRef = "../webshop/selectuser.aspx?key=" + key;
		tpkey.Value = key;
		
		
			   
    }
}