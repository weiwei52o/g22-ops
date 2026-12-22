using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

public partial class shop_ProductPet : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        string key = Request["key"];
        string page = Request["page"];
        if (string.IsNullOrEmpty(key))
        {
            Session["ErrMsg"] = "信息无效，请关闭页面重新打开.";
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
        charname.InnerText = string.IsNullOrEmpty(_temp.selectcharname) ? "未选择" : _temp.selectcharname;
        points.InnerText = "点券:" + _temp.points.ToString();
        credits.InnerText = "积分:" + _temp.credits.ToString();
        
        //----------------------------------------------------------------

        //---------------------------------------------------------------
        hotUrl.HRef = "ProductHot.aspx?key=" + key + "&page=1";
        charcardUrl.HRef = "ProductCharacter.aspx?key=" + key + "&page=1";
        petcardUrl.HRef = "ProductPet.aspx?key=" + key + "&page=1";
        petcardUrl1.HRef = "ProductPet.aspx?key=" + key + "&page=1";
        petcardUrl2.HRef = "ProductPet.aspx?key=" + key + "&page=1";
        itemshopUrl3.HRef = "ProductItem3.aspx?key=" + key + "&page=1";
        itemshopUrl4.HRef = "ProductItem4.aspx?key=" + key + "&page=1";
        itemshopUrl.HRef = "ProductItem.aspx?key=" + key + "&page=1"; 
        creditshopUrl.HRef = "ProductCP.aspx?key=" + key + "&page=1";
        
        
		
		
		charname.HRef = "../selectuser.aspx?key=" + key;
        //按类别读取商品信息
        int _page = 1;
        if (!int.TryParse(page, out _page) || _page < 1) _page = 1;
        if (_page < 1)
            _page = 1;
        bool _isWhistle = string.Equals(Request["cat"], "w", StringComparison.OrdinalIgnoreCase);
        tabPet.HRef = "ProductPet.aspx?key=" + key + "&page=1";
        tabWhistle.HRef = "ProductPet.aspx?key=" + key + "&page=1&cat=w";
        tabPet.Attributes["class"] = _isWhistle ? "s-tab" : "s-tab s-tab-on";
        tabWhistle.Attributes["class"] = _isWhistle ? "s-tab s-tab-on" : "s-tab";
        divGroupName.InnerText = _isWhistle ? "召唤口哨" : "宠物卡片";
        string _catq = _isWhistle ? "&cat=w" : "";
        PageInfo _PageInfo = _isWhistle ? DataBase.GetWhistlePageInfo(_page) : DataBase.GetPageInfo(3, _page);        int _pcut = _PageInfo.InfoList.Count;
        string html = "";
		html = html + "<ul>";
        string dw = "";
		string limitimg ="";
        for (int i = 0; i < _pcut; i++)
        {
            if (_PageInfo.InfoList[i].isCP)
			{
				limitimg = "<img class =\"dwimg\" src=\"../images/c.png\"/>";
				dw = "积分";
			}
                
            else
			{
				limitimg = "<img class =\"dwimg\" src=\"../images/d.png\"/>";
				dw = "商城点";
			}
                
            string  name = _PageInfo.InfoList[i].name;
            if (_PageInfo.InfoList[i].count > 1)
                name = _PageInfo.InfoList[i].name + "(x" + _PageInfo.InfoList[i].count.ToString() + ")";
            string imgurl = "../images/itemimg/" + _PageInfo.InfoList[i].img;
            string price = _PageInfo.InfoList[i].price.ToString();
            string salecode =_PageInfo.InfoList[i].salecode.ToString();
            string gifturl = "ProductDetail.aspx?salecode=" + salecode + "&buytype=2" +"&key=" + key ;
            string buyurl = "ProductDetail.aspx?salecode=" + salecode + "&buytype=1" + "&key=" + key;
			if (_PageInfo.InfoList[i].isLimit)
				limitimg = limitimg + "<img class =\"limitimg\" src=\"../images/x.png\"/>";
            html = html + "<li class=\"s-li s-yellowRimInset\" data-product=\""+salecode+"\">\n"+"<a class=\"s-buyBtn\" href=\"" + buyurl + "\">\n" +"<div class=\"s-img bg-brown\">"+"<img src=\"" + imgurl + "\"/></div>\n<p title =\""+name+"\">"+name+"</p>\n<span class=\"s-btn btn-yellow\">"+price+"</span>\n</a>\n</li>\n";
        }
		html = html + "</ul>";
        shoplist.InnerHtml = html;

        
        string aspx = "ProductPet.aspx";
        Session["RetUrl"] = aspx + "?page=" + _page.ToString() + "&key=" + key + _catq;
        //下侧导航条
        string _pagedh = "";
        if (_page == 1)
            _pagedh = "<a class=\"disabled homeBtn\" >首页</a><a class=\"disabled prevBtn\" >上一页</a>";
        else
        {
            _pagedh = string.Format("<a class=\"homeBtn\" href=\"{0}?page=1&key=" + key + _catq + "\">首页</a>", aspx);
            _pagedh = _pagedh + string.Format("<a class=\"prevBtn\" href=\"{0}?page={1}&key={2}" + _catq + "\">上一页</a>", aspx, (_page - 1).ToString(), key);
        }
        for (int i = _page > 3 ? _page - 3 : 1; i <= (_page > 3 ? _page + 5 : 9) && i <= _PageInfo.PageCount; i++)
        {
            if (_page == i)
            {
                _pagedh = _pagedh + "<a class=\"s-pBtn\">"+_page.ToString() +"</a>";  
            }
            else
            {
                _pagedh = _pagedh + string.Format("<a class=\"active s-pBtn\" href=\"{0}?page={1}&key={2}" + _catq + "\">{1}</a>", aspx, i.ToString(), key); 
            }
        }
        if (_page >= _PageInfo.PageCount)
        {
            _pagedh = _pagedh + "<a class=\"disabled nextBtn\" >下一页</a><a class=\"disabled endBtn\" >尾页</a>";
        }
        else
        {
            _pagedh = _pagedh + string.Format("<a class=\"nextBtn\" href=\"{0}?page={1}&key={2}" + _catq + "\">下一页</a>", aspx, (_page+1).ToString(), key);
            _pagedh = _pagedh + string.Format("<a class=\"endBtn\" href=\"{0}?page={1}&key={2}" + _catq + "\">尾页</a>", aspx, _PageInfo.PageCount.ToString(), key);
        }
        pagedh.InnerHtml = _pagedh;
    }
}