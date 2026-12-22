<%@ Page Language="C#" AutoEventWireup="true" CodeFile="Recharge.aspx.cs" Inherits="Recharge" validateRequest="false" %>
<!DOCTYPE html>
<html>
<head>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<title>点券充值 - 幽幽服</title>
<style>
* { box-sizing: border-box; }
html,body { height:100%; }
body { margin:0; padding:0; background:#eef1f7; font-family:"Microsoft YaHei",Arial,sans-serif; color:#2b2f3a; overflow:hidden; }
.wrap { max-width:760px; margin:0 auto; height:100%; overflow-y:scroll; overflow-x:hidden; padding:16px 16px 60px; -ms-overflow-style:scrollbar; }
.head { display:flex; align-items:center; justify-content:space-between; margin-bottom:18px; }
.head h1 { font-size:20px; margin:0; letter-spacing:1px; }
.head .who { font-size:13px; color:#5b6272; }
.card { background:#fff; border:1px solid #dfe4ee; border-radius:10px; padding:16px; margin-bottom:12px; box-shadow:0 1px 2px rgba(30,40,80,.04); }
.card h2 { font-size:15px; margin:0 0 14px; padding-left:9px; border-left:3px solid #4a6fa5; }
.row { display:flex; gap:12px; flex-wrap:wrap; align-items:center; margin-bottom:12px; }
label { font-size:13px; color:#4a5162; min-width:74px; }
input[type=text],input[type=password],input[type=number],select { flex:1; min-width:180px; padding:9px 11px; border:1px solid #ccd3e0; border-radius:6px; font-size:14px; outline:none; background:#fbfcfe; }
input:focus,select:focus { border-color:#4a6fa5; background:#fff; }
button { padding:9px 20px; border:none; border-radius:6px; background:#4a6fa5; color:#fff; font-size:14px; cursor:pointer; }
button:hover { background:#3d5d8c; }
button.ghost { background:#fff; color:#4a6fa5; border:1px solid #a9bcd8; }
.msg { padding:10px 14px; border-radius:6px; font-size:13px; margin-bottom:14px; }
.msg.ok { background:#eaf6ec; border:1px solid #bfe3c6; color:#226b33; }
.msg.err { background:#fdecec; border:1px solid #f3c2c2; color:#a12f2f; }
.qrbox { text-align:center; padding:8px 0 4px; }
.qrbox img { width:230px; height:auto; border:1px solid #dfe4ee; border-radius:8px; background:#fff; }
.qrbox .none { width:230px; height:230px; margin:0 auto; border:1px dashed #b9c3d6; border-radius:8px; display:flex; align-items:center; justify-content:center; color:#8b93a5; font-size:13px; text-align:center; line-height:1.7; }
.tip { font-size:12px; color:#7b8396; line-height:1.9; }
.tip b { color:#a12f2f; }
table { width:100%; border-collapse:collapse; font-size:13px; }
th,td { text-align:left; padding:8px 6px; border-bottom:1px solid #eef1f7; }
th { color:#6b7285; font-weight:normal; font-size:12px; }
.st0 { color:#c07a12; } .st1 { color:#226b33; } .st2 { color:#a12f2f; }
.balance { font-size:26px; color:#4a6fa5; font-weight:bold; }
.balance small { font-size:13px; color:#7b8396; font-weight:normal; margin-left:6px; }
.back { display:inline-block; background:#4a6fa5; color:#fff !important; padding:8px 16px; border-radius:6px; text-decoration:none; font-size:14px; font-weight:bold; margin-right:14px; white-space:nowrap; }
.back:hover { background:#3d5d8c; }
.amts { margin:0 -5px; }
.amts button.amt { display:inline-block; width:31.3%; margin:0 1% 10px; vertical-align:top; padding:18px 8px;
  background:#f7f9fd; border:2px solid #dbe3f0; border-radius:10px; color:#2b2f3a; font-size:13px; line-height:1.6; }
.amts button.amt b { display:block; font-size:21px; color:#4a6fa5; margin-bottom:2px; }
.amts button.amt:hover { border-color:#4a6fa5; background:#eef3fb; }
.card h2[onclick] { user-select:none; }.foot { text-align:center; font-size:12px; color:#98a0b0; margin-top:8px; }
</style>
</head>
<body>
<div class="wrap">
  <div class="head">
    <% UserInfo _navUi = Session["UserInfo"] as UserInfo; string _navBack = (_navUi != null && !string.IsNullOrEmpty(_navUi.key)) ? "../shop/Showcase.aspx?key=" + HttpUtility.UrlEncode(_navUi.key) : ShopUrl; %>
    <div style="display:flex;align-items:center;"><a class="back" href="<%= _navBack %>">返回商城</a><h1>点券充值</h1></div>
    <div class="who"><%= WhoHtml %></div>
  </div>
  <%= MsgHtml %>
  <%= BodyHtml %>
  <div class="foot">付对金额后系统自动到账（几十秒内）；没匹配上的单子服主会人工补，点券立即生效，无需重启。</div>
</div>
</body>
</html>