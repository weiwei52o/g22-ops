<%@ Page Language="C#" AutoEventWireup="true" CodeFile="ProductDetail.aspx.cs" Inherits="shop_ProductDetail" %>

<!DOCTYPE html>
<html xmlns="http://www.w3.org/1999/xhtml">
<head runat="server">
    <meta http-equiv="X-UA-Compatible" content="IE=edge,Chrome=1" />
    <meta http-equiv="Content-Type" content="text/html; charset=utf-8"/>
    <title>商品详细</title>
    <link href="../css/shop.css" rel="stylesheet" />
    <style type="text/css">
        /* 统一购买数量选择器样式到CSS */
        .buycount-select {
            cursor: pointer;
            color: #b27000;
            font-weight: bold;
            font-size: 15px;
            width: 50px;
            height: 25px;
            line-height: 25px;
            text-align: center;
            border: 1px solid #b27000;
        }
        .buycount-option {
            color: #b27000;
            font-weight: bold;
            font-size: 14px;
            width: 40px;
            height: 20px;
            text-align: center;
            border: 1px solid #b27000;
        }
    </style>
</head>
<body>
    <div class="wraper">
        <div class="s-top">
            <div class="s-logo"></div>
            <div class="s-btnBox">
                <a class="s-btn btn-gray btn-yellow" href="#" id="charname" runat="server">未选择</a>
            </div>
        </div>
        <div class="s-main commodity">
            <!-- 左侧导航（规范缩进） -->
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
                <div class="s-Detail s-yellowRimInset" id="detailBox" runat="server">
                    <div class="s-tit text-white bg-brown">
                        <h2 class="tac">兑换明细</h2>
                        <a class="s-back" href="###" onclick="history.back(); return false;">返回</a>
                    </div>
                    <div class="s-DetailBox s-buyBox">
                        <div class="s-mass">
                            <img class="s-smallImg" src="#" id="pimg" runat="server"/>
                            <div class="s-tit">
                                <b class="text-gray" id="pname" runat="server">...</b>
                                <br/>
                                <b class="text-gray" id="pstock" runat="server">购买限制：无限制</b>
                                <br/>
                                <b class="text-gray" id="psdate" runat="server">购买开始时间：无期限</b>
                                <br/>
                                <b class="text-gray" id="pedate" runat="server">购买结束时间：无期限</b>
                            </div>
                            <b class="text-gray s-unitPrice" id="pprice" runat="server">0</b>
                            <div class="s-price">
                                <div class="s-Quantity">
                                    <span>兑换数量</span>
                                    <form method="post" runat="server">
                                        <input type="hidden" value="0" id="psaleCode" runat="server"/>
                                        <input type="hidden" value="1" id="btype" runat="server" />
                                        <input type="hidden" value="" id="tempkey" runat="server" />
                                        <p class="buycount" id="buycounthtml" runat="server">
                                            
                                            
                                            <select class="buycount-select" name="buycount">
                                                <option class="buycount-option" value="1">1</option>
                                                <option class="buycount-option" value="2">2</option>
                                                <option class="buycount-option" value="3">3</option>
                                                <option class="buycount-option" value="4">4</option>
                                                <option class="buycount-option" value="5">5</option>
                                            </select>
                                            <span>份</span>
                                            <input type="button" class="s-buyBtn s-btn btn-blue text-blue" 
                                                   value="购买" onserverclick="forbuyitem" runat="server"/>
                                            <input type="button" class="s-handselBtn s-btn btn-green text-green" 
                                                   value="赠送" onserverclick="forgiveitem" runat="server"/>
                                        </p>
                                        <p class="bc-recv">
                                            <label>赠送接收者</label>
                                            <input type="text" id="txtReceiver" runat="server" placeholder="填角色名；只购买可留空" />
                                        </p>
                                    </form>
                                </div>
                            </div>
                        </div>
                        <!-- 购买介绍（修复布局） -->
                        <div class="s-present text-gray">
                            <h2 class="text-yellow">功能介绍：</h2>
                            <div class="s-state s-yellowRimInset">
                                <span id="pdetail" runat="server">...</span>
                            </div>
                        </div>
                        <!-- 同类推荐 -->
                        <div class="s-present text-gray" id="relBox" runat="server" visible="false" style="margin-top:14px;">
                            <h2 class="text-yellow">同类推荐：</h2>
                            <div class="s-state s-yellowRimInset" id="relState" runat="server" style="height:auto;overflow:visible;">
                                <div id="relList" runat="server" style="padding:6px 4px;"></div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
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
            <div id="qrcodeModal" style="display:none;position:fixed;top:0;left:0;width:100%;height:100%;background:rgba(0,0,0,0.7);z-index:1000;justify-content:center;align-items:center" 
                 onclick="if(event.target===this)this.style.display='none'">
                <div style="background:white;padding:20px;border-radius:8px;text-align:center">
                    <img src="../images/sponsor_qrcode.png" style="width:200px;height:200px;margin-bottom:10px" alt="微信二维码" />
                    <p>请使用微信扫描二维码联系我们</p>
                    <button onclick="document.getElementById('qrcodeModal').style.display='none'" 
                            style="margin-top:10px;padding:5px 15px;background:#f0c040;border:none;border-radius:4px;cursor:pointer">关闭</button>
                </div>
            </div>
        </div>
        <p class="s-tips1 text-gray">适度游戏 理性消费</p>
    </div>
</body>
</html>