<%@ Page Language="C#" AutoEventWireup="true" CodeFile="ProductPet.aspx.cs" Inherits="shop_ProductPet" %>

<!DOCTYPE html>

<html xmlns="http://www.w3.org/1999/xhtml">
<head runat="server">
<meta http-equiv="X-UA-Compatible" content="IE=edge,Chrome=1" />
<meta http-equiv="Content-Type" content="text/html; charset=utf-8"/>
    <title>宠物卡片</title>
    <link href="../css/shop.css" rel="stylesheet" />
</head>
<body>
	<div class="wraper" >
<div class="s-top">
    <div class="s-logo"></div>
    <!-- 商店切换 -->
    <div class="s-btnBox">
        
        
        <a class="s-btn btn-gray btn-yellow" href="#" id="charname" runat="server">未选择</a>
                <div style="float:left;margin:6px 0 0 8px;"><form method="get" action="Search.aspx" style="margin:0;"><input type="hidden" name="key" value='<%= Server.HtmlEncode(Request["key"] ?? "") %>' /><input type="text" name="q" placeholder="搜商品" style="width:104px;height:24px;line-height:24px;padding:0 6px;border:2px solid #b27000;border-radius:4px;font-size:13px;vertical-align:middle;" /><button type="submit" style="height:28px;width:48px;margin-left:6px;border:0;border-radius:4px;background:#ffde03;color:#a04f00;font-weight:bold;font-size:13px;cursor:pointer;vertical-align:middle;">搜索</button></form></div>
    </div>
</div>

<div class="s-main commodity">
    <!-- 左侧导航 -->
    
<div class="s-leftBox">
	<a class="s-btn btn-gray" href="#" id="hotUrl" runat="server">热卖商品</a>
					<a class="s-btn btn-gray" href="ProductService.aspx?key=<%= Server.HtmlEncode(Request["key"] ?? "") %>&page=1">限购商品</a>
					<a class="s-btn btn-gray" href="ProductService1.aspx?key=<%= Server.HtmlEncode(Request["key"] ?? "") %>&page=1">高级服务</a>
	<a class="s-btn btn-gray" href="#" id="charcardUrl" runat="server">角色卡片</a>
	<a class="s-btn btn-yellow" href="#" id="petcardUrl" runat="server">宠物卡片</a>
	<a class="s-btn btn-gray" href="#" id="itemshopUrl3" runat="server">手帕商城</a>
	<a class="s-btn btn-gray" href="#" id="itemshopUrl4" runat="server">服装商城</a>
	<a class="s-btn btn-gray" href="#" id="itemshopUrl" runat="server">道具商城</a>
	<a class="s-btn btn-gray" href="#" id="creditshopUrl" runat="server">积分商城</a>
                    <a class="s-btn btn-gray" href="javascript:location='Showcase.aspx'+location.search">展示专区</a>
                    <a class="s-btn btn-gray" href="javascript:location='MyOrders.aspx'+location.search">我的订单</a>
    <a class="s-btn btn-charge" href="../recharge/Recharge.aspx">点券充值</a>
					
</div>
                
				<!-- 右侧内容 -->
				<div class="s-rightBox">
					<div class="s-tit text-white bg-brown"><h2 class="tac" id="divGroupName" runat="server">宠物卡片</h2></div>
					<div class="s-tabs">
						<a class="s-tab s-tab-on" id="tabPet" runat="server">宠物卡片</a>
						<a class="s-tab" id="tabWhistle" runat="server">召唤口哨</a>
					</div>
					<div class="s-listBox" id="shoplist" runat="server">
					</div>
				</div>
				<div class="s-page" id="pagedh" runat="server"></div>
</div>
			<div class="s-bottom">
			<div class="s-points s-tCity s-rim">
				<a class="s-break" href="#" id="petcardUrl1" runat="server" onclick="location.reload(); return false;">刷新</a>
				<p class="s-num text-white" href="#" runat="server" id="points">0</p>
				<label class="s-ico" title="点券:">ico</label>
			</div>
			<div class="s-points s-seal s-rim">
				<a class="s-break" href="#" id="petcardUrl2" runat="server" onclick="location.reload(); return false;">刷新</a>
				<p class="s-num text-white" href="#" runat="server" id="credits">1</p>
				<label class="s-ico" title="积分:">ico</label>
			</div>
			<a class="s-btn btn-gray s-recharge" href="../recharge/Recharge.aspx" id="Charge" runat="server">充值</a>
			
			<!-- 二维码弹窗 -->
			<div id="qrcodeModal" style="display:none;position:fixed;top:0;left:0;width:100%;height:100%;background:rgba(0,0,0,0.7);z-index:1000;justify-content:center;align-items:center" onclick="if(event.target===this)this.style.display='none'">
				<div style="background:white;padding:20px;border-radius:8px;text-align:center">
					<img src="../images/sponsor_qrcode.png" style="width:200px;height:200px;margin-bottom:10px" alt="微信二维码" />
					<p>请使用微信扫描二维码联系我们</p>
					<button onclick="document.getElementById('qrcodeModal').style.display='none'" style="margin-top:10px;padding:5px 15px;background:#f0c040;border:none;border-radius:4px;cursor:pointer">关闭</button>
				</div>
			</div>
			</div>
			<p class="s-tips text-gray">适度游戏 理性消费</p>

</div>
</body>
</html>
