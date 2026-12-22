<%@ Page Language="C#" AutoEventWireup="true" CodeFile="wushenrank.aspx.cs" Inherits="Rank_wushenrank" %>

<!DOCTYPE html>

<html xmlns="http://www.w3.org/1999/xhtml">
<head runat="server">
<meta http-equiv="Content-Type" content="text/html; charset=utf-8"/>
    <title>武神塔副本排行榜</title>
    <style type="text/css">
 
        table {
            border: 1px solid;
            border-collapse: collapse;
        }
        th,td{
            background-color:#d4d4d4;
            width:200px;
            height:25px;
            border: 1px solid;
        }
    </style>
</head>
<body>
    <div style="margin:60px auto 0px auto; width:608px;height:45px;background-color:#9d0000; border: 1px solid; text-align:center; line-height:12px;">
        <h3>武神塔排行榜</h3>
    </div>
    <div style="margin:0 auto; width:610px;"  id="rank" runat="server">
    </div>
    <div style="margin:5px auto 50px auto; width:610px;text-align:right; font-size:10px;color:blue">
        <span id="updatetime" runat="server"></span>
    </div>

</body>
</html>
