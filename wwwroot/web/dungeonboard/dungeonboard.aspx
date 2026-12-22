<%@ Page Language="C#" CodeFile="dungeonboard.aspx.cs" Inherits="Dungeonboard_HallOfFame" %>
<!DOCTYPE html>
<html xmlns="http://www.w3.org/1999/xhtml">
<head>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />
<meta http-equiv="Cache-Control" content="no-store" />
<title>荣耀榜</title>
<style type="text/css">
html,body{height:100%;margin:0;font-family:"Microsoft YaHei","微软雅黑",Arial,sans-serif;color:#4A3B2A;overflow:hidden;}
body{background:linear-gradient(180deg,#F3EBDD 0%,#EFE3D2 100%);}
.wrap{width:712px;height:100%;margin:0 auto;position:relative;box-sizing:border-box;
      background:#FDFAF4;border-radius:14px;box-shadow:0 8px 26px rgba(120,90,45,.16),0 0 0 1px #E7D9BE inset;}

/* 头部 */
.hd{padding:16px 22px 10px;position:relative;}
.hd .cap{font-size:11px;letter-spacing:4px;color:#B39C77;}
.t1{font-size:22px;font-weight:700;letter-spacing:6px;color:#6B4A1C;margin-top:6px;}
.t2{font-size:11px;color:#A8927A;margin-top:7px;letter-spacing:.5px;}
.hd .live{position:absolute;right:22px;top:24px;font-size:10px;color:#A8927A;background:#F6EDDC;
      border:1px solid #EDDFC4;border-radius:999px;padding:3px 9px;}
.hd .live i{display:inline-block;width:5px;height:5px;border-radius:50%;background:#C6A15B;margin-right:5px;vertical-align:1px;}

/* 标签 */
.tabs{display:block;padding:2px 22px 12px;white-space:nowrap;}
.tabs a{display:inline-block;height:28px;line-height:26px;padding:0 15px;margin-right:7px;
      font-size:12px;color:#8A7355;text-decoration:none;border-radius:999px;
      background:#FFFDF8;border:1px solid #EBDFC6;}
.tabs a:hover{background:#FBF3E1;border-color:#E4D2AE;color:#6B4A1C;}
.tabs a.on{background:linear-gradient(180deg,#F6DFA6,#E5BE77);border-color:#CDA75F;
      color:#5A3A0E;font-weight:bold;box-shadow:0 1px 2px rgba(150,110,40,.14);}

/* 表格 */
.bd{padding:0 22px 44px;}
table.rk{width:100%;border-collapse:collapse;font-size:13px;table-layout:fixed;}
.rk th{color:#A8927A;font-weight:normal;font-size:11px;letter-spacing:2px;padding:7px 0 6px;
      border-bottom:1px solid #EADCC2;text-align:center;}
.rk td{padding:0;height:36px;border-bottom:1px solid #F3E9D6;text-align:center;vertical-align:middle;}
.rk tr:hover td{background:#FCF5E6;}
.rk .c1{width:60px;}
.rk .c2{text-align:left;padding-left:8px;}
.rk .c3{width:112px;}
.rk .c4{width:150px;color:#A8977E;font-size:11px;letter-spacing:.3px;}
.rk .nm{color:#4A3B2A;font-size:13px;letter-spacing:.5px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;}
.rk .val{color:#5B4A34;font-size:14px;}
.rk .val em{font-style:normal;font-size:11px;color:#A8977E;margin-left:3px;}
.rk tr.top td{background:#FFFBF0;}
.rk tr.top .nm{color:#7C5310;font-weight:bold;}
.rk tr.top .val{color:#A8681A;font-weight:bold;}
.rk tr.top:hover td{background:#FDF4E0;}
.rk tr.ghost td{border-bottom:1px dashed #F5EDDD;}
.rk tr.ghost .md{background:#FBF6EC;color:#D6C7AC;box-shadow:none;}
.rk tr.ghost .nm,.rk tr.ghost .val,.rk tr.ghost .c4{color:#DED2BC;}
.rk tr.ghost:hover td{background:transparent;}

/* 名次徽章 */
.md{display:inline-block;width:24px;height:24px;line-height:24px;border-radius:50%;
    background:#F6EFE1;color:#A08A6A;font-size:11px;letter-spacing:0;box-shadow:0 0 0 1px #EADDC4 inset;}
.md.m1{background:linear-gradient(180deg,#F7DFA4,#D8A748);color:#6B4403;font-weight:bold;
    box-shadow:0 0 0 1px #C08F32 inset,0 2px 4px rgba(160,110,30,.22);}
.md.m2{background:linear-gradient(180deg,#F3F2EE,#C7C3B8);color:#5F5A4D;font-weight:bold;
    box-shadow:0 0 0 1px #ABA69A inset,0 2px 4px rgba(120,110,90,.18);}
.md.m3{background:linear-gradient(180deg,#F2D6BC,#C2945F);color:#5F3A12;font-weight:bold;
    box-shadow:0 0 0 1px #A97C45 inset,0 2px 4px rgba(140,90,40,.18);}

.ft{position:absolute;left:0;right:0;bottom:0;padding:8px 0;text-align:center;font-size:10px;
    color:#B6A488;letter-spacing:.5px;border-top:1px solid #F0E5D0;background:linear-gradient(180deg,#FDF9F1,#FBF4E6);
    border-radius:0 0 14px 14px;}
.note{margin-top:16px;padding:11px 14px;background:#FBF4E4;border:1px solid #F1E4C8;border-left:3px solid #E0BE7C;border-radius:10px;}
.note b{display:block;font-size:11px;color:#A8681A;letter-spacing:1px;margin-bottom:5px;font-weight:bold;}
.note p{font-size:11px;line-height:1.85;color:#8A7355;margin:0;}
.err{padding:22px;color:#A33;font-size:12px;line-height:1.8;}
.empty{color:#B6A488;padding:30px 0;text-align:center;font-size:12px;letter-spacing:1px;}
</style>
<script type="text/javascript">
window.onload = function () {
    try { window.resizeTo(740, 600); } catch (e) { }
};
</script>
</head>
<body>
<div class="wrap">
  <div class="hd">
    <div class="cap">YOUYOU SERVER</div>
    <div class="t1">幽幽服 · 荣耀榜</div>
    <div class="t2">爱琳世界里，有些名字值得被记住</div>
    <div class="live"><i></i>实时榜单</div>
  </div>
  <div class="tabs"><%= TabsHtml %></div>
  <div class="bd"><%= BodyHtml %></div>
  <div class="ft">幽幽服 · 幽幽洛奇　·　每次打开实时读取</div>
</div>
</body>
</html>
