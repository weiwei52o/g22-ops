<%@ Page Language="C#" AutoEventWireup="true" CodeFile="PaymentConfirm.aspx.cs" Inherits="shop_PaymentConfirm" %>

<!DOCTYPE html>

<html xmlns="http://www.w3.org/1999/xhtml">
	<head runat="server">
		<meta http-equiv="X-UA-Compatible" content="IE=edge,Chrome=1" />
		<meta http-equiv="Content-Type" content="text/html; charset=utf-8"/>
		<title>购买确认</title>
		<link href="../css/shop.css" rel="stylesheet" />
		<style type="text/css">
			/* 自定义确认对话框样式 */
			.confirm-mask {
				position: fixed;
				top: 0;
				left: 0;
				width: 100%;
				height: 100%;
				background: #000;
				opacity: 0.5;
				z-index: 9998;
				display: none;
			}
			.confirm-dialog {
				position: fixed;
				top: 50%;
				left: 50%;
				width: 400px;
				margin-left: -200px;
				margin-top: -150px;
				background: #fff;
				border: 2px solid #d9b36c;
				border-radius: 5px;
				z-index: 9999;
				display: none;
			}
			.confirm-title {
				padding: 15px;
				background: #8b4513;
				color: white;
				font-size: 16px;
				font-weight: bold;
			}
			.confirm-content {
				padding: 30px 20px;
				text-align: center;
				font-size: 14px;
				color: #333;
			}
			.confirm-buttons {
				padding: 10px 20px 20px;
				text-align: center;
			}
			.confirm-btn {
				margin: 0 10px;
				padding: 6px 20px;
				border: none;
				cursor: pointer;
				font-size: 14px;
			}
		</style>
	</head>
	<body>
		<!-- 自定义确认对话框 -->
		<div class="confirm-mask" id="confirmMask"></div>
		<div class="confirm-dialog" id="confirmDialog">
			<div class="confirm-title">确认购买</div>
			<div class="confirm-content">
				确定要购买该商品吗？提交后请等待处理结果，请勿重复操作。
			</div>
			<div class="confirm-buttons">
				<button class="confirm-btn btn-yellow" id="confirmYes">确定</button>
				<button class="confirm-btn btn-gray" id="confirmNo">取消</button>
			</div>
		</div>

		<div class="wraper" >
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
				<div class="s-rightBox">
					<!-- 赠送，购买明细 -->
					<div class="s-Detail s-yellowRimInset">
						<div class="s-tit text-white bg-brown">
							<h2 class="tac">兑换明细</h2>
							<a class="s-back" href="###" onclick="history.back(); return false;">返回</a>
						</div>
						<div class="s-DetailBox s-buyBox">
							<div class="s-mass">
							   <img class="s-smallImg" src="#" id="pimg" runat="server"/>
							   <div class="s-tit">
								   <span class="text-gray" id="pname" runat="server">...</span>
								   
									<p class="text-yellow">
										<span>购买</span>
										<span id="count" runat="server">0</span>
										<span>份</span>
									</p>
									<p class="text-yellow"></p>
									
								</div>
							</div>
							<div class="s-present text-gray">
								<h2 style="position:absolute; left:0px;top:65px;" class="text-yellow">功能介绍：</h2>
								<div style="position:absolute; left:0px;top:90px;" class="s-state s-yellowRimInset">
									<p class="text-gray" id="pdetail" runat="server">...</p>
								</div>
							</div>
							<div class="s-price">
									<p class="s-Quantity">
										<dd>
											<form method="post" action="buy1.aspx" id="buyForm">
												<input type="hidden" value="0" id="psaleCode" runat="server"  />
												<input type="hidden" value="0" id="buycount" runat="server"  />
												<input type="hidden" value="0" id="btype" runat="server"  />
												<input type="hidden" value="" id="receiver" runat="server"  />
												<input type="hidden" value="0" id="tempkey" runat="server"  />
												<!-- 修改后代码 -->
												<input class="s-buyBtn s-btn btn-blue text-blue" type="button" value="确 认"
												       onclick="showConfirmDialog(this)"/>
											</form>
										</dd>
									</p>
							</div>
							<div class="s-PayMass">
								<p class="text-gray">总支付金额&nbsp;&nbsp;&nbsp;：<span id="totalprice" runat="server">0</span></p>
							</div>
						</div>
					</div>
				</div>
			</div>
			<div class="s-bottom1">
				<div class="s-points s-tCity s-rim">
					<a class="s-break" href="#" id="hotUrl1" runat="server" onclick="location.reload(); return false;">刷新</a>
					<p class="s-num text-white" id="points" runat="server">0</p>
					<label class="s-ico" title="点券:">ico</label>
				</div>
				<div class="s-points s-seal s-rim">
					<a class="s-break" href="#" id="hotUrl2" runat="server" onclick="location.reload(); return false;">刷新</a>
					<p class="s-num text-white" id="credits" runat="server">1</p>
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

		<script type="text/javascript">
			// 获取对话框元素
			var confirmMask = document.getElementById('confirmMask');
			var confirmDialog = document.getElementById('confirmDialog');
			var confirmYes = document.getElementById('confirmYes');
			var confirmNo = document.getElementById('confirmNo');
			var buyForm = document.getElementById('buyForm');
			var submitBtn = null;

			// 显示确认对话框
			function showConfirmDialog(btn) {
				submitBtn = btn;
				confirmMask.style.display = 'block';
				confirmDialog.style.display = 'block';
			}

			// 隐藏确认对话框
			function hideConfirmDialog() {
				confirmMask.style.display = 'none';
				confirmDialog.style.display = 'none';
				submitBtn = null;
			}

			// 确认购买
			confirmYes.onclick = function() {
				if (submitBtn) {
					// 禁用按钮并显示提示
					submitBtn.disabled = true;
					submitBtn.value = '处理中...';
					submitBtn.style.backgroundColor = '#ccc';
					// 提交表单
					buyForm.submit();
				}
				hideConfirmDialog();
			};

			// 取消购买
			confirmNo.onclick = function() {
				hideConfirmDialog();
			};

			// 点击遮罩层关闭对话框
			confirmMask.onclick = function() {
				hideConfirmDialog();
			};
		</script>
	</body>
</html>