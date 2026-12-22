<%@ Page Language="C#" AutoEventWireup="true" CodeFile="kaisarank.aspx.cs" Inherits="Rank_kaisarank" %>

<!DOCTYPE html>

<html xmlns="http://www.w3.org/1999/xhtml">
<head runat="server">
<meta http-equiv="Content-Type" content="text/html; charset=utf-8"/>
    <title>凯萨副本排行榜</title>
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
        <h3>凯萨副本排行榜</h3>
    </div>
    <div style="margin:0 auto; width:610px;"  id="rank1" runat="server">
    </div>
    <div style="margin:5px auto 50px auto; width:610px;text-align:right; font-size:10px;color:blue">
        <span id="updatetime1" runat="server"></span>
    </div>

</body>
</html>
