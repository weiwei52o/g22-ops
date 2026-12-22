using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

public partial class shop_GiftConfirm : System.Web.UI.Page
{
    protected string GcOptions = "";

    protected void Page_Load(object sender, EventArgs e)
    {
        string salecode = Request["psaleCode"];
        string buycounth = Request["buycount"];
        string buytype = Request["btype"];
        string key = Request["tempkey"];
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
        long _salecode = 0;
        if (!string.IsNullOrEmpty(salecode) && long.TryParse(salecode, out _salecode) && _salecode > 0)
        {
            // ok
        }
        else
        {
            Session["PageMsg"] = "无效的商品信息.";
            Response.Redirect("../msg.aspx");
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
        // 赠送接收者：列出本账号角色，供下拉快速填入（也可手输他人角色名）
        try
        {
            System.Text.StringBuilder _sb = new System.Text.StringBuilder();
            _sb.Append("<option value=\"\">从我的角色选择…</option>");
            List<UserChar> _uc = DataBase.GetUserChar(_temp.account, _temp.server);
            for (int i = 0; i < _uc.Count; i++)
            {
                string _n = _uc[i].name;
                if (string.IsNullOrEmpty(_n)) continue;
                _sb.Append("<option value=\"" + HttpUtility.HtmlEncode(_n) + "\">" + HttpUtility.HtmlEncode(_n) + "</option>");
            }
            GcOptions = _sb.ToString();
        }
        catch (Exception) { GcOptions = ""; }
        points.InnerText = "点券:" + _temp.points.ToString();
        credits.InnerText = "积分:" + _temp.credits.ToString();
        

        tempkey.Value = key;
        psaleCode.Value = _salecode.ToString();
        int _bcSafe = 1;
        if (!int.TryParse(buycounth, out _bcSafe) || _bcSafe < 1) _bcSafe = 1;
        if (_bcSafe > 5) _bcSafe = 5;
        buycount.Value = _bcSafe.ToString();
        btype.Value = buytype;
        hotUrl.HRef = "ProductHot.aspx?key=" + key + "&page=1";
        serviceUrl.HRef = "ProductService.aspx?key=" + key + "&page=1";
        highServiceUrl.HRef = "ProductService1.aspx?key=" + key + "&page=1";
        charcardUrl.HRef = "ProductCharacter.aspx?key=" + key + "&page=1";
        petcardUrl.HRef = "ProductPet.aspx?key=" + key + "&page=1";
        itemshopUrl3.HRef = "ProductItem3.aspx?key=" + key + "&page=1";
        itemshopUrl4.HRef = "ProductItem4.aspx?key=" + key + "&page=1";
        itemshopUrl.HRef = "ProductItem.aspx?key=" + key + "&page=1"; 
        creditshopUrl.HRef = "ProductCP.aspx?key=" + key + "&page=1";

        ProductInfo _productInfo = DataBase.GetProductInfo(_salecode);
        if (_productInfo == null || _productInfo.state != 1)
        {
            Session["PageMsg"] = "该商品已下架或不存在.";
            Response.Redirect("../msg.aspx?key=" + key);
            return;
        }
        if (_productInfo != null)
        {
            pimg.Src = "../images/itemimg/" + _productInfo.img;
            if (_productInfo.count > 1)
                pname.InnerText = _productInfo.name + "(x" + _productInfo.count.ToString() + ")";
            else
                pname.InnerText = _productInfo.name;
            int _buycount = 1;
            if (!int.TryParse(buycounth, out _buycount)) _buycount = 1;
            if (_buycount < 1)
                _buycount =1;
            if (_buycount > 5)
                _buycount = 5;
            count.InnerText = _buycount.ToString();
            if (_productInfo.isCP)
                totalprice.InnerText = (_buycount * _productInfo.price).ToString() + "积分";
            else
                totalprice.InnerText = (_buycount * _productInfo.price).ToString() + "点";
			pdetail.InnerHtml = System.Web.HttpUtility.HtmlEncode(_productInfo.desc == null ? "" : _productInfo.desc).Replace("\r\n", "<br/>").Replace("\n", "<br/>");
        }
    }
}