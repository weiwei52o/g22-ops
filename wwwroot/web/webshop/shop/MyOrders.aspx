<%@ Page Language="C#" AutoEventWireup="true" CodeFile="MyOrders.aspx.cs" Inherits="shop_MyOrders" %>

<!DOCTYPE html>

<html>
<head runat="server">
    <meta http-equiv="X-UA-Compatible" content="IE=edge,Chrome=1" />
    <meta http-equiv="Content-Type" content="text/html; charset=utf-8"/>
    <title>我的订单</title>
    <link href="../css/shop.css" rel="stylesheet" />
    <style type="text/css">
        .m-box { padding: 10px 12px; height: 430px; overflow-y: auto; }
        .m-table { width: 100%; border-collapse: collapse; background: #fff8ea; }
        .m-table th { background: #a8632a; color: #fff; font-weight: normal; padding: 8px 6px; text-align: center; }
        .m-table td { padding: 8px 6px; border-bottom: 1px solid #eddfc7; color: #5b3a1a; text-align: center; }
        .m-table td.name { text-align: left; }
        .m-ok { color: #1a7d1a; }
        .m-wait { color: #c07000; }
        .m-fail { color: #b03030; }
        .m-empty { padding: 60px 0; text-align: center; color: #8b6a45; }
        .m-tip { padding: 8px 4px 0; color: #8b6a45; }
        .m-pager { padding: 10px 4px; text-align: right; }
        .m-pager a, .m-pager span { display: inline-block; padding: 3px 9px; margin-left: 4px; background: #f3e3c8; color: #7a4a16; border-radius: 3px; }
        .m-pager span.on { background: #ffde03; color: #a04f00; }
    </style>
</head>
<body>
    <div class="wraper">
        <div class="s-top">
            <div class="s-logo"></div>
            <div class="s-btnBox">
                <a class="s-btn btn-gray btn-yellow" href="../selectuser.aspx" id="charname" runat="server">未选择</a>
                <div style="float:left;margin:6px 0 0 8px;"><form method="get" action="Search.aspx" style="margin:0;"><input type="hidden" name="key" value='<%= Server.HtmlEncode(Request["key"] ?? "") %>' /><input type="text" name="q" placeholder="搜商品" style="width:104px;height:24px;line-height:24px;padding:0 6px;border:2px solid #b27000;border-radius:4px;font-size:13px;vertical-align:middle;" /><button type="submit" style="height:28px;width:48px;margin-left:6px;border:0;border-radius:4px;background:#ffde03;color:#a04f00;font-weight:bold;font-size:13px;cursor:pointer;vertical-align:middle;">搜索</button></form></div>
            </div>
        </div>

        <div class="s-main commodity">
            <div class="s-leftBox" style="position:relative;z-index:3;">
                <a class="s-btn btn-gray" href="ProductHot.aspx?key=<%= K %>&page=1">热卖商品</a>
                <a class="s-btn btn-gray" href="ProductCharacter.aspx?key=<%= K %>&page=1">角色卡片</a>
                <a class="s-btn btn-gray" href="ProductPet.aspx?key=<%= K %>&page=1">宠物卡片</a>
                <a class="s-btn btn-gray" href="ProductItem3.aspx?key=<%= K %>&page=1">手帕商城</a>
                <a class="s-btn btn-gray" href="ProductItem4.aspx?key=<%= K %>&page=1">服装商城</a>
                <a class="s-btn btn-gray" href="ProductItem.aspx?key=<%= K %>&page=1">道具商城</a>
                <a class="s-btn btn-gray" href="ProductCP.aspx?key=<%= K %>&page=1">积分商城</a>
                <a class="s-btn btn-gray" href="Showcase.aspx?key=<%= K %>&page=1">展示专区</a>
                <a class="s-btn btn-yellow" href="MyOrders.aspx?key=<%= K %>&page=1">我的订单</a>
    <a class="s-btn btn-charge" href="../recharge/Recharge.aspx">点券充值</a>
            </div>

            <div class="s-rightBox">
                <div class="s-tit text-white bg-brown"><h2 class="tac">我的订单</h2></div>
                <div class="m-box">
                    <div id="orderlist" runat="server"></div>
                    <div class="m-tip">订单在付款后 1 分钟内自动发货；若显示“已完成”但道具未到账，请带上订单号联系 GM。</div>
                </div>
            </div>

            <div class="s-page" id="pagedh" runat="server"></div>
        </div>

        <div class="s-bottom">
            <div class="s-points s-tCity s-rim">
                <a class="s-break" href="MyOrders.aspx?key=<%= K %>&page=1">刷新</a>
                <p class="s-num text-white" id="points" runat="server">0</p>
                <label class="s-ico" title="点券:">ico</label>
            </div>
            <div class="s-points s-seal s-rim">
                <a class="s-break" href="MyOrders.aspx?key=<%= K %>&page=1">刷新</a>
                <p class="s-num text-white" id="credits" runat="server">0</p>
                <label class="s-ico" title="积分:">ico</label>
            </div>
        </div>
    </div>
</body>
</html>
