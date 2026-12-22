<%@ Page Language="C#" AutoEventWireup="true" CodeFile="Search.aspx.cs" Inherits="shop_Search" %>

<!DOCTYPE html>

<html xmlns="http://www.w3.org/1999/xhtml">
<head runat="server">
<meta http-equiv="X-UA-Compatible" content="IE=edge,Chrome=1" />
<meta http-equiv="Content-Type" content="text/html; charset=utf-8"/>
    <title>搜索商品</title>
    <link href="../css/shop.css" rel="stylesheet" />
    <style>
        .s-tabs{position:absolute; right:6px; top:0;}
        .s-tabs a{display:inline-block; margin-left:4px; padding:0 8px; border-radius:10px; background:#f3e6c8; color:#7a5a1e; font-size:11px; text-decoration:none; line-height:17px;}
        .s-tabs a.on{background:#ffde03; color:#a04f00; font-weight:bold;}
        .s-tabs span.s-hit{display:inline-block; margin-left:6px; color:#fff2c8; font-size:11px; line-height:17px;}
        .s-empty{padding:70px 0; text-align:center; color:#7a5a1e; font-size:15px; line-height:28px;}
    </style>
</head>
<body>
	<div class="wraper">
<div class="s-top">
    <div class="s-logo"></div>
    <!-- 商店切换 -->
    <div class="s-btnBox">
        <a class="s-btn btn-gray btn-yellow" href="#" id="charname" runat="server">未选择</a>
        <div class="s-search-box">
            <form method="get" action="Search.aspx">
                <input type="hidden" name="key" value="<%= K %>" />
                <input type="text" name="q" value="<%= Q %>" placeholder="搜商品" style="width:120px;height:24px;line-height:24px;padding:0 6px;border:2px solid #b27000;border-radius:4px;font-size:13px;vertical-align:middle;" />
                <button type="submit" style="height:28px;width:52px;margin-left:6px;border:0;border-radius:4px;background:#ffde03;color:#a04f00;font-weight:bold;font-size:13px;cursor:pointer;vertical-align:middle;">搜索</button>
            </form>
        </div>
    </div>
</div>

<div class="s-main commodity">
    <!-- 左侧导航 -->
    <div class="s-leftBox">
        <a class="s-btn btn-gray" href="ProductHot.aspx?key=<%= K %>&page=1">热卖商品</a>
        <a class="s-btn btn-gray" href="ProductCharacter.aspx?key=<%= K %>&page=1">角色卡片</a>
        <a class="s-btn btn-gray" href="ProductPet.aspx?key=<%= K %>&page=1">宠物卡片</a>
        <a class="s-btn btn-gray" href="ProductItem3.aspx?key=<%= K %>&page=1">手帕商城</a>
        <a class="s-btn btn-gray" href="ProductItem4.aspx?key=<%= K %>&page=1">服装商城</a>
        <a class="s-btn btn-gray" href="ProductItem.aspx?key=<%= K %>&page=1">道具商城</a>
        <a class="s-btn btn-gray" href="ProductCP.aspx?key=<%= K %>&page=1">积分商城</a>
        <a class="s-btn btn-gray" href="Showcase.aspx?key=<%= K %>&page=1">展示专区</a>
        <a class="s-btn btn-gray" href="MyOrders.aspx?key=<%= K %>&page=1">我的订单</a>
    <a class="s-btn btn-charge" href="../recharge/Recharge.aspx">点券充值</a>
    </div>

    <!-- 右侧内容 -->
    <div class="s-rightBox">
        <div class="s-tit text-white bg-brown" style="position:relative;">
            <h2 class="tac">搜索结果</h2>
            <div class="s-tabs" id="tabs" runat="server"></div>
        </div>
        <div class="s-listBox" id="shoplist" runat="server"></div>
    </div>
    <div class="s-page" id="pagedh" runat="server"></div>
</div>

<div class="s-bottom">
    <div class="s-points s-tCity s-rim">
        <a class="s-break" href="#" onclick="location.reload(); return false;">刷新</a>
        <p class="s-num text-white" id="points" runat="server">0</p>
        <label class="s-ico" title="点券:">ico</label>
    </div>
    <div class="s-points s-seal s-rim">
        <a class="s-break" href="#" onclick="location.reload(); return false;">刷新</a>
        <p class="s-num text-white" id="credits" runat="server">1</p>
        <label class="s-ico" title="积分:">ico</label>
    </div>
    <a class="s-btn btn-gray s-recharge" href="../recharge/Recharge.aspx" id="Charge" runat="server">充值</a>

    <div id="qrcodeModal" style="display:none;position:fixed;top:0;left:0;width:100%;height:100%;background:rgba(0,0,0,0.7);z-index:1000;justify-content:center;align-items:center" onclick="if(event.target===this)this.style.display='none'">
        <div style="background:white;padding:20px;border-radius:8px;text-align:center">
            <img src="../images/sponsor_qrcode.png" style="width:200px;height:200px;margin-bottom:10px" alt="联系我们" />
            <p>有问题请联系服主或群管理员</p>
            <button onclick="document.getElementById('qrcodeModal').style.display='none'" style="margin-top:10px;padding:5px 15px;background:#f0c040;border:none;border-radius:4px;cursor:pointer">关闭</button>
        </div>
    </div>
</div>
<p class="s-tips text-gray">适度游戏 理性消费</p>

</div>
</body>
</html>
