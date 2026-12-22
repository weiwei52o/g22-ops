<%@ Page Language="C#" AutoEventWireup="true" CodeFile="Login.aspx.cs" Inherits="Login" %>

<!DOCTYPE html>

<html xmlns="http://www.w3.org/1999/xhtml">
<head runat="server">
<meta http-equiv="X-UA-Compatible" content="IE=edge,Chrome=1" />
<meta http-equiv="Content-Type" content="text/html; charset=utf-8"/>
    <title>用户登录</title>
    <link href="css/shop.css" rel="stylesheet" />
    <link href="Content/bootstrap/css/bootstrap.min.css" rel="stylesheet" />
    <script src="Content/jquery/jquery.min.js"></script>
    <script src="Content/bootstrap/js/bootstrap.min.js"></script>
</head>
<body class="container">
    <div class="wraper" style="background:#ffffff;">
		<div class="s-top">
			<div class="s-logo"></div>
			<!-- 商店切换 -->
			<div class="s-btnBox">
			</div>
		</div>
		<dd>
			<div style="margin-top:80px;padding:50px; margin-left:140px; margin-right:140px;border:1px solid #808080;border-radius:10px;">
				<form action="UserLogin.aspx" method="post">
					<div>
						<label for="username">用户名</label>
						<div class="input-group">
							<span class="input-group-addon"><span class="glyphicon glyphicon-user"></span></span>
							<input id="username" name="id" class="form-control" placeholder="请输入用户名" maxlength="20" type="text" />
						</div>
					</div>
					<div style="padding-top:10px;">
						<label for="password">密码</label>
						<div class="input-group">
							<span class="input-group-addon"><span class="glyphicon glyphicon-lock"></span></span>
							<input id="password" name="pas" class="form-control" placeholder="请输入密码" maxlength="20" type="password" />
						</div>
					</div>
					<div style="padding-top:20px;">
						<input type="hidden" value="" id="tempkey" runat="server" />
						<input class="form-control btn btn-primary" id="submit" value="&nbsp;&nbsp;登&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;录&nbsp;&nbsp;" type="submit" />
					</div>
				</form>
				<label style ="margin-top:10px; color:red;" id="loginMsg" runat="server"></label>
			</div>
		</dd>
    </div>
</body>
</html>
