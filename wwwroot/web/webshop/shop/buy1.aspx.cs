using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

public partial class shop_buy1 : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        string key = Request.Form["tempkey"];
        string saleCode = Request.Form["psaleCode"];
        string buycount = Request.Form["buycount"];
        string btype = Request.Form["btype"];
        string receiver = Request.Form["receiver"];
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
        if (!string.IsNullOrEmpty(saleCode))
            if (!long.TryParse(saleCode, out _salecode) || _salecode <= 0) { Session["PageMsg"] = "无效的商品信息."; Response.Redirect("../msg.aspx"); return; }
        else
        {
            Session["PageMsg"] = "无效的商品信息.";
            Response.Redirect("../msg.aspx");
            return;
        }
        short _buycount = 1;
        if (!string.IsNullOrEmpty(buycount))
            if (!short.TryParse(buycount, out _buycount)) _buycount = 1;
        if (_buycount < 1)
            _buycount = 1;
        if (_buycount > 5)
            _buycount = 5;
        ProductInfo _productInfo = DataBase.GetProductInfo(_salecode);
        if (_productInfo == null || _productInfo.state != 1)
        {
            Session["PageMsg"] = "该商品已下架或不存在.";
            Response.Redirect("../msg.aspx?key=" + key);
            return;
        }
        UserInfo _userinfo = (UserInfo)Session["UserInfo"];
        if (receiver == _userinfo.selectcharname)
        {
            Session["PageMsg"] = "发送人与接收人不能是同一玩家.";
            Response.Redirect("../msg.aspx?key=" + key);
            return;
        }
        int returnVal;
        if(_productInfo.type ==1 && (_productInfo.classid == 80001 || _productInfo.classid == 80002 || _productInfo.classid == 80003))
        {
            //服务
		if (_productInfo.isCP)
            returnVal = DataBase.BuyVIP(_userinfo.account, _userinfo.password, _salecode, btype, _buycount, _userinfo.selectcharname, receiver, _userinfo.server);
            else
            returnVal = DataBase.BuyVIP(_userinfo.account, _userinfo.password, _salecode, btype, _buycount, _userinfo.selectcharname, receiver, _userinfo.server);
            Session["PageMsg"] = GetErrMsg(returnVal, "vip");
        }
        else if (_productInfo.type == 2 && _productInfo.classid.ToString().Length ==4)
        {
            //角色卡
            if (_productInfo.isCP)
                returnVal = DataBase.BuyCharacterCardCP(_userinfo.account, _userinfo.password, _salecode, btype, _buycount, _userinfo.selectcharname, receiver, _userinfo.server);
            else
                returnVal = DataBase.BuyCharacterCard(_userinfo.account, _userinfo.password, _salecode, btype, _buycount, _userinfo.selectcharname, receiver, _userinfo.server);
            Session["PageMsg"] = GetErrMsg(returnVal, "charcard");
        }
        else if (_productInfo.type == 3)
        {
            //宠物类两条通道：classid 是种族号 -> BuyPetCard（游戏端直接建宠物）；
            //               classid 是召唤口哨/宠物卡道具 -> BuyItem（发道具自己召唤）
            if (DataBase.IsPetRace(_productInfo.classid))
            {
                if (_productInfo.isCP)
                    returnVal = DataBase.BuyPetCardCP(_userinfo.account, _userinfo.password, _salecode, btype, _buycount, _userinfo.selectcharname, receiver, _userinfo.server);
                else
                    returnVal = DataBase.BuyPetCard(_userinfo.account, _userinfo.password, _salecode, btype, _buycount, _userinfo.selectcharname, receiver, _userinfo.server);
            }
            else
            {
                if (_productInfo.isCP)
                    returnVal = DataBase.BuyItemCP(_userinfo.account, _userinfo.password, _salecode, btype, _buycount, _userinfo.selectcharname, receiver, _userinfo.server);
                else
                    returnVal = DataBase.BuyItem(_userinfo.account, _userinfo.password, _salecode, btype, _buycount, _userinfo.selectcharname, receiver, _userinfo.server);
                if (returnVal == 50201)
                {
                    DataBase.NotifyItemShop(btype == "2" ? receiver : _userinfo.selectcharname);
                }
            }
            Session["PageMsg"] = GetErrMsg(returnVal, "petcard");
        }
        else if (_productInfo.type == 4 || _productInfo.type == 5 || _productInfo.type == 6 || _productInfo.type == 7 || _productInfo.type == 8)
        {
            //道具
            if (_productInfo.isCP)
                returnVal = DataBase.BuyItemCP(_userinfo.account, _userinfo.password, _salecode, btype, _buycount, _userinfo.selectcharname, receiver, _userinfo.server);
            else
                returnVal = DataBase.BuyItem(_userinfo.account, _userinfo.password, _salecode, btype, _buycount, _userinfo.selectcharname, receiver, _userinfo.server);
            if (returnVal ==  50201)
            {
                // 统一走公共通知：购买发给自己的角色，赠送发给接收者
                DataBase.NotifyItemShop(btype == "2" ? receiver : _userinfo.selectcharname);
            }
            Session["PageMsg"] = GetErrMsg(returnVal, "item");
        }
        else
        {
            //类型异常
            Session["PageMsg"] = "无效的商品类型.";
        }
        Response.Redirect("../msg.aspx?key=" + key);
        return;
    }
    public string GetErrMsg(int rv, string kind = "")
    {
        string msg = "";
        if (rv == 50201)
        {
            if (kind == "vip")
                msg = "购买成功，请回角色选择界面重新进入即可生效。";
            else if (kind == "charcard" || kind == "petcard")
                msg = "购买成功，请回角色选择界面领取。";
            else
                msg = "购买成功，物品已自动送进商城保管盒，几秒到账，无需退出游戏。";
        }
		else if (rv == 35) 
        {
            msg = "未到该商品的出售日期.(35).";
        }
		else if (rv == 34) 
        {
            msg = "该商品不允许赠送(34).";
        }
		else if (rv == 33) 
        {
            msg = "你已购买过该商品 (该商品同帐号限购1个)(33).";
        }
		else if (rv == 32) 
        {
            msg = "已超过该限量商品的购买日期(32).";
        }
		else if (rv == 31) 
        {
            msg = "该限量商品库存不足(31).";
        }
        else if (rv == 20) 
        {
            msg = "错误的帐户信息(20).";
        }
        else if (rv == 19)
        {
            msg = "无效的购买者(19).";
            return msg;
        }
        else if (rv == 18)
        {
            msg = "购买的商品不存在(18).";
        }
        else if (rv == 27)
        {
            msg = "你的积分不足(27).";
        }
        else if (rv == 17)
        {
            msg = "你的货币不足,请充值(17).";
        }
        else if (rv == 16)
        {
            msg = "无效的接收者(16).";
        }
        else if (rv == 15)
        {
            msg = "无效的购买类型,只支持购买或赠送(15).";
        }
        else if (rv == 14)
        {
            msg = "未知的错误(14).";
        }
        else if (rv == 13)
        {
            msg = "未知的错误(13).";
        }
		else if (rv == 12)
        {
            msg = "限购的数量已达到最大值(12).";
        }
		else if (rv == 11)
        {
            msg = "这个商品只能购买一个，请重新选择数量(11).";
        }
        else
        {
            msg = "未知的错误" + rv.ToString();
        }
        return msg;
    }
}