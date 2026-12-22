<%@ Page Language="C#" AutoEventWireup="true" CodeFile="err.aspx.cs" Inherits="err" %>

<!DOCTYPE html>

<html xmlns="http://www.w3.org/1999/xhtml">
<head runat="server">
	<meta http-equiv="X-UA-Compatible" content="IE=edge,Chrome=1" />
	<meta http-equiv="Content-Type" content="text/html; charset=utf-8"/>
    <title>错误</title>
    <link href="css/shop.css" rel="stylesheet" />
</head>
<body>
    <div><%= Session["LogError"] ?? "" %></div>
    <div class="wraper">
		<div class="s-top">
			<div class="s-logo"></div>
			<!-- 商店切换 -->
			<div class="s-btnBox">
				
				
				<a class="s-btn btn-gray btn-yellow" href="#" id="charname" runat="server">未选择</a>
			</div>
		</div>
		<div class="s-main commodity">
			<!-- 左侧导航 -->
			<div class="s-leftBox">
				<a class="s-btn btn-yellow" href="shop/ProductHot.aspx?key=<%= Server.HtmlEncode(Request["key"] ?? "") %>&page=1">热卖商品</a>
				<a class="s-btn btn-gray" href="shop/ProductService.aspx?key=<%= Server.HtmlEncode(Request["key"] ?? "") %>&page=1">限购商品</a>
				<a class="s-btn btn-gray" href="shop/ProductService1.aspx?key=<%= Server.HtmlEncode(Request["key"] ?? "") %>&page=1">高级服务</a>
				<a class="s-btn btn-gray" href="shop/ProductCharacter.aspx?key=<%= Server.HtmlEncode(Request["key"] ?? "") %>&page=1">角色卡片</a>
				<a class="s-btn btn-gray" href="shop/ProductPet.aspx?key=<%= Server.HtmlEncode(Request["key"] ?? "") %>&page=1">宠物卡片</a>
				<a class="s-btn btn-gray" href="shop/ProductItem3.aspx?key=<%= Server.HtmlEncode(Request["key"] ?? "") %>&page=1">手帕商城</a>
				<a class="s-btn btn-gray" href="shop/ProductItem4.aspx?key=<%= Server.HtmlEncode(Request["key"] ?? "") %>&page=1">服装商城</a>
				<a class="s-btn btn-gray" href="shop/ProductItem.aspx?key=<%= Server.HtmlEncode(Request["key"] ?? "") %>&page=1">道具商城</a>
				<a class="s-btn btn-gray" href="shop/ProductCP.aspx?key=<%= Server.HtmlEncode(Request["key"] ?? "") %>&page=1">积分商城</a>
				<a class="s-btn btn-gray" href="shop/Showcase.aspx?key=<%= Server.HtmlEncode(Request["key"] ?? "") %>&page=1">展示专区</a>
				<a class="s-btn btn-gray" href="shop/MyOrders.aspx?key=<%= Server.HtmlEncode(Request["key"] ?? "") %>&page=1">我的订单</a>
				<a class="s-btn btn-charge" href="recharge/Recharge.aspx">点券充值</a>
			</div>
			<!-- 右侧内容 -->
			<div class="s-rightBox">
				<div class="s-tit text-white bg-brown"><h2 class="tac" id="divGroupName"></h2></div>
				<div class="s-listBox" id="shoplist" runat="server">
				</div>
			</div>
			<div class="s-page" id="pagedh" runat="server"></div>
		</div>
		<div class="s-bottom">
			<div class="s-points s-tCity s-rim">
				<a class="s-break" href="#" id="hotUrl1" runat="server" onclick="location.reload(); return false;">刷新</a>
				<p class="s-num text-white" href="#" runat="server" id="points">0</p>
				<label class="s-ico" title="点券:">ico</label>
			</div>
			<div class="s-points s-seal s-rim">
				<a class="s-break" href="#" id="hotUrl2" runat="server" onclick="location.reload(); return false;">刷新</a>
				<p class="s-num text-white" href="#" runat="server" id="credits">1</p>
				<label class="s-ico" title="积分:">ico</label>
			</div>
			<a class="s-btn btn-gray s-recharge" id="Charge" href="javascript:void(0);" onclick="document.getElementById('qrcodeModal').style.display='flex'" runat="server">联系我们</a>
			
			<!-- 二维码弹窗 -->
			<div id="qrcodeModal" style="display:none;position:fixed;top:0;left:0;width:100%;height:100%;background:rgba(0,0,0,0.7);z-index:1000;justify-content:center;align-items:center" onclick="if(event.target===this)this.style.display='none'">
				<div style="background:white;padding:20px;border-radius:8px;text-align:center">
					<img src="images/sponsor_qrcode.png" style="width:200px;height:200px;margin-bottom:10px" alt="微信二维码" />
					<p>请使用微信扫描二维码联系我们</p>
					<button onclick="document.getElementById('qrcodeModal').style.display='none'" style="margin-top:10px;padding:5px 15px;background:#f0c040;border:none;border-radius:4px;cursor:pointer">关闭</button>
				</div>
			</div>
		</div>
		<div class="e-message-box" id="layer3">
			<div class="m-layer">
				<p class="s-word s-yellowRimInset s-yellowRim text-red" id="errmsg" runat="server"></p>
			<p style="font-size:12px;line-height:1.9;color:#8A7355;margin-top:14px;">若反复出现，请关闭本窗口，从启动器重新打开商城。</p>
			<div style="margin-top:14px;"><a href="javascript:void(0)" onclick="if(history.length>1){history.back();}else{location.href='Login.aspx';}" style="display:inline-block;padding:9px 30px;border-radius:6px;background:#f0c040;color:#5a4320;font-weight:bold;text-decoration:none;font-size:14px;">返回商城</a></div>
			</div>
		</div>
		<p class="s-tips text-gray">适度游戏 理性消费</p>
	</div>
</body>
</html>
