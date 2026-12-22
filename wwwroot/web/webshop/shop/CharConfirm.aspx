<%@ Page Language="C#" AutoEventWireup="true" CodeFile="CharConfirm.aspx.cs" Inherits="CharConfirm" %>

<!DOCTYPE html>

<html xmlns="http://www.w3.org/1999/xhtml">
<head runat="server">
<meta http-equiv="X-UA-Compatible" content="IE=edge,Chrome=1" />
<meta http-equiv="Content-Type" content="text/html; charset=utf-8"/>
    <title>绑定角色</title>
    <link href="../css/shop.css" rel="stylesheet" />
</head>
<body>
<form id="form1" runat="server" style="display:none"><asp:HiddenField ID="tpkey" runat="server" /></form>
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
			<div class="s-leftBox1">
				<a class="s-btn btn-yellow" href="#" id="hotUrl" runat="server">热卖商品</a>
				<a class="s-btn btn-gray" href="#" id="charcardUrl" runat="server">角色卡片</a>
				<a class="s-btn btn-gray" href="#" id="petcardUrl" runat="server">宠物卡片</a>
				<a class="s-btn btn-gray" href="#" id="itemshopUrl3" runat="server">手帕商城</a>
	<a class="s-btn btn-gray" href="#" id="itemshopUrl4" runat="server">服装商城</a>
	<a class="s-btn btn-gray" href="#" id="itemshopUrl" runat="server">道具商城</a>
				<a class="s-btn btn-gray" href="#" id="creditshopUrl" runat="server">积分商城</a>
    <a class="s-btn btn-gray" href="javascript:location='Showcase.aspx'+location.search">展示专区</a>
				<a class="s-btn btn-gray" href="javascript:location='MyOrders.aspx'+location.search">我的订单</a>
    <a class="s-btn btn-charge" href="../recharge/Recharge.aspx">点券充值</a>
			</div>
    <div style="display:none">
        <a class="s-btn btn-gray" href="#" id="serviceUrl" runat="server">限购商品</a>
        <a class="s-btn btn-gray" href="#" id="highServiceUrl" runat="server">高级服务</a>
    </div>
			<dd class ="bd_detail" style="position:absolute;left:250px; top:150px; text-align:center; color:#f6820e;">
				<p style="text-align:center;font-size:24px;">
					绑定的角色是
					<span id="bdcname" runat="server" style="color:#ff0000;">...</span>
					是否确定？
				</p>
			</dd>
		</div>
		<div class="s-bottom1">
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
		<p class="s-tips1 text-gray">适度游戏 理性消费</p>
	</div>
</body>
</html>
