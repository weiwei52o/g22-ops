﻿using System;
using System.Data.SqlClient;
using System.Web;
using System.Web.UI;
using System.Web.UI.HtmlControls;
using StackExchange.Redis;

public partial class shop_PaymentConfirm : System.Web.UI.Page
{
    private static IDatabase redisDb;
    private static ConnectionMultiplexer redisConnection;

    protected override void OnInit(EventArgs e)
    {
        base.OnInit(e);
        if (redisConnection == null)
        {
            InitRedis();
        }
    }

    private void InitRedis()
    {
        try
        {
            string redisConnStr = System.Configuration.ConfigurationManager.AppSettings["redisConnectionString"];
            if (string.IsNullOrEmpty(redisConnStr))
            {
                WriteLog("redis_config_error.log", "[" + DateTime.Now.ToString() + "] Web.config 缺失 redisConnectionString 配置\r\n");
                return;
            }
            if (!redisConnStr.Contains("connectTimeout"))
            {
                redisConnStr += ",connectTimeout=5000";
            }
            if (!redisConnStr.Contains("allowAdmin"))
            {
                redisConnStr += ",allowAdmin=true";
            }
            redisConnection = ConnectionMultiplexer.Connect(redisConnStr);
            redisDb = redisConnection.GetDatabase();
            string safeConnStr = System.Text.RegularExpressions.Regex.Replace(redisConnStr, "(?i)password\s*=\s*[^,;]*", "password=***");
            WriteLog("redis_success.log", "[" + DateTime.Now.ToString() + "] Redis 连接成功：" + safeConnStr + "\r\n");
        }
        catch (Exception ex)
        {
            WriteLog("redis_error.log", "[" + DateTime.Now.ToString() + "] Redis 初始化失败：" + ex.Message + "\r\n");
        }
    }

    protected void Page_Load(object sender, EventArgs e)
    {
        if (redisDb == null)
        {
            Response.Write("<script>alert('Redis 缓存未连接，购买速度可能较慢');</script>");
        }
        string key = Request["tempkey"];
        string psaleCode = Request["psaleCode"];
        string buyCountStr = Request["buycount"];
        string buyType = Request["btype"];
        if (string.IsNullOrEmpty(key) || string.IsNullOrEmpty(psaleCode) || string.IsNullOrEmpty(buyCountStr) 
            || string.IsNullOrEmpty(buyType) || (buyType != "1" && buyType != "2") || Session["UserInfo"] == null)
        {
            Session["ErrMsg"] = "支付参数无效，请重新操作";
            Response.Redirect("../err.aspx");
            return;
        }
        UserInfo user = (UserInfo)Session["UserInfo"];
        if (user.key != key)
        {
            Session["LoginMsg"] = "用户信息过期，请重新登录";
            Response.Redirect("../Login.aspx?key=" + key);
            return;
        }
        long saleCode = 0;
        if (!long.TryParse(psaleCode, out saleCode))
        {
            Session["ErrMsg"] = "无效的商品编码";
            Response.Redirect("../err.aspx");
            return;
        }
        ProductInfo product = DataBase.GetProductInfo(saleCode);
        if (product == null)
        {
            Session["ErrMsg"] = "商品不存在或已下架";
            Response.Redirect("../err.aspx");
            return;
        }
        // 下架商品不允许进入支付确认
        if (product.state != 1)
        {
            Session["ErrMsg"] = "该商品已下架.";
            Response.Redirect("../err.aspx");
            return;
        }
        BindAllPageData(user, product, buyCountStr, buyType, key);
    }

    private void BindAllPageData(UserInfo user, ProductInfo product, string buyCountStr, string buyType, string key)
    {
        int buyCount = 1;
        int.TryParse(buyCountStr, out buyCount);
        if (buyCount < 1) buyCount = 1;
        if (buyCount > 5) buyCount = 5;
        int totalAmount = buyCount * product.price;
        string payUnit = product.isCP ? "积分" : "点券";

        // 修正：确保<a>标签使用HtmlAnchor转换
        HtmlAnchor hotUrl = (HtmlAnchor)FindControl("hotUrl");
        if (hotUrl != null) hotUrl.HRef = "ProductHot.aspx?key=" + key + "&page=1";

        HtmlAnchor serviceUrl = (HtmlAnchor)FindControl("serviceUrl");
        if (serviceUrl != null) serviceUrl.HRef = "ProductService.aspx?key=" + key + "&page=1";

        HtmlAnchor highServiceUrl = (HtmlAnchor)FindControl("highServiceUrl");
        if (highServiceUrl != null) highServiceUrl.HRef = "ProductService1.aspx?key=" + key + "&page=1";

        HtmlAnchor charcardUrl = (HtmlAnchor)FindControl("charcardUrl");
        if (charcardUrl != null) charcardUrl.HRef = "ProductCharacter.aspx?key=" + key + "&page=1";

        HtmlAnchor petcardUrl = (HtmlAnchor)FindControl("petcardUrl");
        if (petcardUrl != null) petcardUrl.HRef = "ProductPet.aspx?key=" + key + "&page=1";

        HtmlAnchor itemshopUrl3 = (HtmlAnchor)FindControl("itemshopUrl3");
        if (itemshopUrl3 != null) itemshopUrl3.HRef = "ProductItem3.aspx?key=" + key + "&page=1";

        HtmlAnchor itemshopUrl4 = (HtmlAnchor)FindControl("itemshopUrl4");
        if (itemshopUrl4 != null) itemshopUrl4.HRef = "ProductItem4.aspx?key=" + key + "&page=1";

        HtmlAnchor itemshopUrl = (HtmlAnchor)FindControl("itemshopUrl");
        if (itemshopUrl != null) itemshopUrl.HRef = "ProductItem.aspx?key=" + key + "&page=1";

        HtmlAnchor creditshopUrl = (HtmlAnchor)FindControl("creditshopUrl");
        if (creditshopUrl != null) creditshopUrl.HRef = "ProductCP.aspx?key=" + key + "&page=1";

        HtmlAnchor lnkBack = (HtmlAnchor)FindControl("lnkBack");
        if (lnkBack != null) lnkBack.HRef = "ProductDetail.aspx?key=" + key + "&salecode=" + product.salecode.ToString();

        HtmlAnchor charname = (HtmlAnchor)FindControl("charname");
        if (charname != null) charname.InnerText = string.IsNullOrEmpty(user.selectcharname) ? "未选择角色" : user.selectcharname;

        // 修正：页面中points和credits是<p>标签，使用HtmlGenericControl转换（正确保留）
        HtmlGenericControl points = (HtmlGenericControl)FindControl("points");
        if (points != null) points.InnerText = "可用点券: " + user.points.ToString();

        HtmlGenericControl credits = (HtmlGenericControl)FindControl("credits");
        if (credits != null) credits.InnerText = product.isCP ? "可用积分: " + user.credits.ToString() : "";

        HtmlImage pimg = (HtmlImage)FindControl("pimg");
        if (pimg != null)
        {
            pimg.Src = "../images/itemimg/" + product.img;
            pimg.Alt = product.name;
        }

        HtmlGenericControl pname = (HtmlGenericControl)FindControl("pname");
        if (pname != null)
        {
            pname.InnerText = product.count > 1 ? product.name + "(x" + product.count.ToString() + ")" : product.name;
        }

        HtmlGenericControl price = (HtmlGenericControl)FindControl("price");
        if (price != null) price.InnerText = "单价: " + product.price.ToString() + payUnit;

        HtmlGenericControl count = (HtmlGenericControl)FindControl("count");
        if (count != null) count.InnerText = buyCount.ToString();

        HtmlGenericControl totalprice = (HtmlGenericControl)FindControl("totalprice");
        if (totalprice != null) totalprice.InnerText = totalAmount.ToString() + payUnit;

        HtmlGenericControl pdetail = (HtmlGenericControl)FindControl("pdetail");
        if (pdetail != null) pdetail.InnerHtml = System.Web.HttpUtility.HtmlEncode(product.desc == null ? "" : product.desc).Replace("\r\n", "<br/>").Replace("\n", "<br/>");

        HtmlInputHidden tempkey = (HtmlInputHidden)FindControl("tempkey");
        if (tempkey != null) tempkey.Value = key;

        HtmlInputHidden psaleCodeCtrl = (HtmlInputHidden)FindControl("psaleCode");
        if (psaleCodeCtrl != null) psaleCodeCtrl.Value = product.salecode.ToString();

        HtmlInputHidden buycountCtrl = (HtmlInputHidden)FindControl("buycount");
        if (buycountCtrl != null) buycountCtrl.Value = buyCount.ToString();

        HtmlInputHidden btypeCtrl = (HtmlInputHidden)FindControl("btype");
        if (btypeCtrl != null) btypeCtrl.Value = buyType;
    }

    protected void btnConfirmPay_Click(object sender, EventArgs e)
    {
        string key = GetHiddenValue("tempkey");
        long saleCode = GetHiddenValueAsLong("psaleCode");
        int buyCount = GetHiddenValueAsInt("buycount", 1);
        if (buyCount < 1) buyCount = 1;
        if (buyCount > 5) buyCount = 5;
        string buyType = GetHiddenValue("btype");

        UserInfo user = (UserInfo)Session["UserInfo"];
        if (user == null || user.key != key || string.IsNullOrEmpty(buyType))
        {
            Response.Write("<script>alert('信息已过期，请刷新页面');location.reload();</script>");
            return;
        }

        int buyResult = DataBase.BuyItem(
            user.account,
            user.password,
            saleCode,
            buyType,
            (short)buyCount,
            user.selectcharname,
            buyType == "2" ? GetReceiverName() : user.selectcharname,
            user.server
        );

        if (buyResult == 50201 || buyResult == 1)
        {
            // 通知服务端立刻取单，避免只能等轮询或重登
            DataBase.NotifyItemShop(buyType == "2" ? GetReceiverName() : user.selectcharname);
            try
            {
                string orderNo = GetLastOrderNo(user.account);
                if (!string.IsNullOrEmpty(orderNo) && redisDb != null)
                {
                    redisDb.HashSet(
                        "order:" + orderNo,
                        new HashEntry[] {
                            new HashEntry("account", user.account),
                            new HashEntry("charname", user.selectcharname),
                            new HashEntry("salecode", saleCode.ToString()),
                            new HashEntry("count", buyCount.ToString()),
                            new HashEntry("payType", buyType == "1" ? "自用" : "赠送"),
                            new HashEntry("createTime", DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss"))
                        }
                    );
                    redisDb.KeyExpire("order:" + orderNo, TimeSpan.FromHours(24));
                }

                UserInfo latestUser = DataBase.GetUserInfo(user.account, user.password);
                if (latestUser != null && redisDb != null)
                {
                    redisDb.HashSet(
                        "user:" + user.account,
                        new HashEntry[] {
                            new HashEntry("points", latestUser.points.ToString()),
                            new HashEntry("credits", latestUser.credits.ToString()),
                            new HashEntry("updateTime", DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss"))
                        }
                    );
                }

                string receiver = buyType == "2" ? GetReceiverName() : user.selectcharname;
                if (!string.IsNullOrEmpty(receiver) && redisDb != null)
                {
                    string queueItem = receiver + "|" + saleCode + "|" + buyCount + "|" + DateTime.Now.Ticks;
                    redisDb.ListRightPush("pending_items", queueItem);
                    redisDb.ListTrim("pending_items", -10000, -1);
                }

                WriteLog("redis_success.log", "[" + DateTime.Now.ToString() + "] 订单" + orderNo + "缓存更新完成\r\n");
            }
            catch (Exception ex)
            {
                WriteLog("redis_error.log", "[" + DateTime.Now.ToString() + "] Redis 操作失败：" + ex.Message + "\r\n");
            }

            Response.Write("<script>");
            Response.Write("alert('支付成功，道具已实时到账！');");
            Response.Write("setTimeout(function(){ location.href='ProductItem.aspx?key=" + key + "&page=1'; }, 100);");
            Response.Write("</script>");
            Response.End();
        }
        else
        {
            string errMsg = "购买失败，错误码：" + buyResult;
            switch (buyResult)
            {
                case 17: errMsg = "点券不足，请先充值"; break;
                case 18: errMsg = "商品不存在或已下架"; break;
                case 19: errMsg = "购买者角色不存在，请检查角色信息"; break;
                case 20: errMsg = "账号密码错误，请重新登录"; break;
            }
            Response.Write("<script>alert('" + errMsg + "');history.back();</script>");
        }
    }

    private string GetHiddenValue(string controlId)
    {
        HtmlInputHidden control = (HtmlInputHidden)FindControl(controlId);
        return control != null ? control.Value.Trim() : "";
    }

    private long GetHiddenValueAsLong(string controlId)
    {
        string value = GetHiddenValue(controlId);
        long result = 0;
        long.TryParse(value, out result);
        return result;
    }

    private int GetHiddenValueAsInt(string controlId, int defaultValue)
    {
        string value = GetHiddenValue(controlId);
        int result = defaultValue;
        int.TryParse(value, out result);
        return result;
    }

    private string GetReceiverName()
    {
        HtmlInputText txtReceiver = (HtmlInputText)FindControl("txtReceiver");
        return txtReceiver != null ? txtReceiver.Value.Trim() : "";
    }

    private string GetLastOrderNo(string account)
    {
        string orderNo = "";
        string connStr = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        using (SqlConnection conn = new SqlConnection(connStr))
        {
            try
            {
                conn.Open();
                using (SqlCommand cmd = new SqlCommand("SELECT MAX(order_no) FROM [order] WHERE account = @account", conn))
                {
                    cmd.Parameters.Add("@account", System.Data.SqlDbType.NVarChar, 50).Value = account;
                    object result = cmd.ExecuteScalar();
                    if (result != DBNull.Value)
                    {
                        orderNo = result.ToString();
                    }
                }
            }
            catch (Exception ex)
            {
                WriteLog("db_error.log", "[" + DateTime.Now.ToString() + "] 获取订单号失败：" + ex.Message + "\r\n");
            }
        }
        return orderNo;
    }

    private static void WriteLog(string fileName, string content)
    {
        try
        {
            string logPath = HttpContext.Current.Server.MapPath("~/logs/");
            if (!System.IO.Directory.Exists(logPath))
            {
                System.IO.Directory.CreateDirectory(logPath);
            }
            System.IO.File.AppendAllText(logPath + fileName, content);
        }
        catch { }
    }
}