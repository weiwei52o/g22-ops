<%@ Page Language="C#" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="System.Configuration" %>
<%@ Import Namespace="System.Web" %>
<script runat="server">
    protected string K = "";
    protected void Page_Load(object sender, EventArgs e)
    {
        string key = Request["key"];
        if (Session["UserInfo"] == null || string.IsNullOrEmpty(key))
        {
            Session["ErrMsg"] = "信息无效，请关闭页面重新打开.";
            Response.Redirect("../err.aspx");
            return;
        }
        UserInfo user = (UserInfo)Session["UserInfo"];
        if (user.key != key)
        {
            Session["LoginMsg"] = "用户信息过期，请重新登录.";
            Response.Redirect("../Login.aspx?key=" + key);
            return;
        }
        K = Server.HtmlEncode(key);
        charname.InnerText = string.IsNullOrEmpty(user.selectcharname) ? "未选择" : user.selectcharname;
        charname.HRef = "../selectuser.aspx?key=" + key;
        points.InnerText = user.points.ToString();
        credits.InnerText = user.credits.ToString();

        string conn = ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        System.Text.StringBuilder sb = new System.Text.StringBuilder();
        int n = 0;
        using (SqlConnection c = new SqlConnection(conn))
        {
            c.Open();
            using (SqlCommand cmd = new SqlCommand(
                "SELECT salecode, name, img, isCP, price FROM dbo.Product " +
                "WHERE price >= 100000000 ORDER BY type, salecode", c))
            {
                using (SqlDataReader r = cmd.ExecuteReader())
                {
                    while (r.Read())
                    {
                        n++;
                        string name = HttpUtility.HtmlEncode(r.IsDBNull(1) ? "" : r.GetString(1));
                        string img = HttpUtility.HtmlEncode(r.IsDBNull(2) ? "zz_noicon.png" : r.GetString(2));
                        sb.Append("<div class=\"g2-card\">");
                        sb.Append("<div class=\"g2-thumb\"><img src=\"../images/itemimg/").Append(img).Append("\" alt=\"\" /></div>");
                        sb.Append("<div class=\"g2-name\" title=\"").Append(name).Append("\">").Append(name).Append("</div>");
                        sb.Append("<div class=\"g2-foot\">暂不出售</div>");
                        sb.Append("</div>");
                    }
                }
            }
        }
        if (n == 0)
            sb.Append("<div class=\"g2-empty\">暂无展示商品</div>");
        showcaseList.InnerHtml = sb.ToString();
        showcaseCount.Text = n.ToString();
    }
</script>

<!DOCTYPE html>

<html>
<head runat="server">
    <meta http-equiv="X-UA-Compatible" content="IE=edge,Chrome=1" />
    <meta http-equiv="Content-Type" content="text/html; charset=utf-8"/>
    <meta http-equiv="Cache-Control" content="no-store" />
    <title>展示专区</title>
    <link href="../css/shop.css?v=20261204d" rel="stylesheet" />
    <style type="text/css">
        .g2-panel { background:transparent; padding:0; }

        /* 标题 */
        .g2-head { background:#FDFBF5; border:1px solid #F0E4CF; border-radius:11px; padding:12px 16px;
                    box-shadow:0 1px 2px rgba(140,105,45,.05); }
        .g2-head h2 { display:inline-block; font-size:16px; line-height:20px; font-weight:bold; color:#7A4B14;
                      border-left:4px solid #F0B429; padding-left:11px; margin:0; }
        .g2-count { display:inline-block; margin-left:10px; font-size:12px; color:#A8927A; }
        .g2-count b { color:#A8681A; font-weight:bold; }

        /* 说明条 */
        .g2-note { margin:12px 0 16px; padding:10px 14px; font-size:12px; line-height:1.9; color:#8A7355;
                   background:#FBF4E4; border:1px solid #F1E4C8; border-left:3px solid #E0BE7C; border-radius:8px; }
        .g2-note b { color:#A8681A; }

        /* 卡片栅格 */
        .g2-grid { font-size:0; letter-spacing:0; }
        .g2-card { display:inline-block; vertical-align:top; width:23.4%; margin:0 .5% 12px .5%;
                   box-sizing:border-box; background:#FDFBF5; border:1px solid #F2E6D0; border-radius:12px;
                   overflow:hidden; text-align:center; font-size:12px;
                   box-shadow:0 1px 2px rgba(140,105,45,.05); }
        .g2-card:hover { border-color:#E6D3AC; box-shadow:0 6px 14px rgba(150,110,40,.12); }
        .g2-thumb { height:90px; padding-top:10px; box-sizing:border-box; }
        .g2-thumb img { display:block; margin:0 auto; width:auto !important; height:auto !important;
                        max-width:72px !important; max-height:72px !important; border:0; }
        .g2-name { height:34px; line-height:17px; padding:0 10px; color:#4A3B2A; font-size:12px;
                   overflow:hidden; word-break:break-all;
                   display:-webkit-box; -webkit-box-orient:vertical; -webkit-line-clamp:2; }
        .g2-foot { height:28px; line-height:28px; margin-top:8px; font-size:11px; letter-spacing:1px; color:#A8681A;
                   background:linear-gradient(180deg,#F8F0DE,#F2E5C9); border-top:1px solid #F0E4CF; }
        .g2-empty { padding:70px 0; text-align:center; font-size:12px; color:#B6A488; letter-spacing:1px; }

        @media (max-width: 880px) {
            .g2-card { width:31.6%; }
            .g2-thumb { height:88px; }
            .g2-thumb img { max-width:64px !important; max-height:64px !important; }
        }
        @media (max-width: 640px) {
            .g2-card { width:48%; }
        }
    </style>
</head>
<body>
<form id="form1" runat="server">
    <div class="wraper">
        <div class="s-top">
            <div class="s-logo"></div>
            <div class="s-btnBox">
                <a class="s-btn btn-gray" href="../selectuser.aspx" id="charname" runat="server">未选择</a>
                <div style="float:left;margin:6px 0 0 8px;"><form method="get" action="Search.aspx" style="margin:0;"><input type="hidden" name="key" value='<%= Server.HtmlEncode(Request["key"] ?? "") %>' /><input type="text" name="q" placeholder="搜商品" style="width:104px;height:24px;line-height:24px;padding:0 6px;border:2px solid #b27000;border-radius:4px;font-size:13px;vertical-align:middle;" /><button type="submit" style="height:28px;width:48px;margin-left:6px;border:0;border-radius:4px;background:#ffde03;color:#a04f00;font-weight:bold;font-size:13px;cursor:pointer;vertical-align:middle;">搜索</button></form></div>
            </div>
        </div>

        <div class="s-main commodity">
            <div class="s-leftBox">
                <a class="s-btn btn-gray" href="ProductHot.aspx?key=<%= K %>&page=1">热卖商品</a>
<a class="s-btn btn-gray" href="ProductService.aspx?key=<%= K %>&page=1">限购商品</a>
<a class="s-btn btn-gray" href="ProductService1.aspx?key=<%= K %>&page=1">高级服务</a>
                <a class="s-btn btn-gray" href="ProductCharacter.aspx?key=<%= K %>&page=1">角色卡片</a>
                <a class="s-btn btn-gray" href="ProductPet.aspx?key=<%= K %>&page=1">宠物卡片</a>
                <a class="s-btn btn-gray" href="ProductItem3.aspx?key=<%= K %>&page=1">手帕商城</a>
                <a class="s-btn btn-gray" href="ProductItem4.aspx?key=<%= K %>&page=1">服装商城</a>
                <a class="s-btn btn-gray" href="ProductItem.aspx?key=<%= K %>&page=1">道具商城</a>
                <a class="s-btn btn-gray" href="ProductCP.aspx?key=<%= K %>&page=1">积分商城</a>
                <a class="s-btn btn-yellow" href="Showcase.aspx?key=<%= K %>&page=1">展示专区</a>
                <a class="s-btn btn-gray" href="MyOrders.aspx?key=<%= K %>&page=1">我的订单</a>
    <a class="s-btn btn-charge" href="../recharge/Recharge.aspx">点券充值</a>
            </div>

            <div class="s-rightBox">
                <div class="g2-panel">
                    <div class="g2-head">
                        <h2>展示专区</h2>
                        <span class="g2-count">共 <b><asp:Literal ID="showcaseCount" runat="server" /></b> 件展品</span>
                    </div>
                    <div class="g2-note">
                        这里陈列的是<b>活动、纪念与自选类展示品</b>，为了公平平衡，<b>暂不开放购买</b>。<br/>
                        看到喜欢的可以记下名字，活动开放时会在商城上架；需要单独获取请联系 GM。
                    </div>
                    <div class="g2-grid" id="showcaseList" runat="server"></div>
                </div>
            </div>
        </div>

        <div class="s-bottom">
            <div class="s-points s-tCity s-rim">
                <a class="s-break" href="Showcase.aspx?key=<%= K %>&page=1">刷新</a>
                <p class="s-num text-white" id="points" runat="server">0</p>
                <p class="s-lab text-white">点券</p>
            </div>
            <div class="s-points s-tIntegral s-rim">
                <a class="s-break" href="Showcase.aspx?key=<%= K %>&page=1">刷新</a>
                <p class="s-num text-white" id="credits" runat="server">0</p>
                <p class="s-lab text-white">积分</p>
            </div>
        </div>
    </div>
</form>
</body>
</html>
