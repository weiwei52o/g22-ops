using System;
using System.Data.SqlClient;
using System.Web;
using System.Web.UI;
using System.Web.UI.HtmlControls;
using System.Web.UI.WebControls;

public partial class shop_ProductDetail : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        // 核心参数提取与校验
        string key = Request["key"];
        string salecode = Request["salecode"];
        if (string.IsNullOrEmpty(key) || string.IsNullOrEmpty(salecode) || Session["UserInfo"] == null)
        {
            Session["ErrMsg"] = "信息无效，请关闭页面重新打开.";
            Response.Redirect("../err.aspx");
            return;
        }

        // 用户身份校验
        UserInfo user = (UserInfo)Session["UserInfo"];
        if (user.key != key)
        {
            Session["LoginMsg"] = "用户信息过期，请重新登录.";
            Response.Redirect("../Login.aspx?key=" + key);
            return;
        }

        // 更新用户信息
        UserInfo latestUser = DataBase.GetUserInfo(user.account, user.password);
        if (latestUser == null)
        {
            Session["LoginMsg"] = "用户信息过期，请重新登录.";
            Response.Redirect("../Login.aspx?key=" + key);
            return;
        }
        user.points = latestUser.points;
        user.credits = latestUser.credits;
        Session["UserInfo"] = user;

        // 商品信息获取与校验
        long saleCode = 0;
        if (!long.TryParse(salecode, out saleCode))
        {
            Session["ErrMsg"] = "无效的商品编码";
            Response.Redirect("../err.aspx");
            return;
        }
        ProductInfo product = DataBase.GetProductInfo(saleCode);
        if (product == null)
        {
            Session["ErrMsg"] = "商品不存在或已下架.";
            Response.Redirect("../err.aspx");
            return;
        }
        // 下架商品不允许通过直链查看/购买
        if (product.state != 1)
        {
            Session["ErrMsg"] = "该商品已下架.";
            Response.Redirect("../err.aspx");
            return;
        }

        // 绑定所有导航跳转按钮
        ((HtmlAnchor)hotUrl).HRef = "ProductHot.aspx?key=" + key + "&page=1";
        ((HtmlAnchor)serviceUrl).HRef = "ProductService.aspx?key=" + key + "&page=1";
        ((HtmlAnchor)highServiceUrl).HRef = "ProductService1.aspx?key=" + key + "&page=1";
        ((HtmlAnchor)charcardUrl).HRef = "ProductCharacter.aspx?key=" + key + "&page=1";
        ((HtmlAnchor)petcardUrl).HRef = "ProductPet.aspx?key=" + key + "&page=1";
        ((HtmlAnchor)itemshopUrl3).HRef = "ProductItem3.aspx?key=" + key + "&page=1";
        ((HtmlAnchor)itemshopUrl4).HRef = "ProductItem4.aspx?key=" + key + "&page=1";
        ((HtmlAnchor)itemshopUrl).HRef = "ProductItem.aspx?key=" + key + "&page=1";
        ((HtmlAnchor)creditshopUrl).HRef = "ProductCP.aspx?key=" + key + "&page=1";

        // 绑定用户信息展示
        ((HtmlAnchor)charname).InnerText = string.IsNullOrEmpty(user.selectcharname) ? "未选择" : user.selectcharname;
        ((HtmlGenericControl)points).InnerText = "点券:" + user.points.ToString();
        ((HtmlGenericControl)credits).InnerText = "积分:" + user.credits.ToString();

        // 绑定商品图片
        ((HtmlImage)pimg).Src = "../images/itemimg/" + product.img;
        
        // 绑定商品名称
        if (product.count > 1)
            ((HtmlGenericControl)pname).InnerText = product.name + "(x" + product.count.ToString() + ")";
        else
            ((HtmlGenericControl)pname).InnerText = product.name;

        // 绑定商品单价
        if (product.isCP)
            ((HtmlGenericControl)pprice).InnerText = "单价：" + product.price.ToString() + " 积分";
        else
            ((HtmlGenericControl)pprice).InnerText = "单价：" + product.price.ToString() + " 点";

        // 限购提示（仅 isLimit 商品；取不到限购数据时不显示，不影响购买）
        ((HtmlGenericControl)pstock).InnerText = product.isLimit ? "限购：有" : "限购：无";
        string limitTip = "";
        try
        {
            if (product.isLimit)
            {
                LimitData ld = DataBase.GetProductLimitData(product.salecode);
                if (ld != null)
                {
                    string t = "";
                    if (ld.stock >= 0) t += "剩余 " + ld.stock + " 件　";
                    if (ld.onlyone) t += "每个账号限购 1 件";
                    if (t.Length > 0) limitTip = "<div style=\"color:#b03030;padding:4px 0;\">限购：" + t + "</div>";
                }
            }
        }
        catch (Exception) { }

        // 绑定商品简介/物品介绍
        ((HtmlGenericControl)pdetail).InnerHtml = limitTip + System.Web.HttpUtility.HtmlEncode(product.desc == null ? "" : product.desc).Replace("\r\n", "<br/>").Replace("\n", "<br/>");

        // 同类推荐（同 type 在售商品，热卖优先，取 4 个；查询失败则整块不显示）
        try
        {
            string relHtml = "";
            string connStr = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
            using (SqlConnection conn = new SqlConnection(connStr))
            {
                conn.Open();
                using (SqlCommand cmd = new SqlCommand(
                    "SELECT TOP 4 salecode, name, price, isCP, img FROM dbo.Product " +
                    "WHERE state = 1 AND type = @type AND salecode <> @salecode " +
                    "ORDER BY ishot DESC, salecode DESC", conn))
                {
                    cmd.Parameters.Add("@type", System.Data.SqlDbType.TinyInt).Value = product.type;
                    cmd.Parameters.Add("@salecode", System.Data.SqlDbType.BigInt).Value = product.salecode;
                    using (SqlDataReader dr = cmd.ExecuteReader())
                    {
                        while (dr.Read())
                        {
                            long relCode = dr.GetInt64(0);
                            string relName = HttpUtility.HtmlEncode(dr.IsDBNull(1) ? "" : dr.GetString(1));
                            int relPrice = dr.IsDBNull(2) ? 0 : dr.GetInt32(2);
                            bool relCp = !dr.IsDBNull(3) && dr.GetBoolean(3);
                            string relImg = HttpUtility.HtmlEncode(dr.IsDBNull(4) ? "" : dr.GetString(4));

                            relHtml += "<a href=\"ProductDetail.aspx?key=" + HttpUtility.UrlEncode(key) + "&amp;salecode=" + relCode + "\" "
                                     + "style=\"display:inline-block;width:112px;margin:6px 4px;text-align:center;color:#5b3a1a;text-decoration:none;vertical-align:top;\">"
                                     + "<img src=\"../images/itemimg/" + relImg + "\" alt=\"\" style=\"width:56px;height:56px;border:0;\" /><br/>"
                                     + "<span style=\"display:block;height:34px;overflow:hidden;font-size:12px;line-height:1.4;\">" + relName + "</span>"
                                     + "<b style=\"font-size:12px;color:#b03030;\">" + relPrice.ToString() + (relCp ? " 积分" : " 点") + "</b></a>";
                        }
                    }
                }
            }
            if (relHtml.Length > 0)
            {
                ((HtmlGenericControl)relList).InnerHtml = relHtml;
                relBox.Visible = true;
                // 详情容器原本固定 450px 且 overflow:hidden，加推荐后要放开高度，否则被裁掉
                ((HtmlGenericControl)detailBox).Style["height"] = "auto";
            }
        }
        catch (Exception) { }

        // 绑定隐藏域（用于后续操作）
        ((HtmlInputHidden)psaleCode).Value = product.salecode.ToString();
        ((HtmlInputHidden)tempkey).Value = key;
    }

    // 购买按钮事件（直接执行购买逻辑）
    protected void forbuyitem(object sender, EventArgs e)
    {
        UserInfo user = (UserInfo)Session["UserInfo"];
        ExecuteBuy("1", user.selectcharname); // 1=自购
    }

    // 赠送按钮事件（直接执行赠送逻辑）
    protected void forgiveitem(object sender, EventArgs e)
    {
        HtmlInputText txtReceiver = (HtmlInputText)FindControl("txtReceiver");
        string receiverName = "";
        if (txtReceiver != null && txtReceiver.Value != null)
        {
            receiverName = txtReceiver.Value.Trim();
        }

        if (string.IsNullOrEmpty(receiverName))
        {
            Response.Write("<script>alert('请输入接收者角色名');</script>");
            return;
        }

        ExecuteBuy("2", receiverName); // 2=赠送
    }

    // 统一购买逻辑
    private void ExecuteBuy(string buyType, string receiverName)
    {
        UserInfo user = (UserInfo)Session["UserInfo"];
        string key = Request["key"];
        long saleCode = long.Parse(Request["salecode"]);
        short buyCount = 1;

        // 读取购买数量（从下拉框获取）
        DropDownList ddlBuyCount = (DropDownList)FindControl("ddlBuyCount");
        if (ddlBuyCount != null && ddlBuyCount.Items.Count > 0)
        {
            short.TryParse(ddlBuyCount.SelectedValue, out buyCount);
            if (buyCount < 1) buyCount = 1;
            if (buyCount > 5) buyCount = 5;
        }
        // 兼容表单提交的buycount参数
        else
        {
            string buycountStr = Request["buycount"];
            short.TryParse(buycountStr, out buyCount);
            if (buyCount < 1) buyCount = 1;
            if (buyCount > 5) buyCount = 5;
        }

        // 调用数据库购买（按商品类型分流，与老页面 buy1.aspx.cs 保持一致）
        ProductInfo _prod = DataBase.GetProductInfo(saleCode);
        // 三条通道，缺一不可：
        //   1) 会员(type=1 且 classid=80001/80002/80003) -> BuyVIP，写 mabi_shop.Shop_premiumpack
        //   2) 角色卡(type=2) -> BuyCharacterCard，写 mabi_shop.shop_charactercard，游戏端按 '100_卡号' 发卡
        //   3) 其余(道具/宠物卡/服务) -> BuyItem，写 sst_order_details，游戏端按 product_dbid 造道具
        bool _isVip = _prod != null && _prod.type == 1 && (_prod.classid == 80001 || _prod.classid == 80002 || _prod.classid == 80003);
        bool _isCard = _prod != null && _prod.type == 2;
        // 宠物类：classid 是种族号（webshop.dbo.petrace）时走宠物卡通道，直接在游戏里建宠物；
        //          否则 classid 是召唤口哨/宠物卡道具，走 BuyItem 发道具。
        bool _isPetRace = _prod != null && _prod.type == 3 && DataBase.IsPetRace(_prod.classid);
        int buyResult;
        if (_isVip)
        {
            buyResult = DataBase.BuyVIP(user.account, user.password, saleCode, buyType, buyCount, user.selectcharname, receiverName, user.server);
        }
        else if (_isCard)
        {
            buyResult = _prod.isCP
                ? DataBase.BuyCharacterCardCP(user.account, user.password, saleCode, buyType, buyCount, user.selectcharname, receiverName, user.server)
                : DataBase.BuyCharacterCard(user.account, user.password, saleCode, buyType, buyCount, user.selectcharname, receiverName, user.server);
        }
        else if (_isPetRace)
        {
            buyResult = _prod.isCP
                ? DataBase.BuyPetCardCP(user.account, user.password, saleCode, buyType, buyCount, user.selectcharname, receiverName, user.server)
                : DataBase.BuyPetCard(user.account, user.password, saleCode, buyType, buyCount, user.selectcharname, receiverName, user.server);
        }
        else
        {
            buyResult = (_prod != null && _prod.isCP)
                ? DataBase.BuyItemCP(user.account, user.password, saleCode, buyType, buyCount, user.selectcharname, receiverName, user.server)
                : DataBase.BuyItem(user.account, user.password, saleCode, buyType, buyCount, user.selectcharname, receiverName, user.server);
        }

        // 结果处理
        switch (buyResult)
        {
            case 50201:
                string orderNo = GetLastOrderNo(user.account);
                RedisHelper.SetOrder(orderNo, user.account, user.selectcharname, saleCode, buyCount);
                UserInfo latestUser = DataBase.GetUserInfo(user.account, user.password);
                RedisHelper.UpdateUserAsset(user.account, latestUser.points, latestUser.credits);
                if (!_isVip && !_isCard && !_isPetRace)
                {
                    RedisHelper.PushPendingItem(receiverName, saleCode, buyCount);
                    // 通知服务端立刻取单：购买发给自己的角色，赠送发给接收者
                    DataBase.NotifyItemShop(buyType == "2" ? receiverName : user.selectcharname);
                }
                Response.Redirect("../msg.aspx?key=" + key + "&ok=1&back=ProductItem");
                break;
            case 17:
                Session["PageMsg"] = "点券不足，请先充值。";
                Response.Redirect("../msg.aspx?key=" + key + "&back=ProductItem");
                break;
            case 18:
                Session["PageMsg"] = "商品不存在。";
                Response.Redirect("../msg.aspx?key=" + key + "&back=ProductItem");
                break;
            case 19:
                Session["PageMsg"] = "购买者角色不存在。";
                Response.Redirect("../msg.aspx?key=" + key + "&back=ProductItem");
                break;
            case 20:
                Session["PageMsg"] = "账号密码错误。";
                Response.Redirect("../msg.aspx?key=" + key + "&back=ProductItem");
                break;
            default:
                Session["PageMsg"] = "购买失败，请重试。";
                Response.Redirect("../msg.aspx?key=" + key + "&back=ProductItem");
                break;
        }
    }

    // 获取最新订单号
    private string GetLastOrderNo(string account)
    {
        string connStr = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        string orderNo = "";
        using (SqlConnection conn = new SqlConnection(connStr))
        {
            conn.Open();
            SqlCommand cmd = new SqlCommand(
                "SELECT MAX(order_no) FROM [order] WHERE account = @account",
                conn
            );
            cmd.Parameters.Add("@account", System.Data.SqlDbType.NVarChar, 50).Value = account;
            object result = cmd.ExecuteScalar();
            if (result != DBNull.Value)
            {
                orderNo = result.ToString();
            }
        }
        return orderNo;
    }
}