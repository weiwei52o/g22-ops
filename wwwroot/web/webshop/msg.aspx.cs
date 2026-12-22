using System;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;
// 移除无效的 using webshop; 引用
// using webshop;

public partial class msg : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        string key = Request["key"];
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

        // 原有：更新用户信息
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

        // 原有：角色名显示
        charname.InnerText = string.IsNullOrEmpty(_temp.selectcharname) ? "未选择" : _temp.selectcharname;

        // 直接调用全局 RedisHelper
        Tuple<int, int> redisAsset = RedisHelper.GetUserAsset(_temp.account);
        int showPoints = redisAsset.Item1;
        int showCredits = redisAsset.Item2;

        // Redis 无数据时同步数据库数据
        if (showPoints == 0 && showCredits == 0)
        {
            showPoints = _temp.points;
            showCredits = _temp.credits;
            RedisHelper.UpdateUserAsset(_temp.account, showPoints, showCredits);
        }

        // 实时显示资产
        points.InnerText = "点券:" + showPoints.ToString();
        credits.InnerText = "积分:" + showCredits.ToString();

        // 原有：导航链接
        hotUrl.HRef = "shop/ProductHot.aspx?key=" + key + "&page=1";
        serviceUrl.HRef = "shop/ProductService.aspx?key=" + key + "&page=1";
        highServiceUrl.HRef = "shop/ProductService1.aspx?key=" + key + "&page=1";
        charcardUrl.HRef = "shop/ProductCharacter.aspx?key=" + key + "&page=1";
        petcardUrl.HRef = "shop/ProductPet.aspx?key=" + key + "&page=1";
        itemshopUrl3.HRef = "shop/ProductItem3.aspx?key=" + key + "&page=1";
        itemshopUrl4.HRef = "shop/ProductItem4.aspx?key=" + key + "&page=1";
        itemshopUrl.HRef = "shop/ProductItem.aspx?key=" + key + "&page=1";
        creditshopUrl.HRef = "shop/ProductCP.aspx?key=" + key + "&page=1";
        charname.HRef = "../selectuser.aspx?key=" + key;

        // 原有：PageMsg 显示
        if (Session["PageMsg"] != null)
        {
            pagemsg.InnerText = Session["PageMsg"].ToString();
        }

        // 购买成功态：用页面内成功卡片替代裸文字提示
        string pageMsg = Session["PageMsg"] == null ? "" : Session["PageMsg"].ToString();
        bool isBuyOk = (Request["ok"] == "1") || pageMsg.IndexOf("购买成功") >= 0;
        if (isBuyOk)
        {
            string backPage = Request["back"];
            if (string.IsNullOrEmpty(backPage)) backPage = "ProductHot";
            string backUrl = "shop/" + backPage + ".aspx?key=" + key + "&page=1";

            divGroupName.InnerText = "购买成功";
            shoplist.InnerHtml =
                "<div class=\"s-ok\">" +
                    "<div class=\"s-ok-ico\"></div>" +
                    "<h3 class=\"s-ok-tit\">已放入游戏内「商城保管盒」</h3>" +
                    "<p class=\"s-ok-sub\">稍等片刻，关掉保管盒面板再重新打开即可看到并领取</p>" +
                    "<a class=\"s-ok-btn\" href=\"" + backUrl + "\">继续购物</a>" +
                    "<p class=\"s-ok-auto\">5 秒后自动返回商城</p>" +
                "</div>" +
                "<script>setTimeout(function(){location.href='" + backUrl + "';},5000);</script>";
            pagemsg.InnerText = "";
            layer3.Visible = false;

            // 成功提示只显示一次
            Session.Remove("PageMsg");
        }
    }
}