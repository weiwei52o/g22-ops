<%@ Page Language="C#" AutoEventWireup="true" CodeFile="RechargeAdmin.aspx.cs" Inherits="RechargeAdmin" %>
<!DOCTYPE html>
<html>
<head>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />
<title>充值管理</title>
<style>
*{box-sizing:border-box}
body{margin:0;background:#f2f4f8;font-family:"Microsoft YaHei",Arial,sans-serif;color:#2b2f3a;font-size:14px}
.wrap{max-width:1080px;margin:0 auto;padding:22px 16px 60px}
h1{font-size:19px;margin:0 0 16px}
.card{background:#fff;border:1px solid #e1e6ef;border-radius:10px;padding:18px;margin-bottom:16px}
.card h2{font-size:15px;margin:0 0 12px;padding-left:9px;border-left:3px solid #4a6fa5}
table{width:100%;border-collapse:collapse;font-size:13px}
th,td{padding:7px 6px;border-bottom:1px solid #eef1f7;text-align:left;vertical-align:middle}
th{color:#6b7285;font-weight:normal;font-size:12px;background:#fafbfd}
input,select{padding:7px 9px;border:1px solid #ccd3e0;border-radius:6px;font-size:13px}
button{padding:7px 14px;border:none;border-radius:6px;background:#4a6fa5;color:#fff;cursor:pointer;font-size:13px}
button.warn{background:#a8574a}
button.gray{background:#7b8396}
a.btn{display:inline-block;padding:5px 10px;border-radius:5px;background:#eaf1fb;color:#3d5d8c;text-decoration:none;font-size:12px;margin-right:4px}
a.btn.red{background:#fdecec;color:#a12f2f}
.msg{padding:9px 13px;border-radius:6px;margin-bottom:14px;font-size:13px}
.ok{background:#eaf6ec;border:1px solid #bfe3c6;color:#226b33}
.err{background:#fdecec;border:1px solid #f3c2c2;color:#a12f2f}
.tip{font-size:12px;color:#7b8396;line-height:1.8}
.mono{font-family:Consolas,monospace;letter-spacing:.5px}
</style>
</head>
<body>
<div class="wrap">
<h1>充值管理</h1>
<%= MsgHtml %>
<%= BodyHtml %>
</div>
</body>
</html>