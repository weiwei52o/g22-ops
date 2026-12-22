<%@ Page Language="C#" AutoEventWireup="true" CodeFile="selectuser.aspx.cs" Inherits="selectuser" %>

<!DOCTYPE html>

<html xmlns="http://www.w3.org/1999/xhtml">
<head runat="server">
	<meta http-equiv="X-UA-Compatible" content="IE=edge,Chrome=1" />
	<meta http-equiv="Content-Type" content="text/html; charset=utf-8"/>
    <title>选择角色</title>
    <link href="css/shop.css" rel="stylesheet" />
</head>
<body>
    <div class="wraper">
		<div class="s-top">
			<div class="s-logo"></div>
			<!-- 商店切换 -->
			<div class="s-btnBox">
				
				
				<a class="s-btn btn-gray btn-yellow" href="#" id="charname" runat="server">未选择</a>
			</div>
		</div>
		<div class="selectuser">
			<form method="post" runat="server">
				<div id="usernameselect" runat="server">

				</div>
				<input type="button" style="cursor:pointer; margin:80px 0px 0px 0px;color:#a04f00;box-shadow:0px 0px 0px 2px #b27000 inset,0px 3px 4px #f6f6f6 inset; background:#ffde03;  border-radius:4px;outline:none;font-size:20px;text-align:center;height:40px;width:150px;" value="确认选择" onserverclick="selectchar" runat="server"/>
			</form>
			<label style ="margin-top:10px; color:red;" id="ErrorMsg" runat="server"></label>
		</div>            
    </div>
</body>
</html>