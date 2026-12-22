<%@ Page Language="C#" AutoEventWireup="true" CodeFile="rank.aspx.cs" Inherits="rank" %>
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8">
    <title>Mabinogi角色排行榜</title>
    <style>
        body { font-family: Arial; margin: 20px; }
        .btn { padding: 8px 15px; background: #007bff; color: white; border: none; cursor: pointer; }
        .btn:hover { background: #0056b3; }
        table { width: 100%; border-collapse: collapse; margin: 20px 0; }
        th, td { border: 1px solid #ddd; padding: 10px; text-align: left; }
        th { background: #f2f2f2; }
        .status { color: #666; margin: 10px 0; }
    </style>
</head>
<body>
    <form id="form1" runat="server">
        <h1>Mabinogi角色排行榜</h1>
        <asp:Button ID="btnRefresh" runat="server" Text="刷新数据" OnClick="btnRefresh_Click" CssClass="btn" />
        <asp:GridView ID="gvRanking" runat="server" AutoGenerateColumns="false">
            <Columns>
                <asp:TemplateField HeaderText="排名">
                    <ItemTemplate><%# Container.DataItemIndex + 1 %></ItemTemplate>
                </asp:TemplateField>
                <asp:BoundField DataField="name" HeaderText="名称" />
                <asp:BoundField DataField="level" HeaderText="当前等级" />
                <asp:BoundField DataField="cumulatedlevel" HeaderText="累积等级" />
                <asp:BoundField DataField="rebirthday" HeaderText="注册时间" DataFormatString="{0:yyyy-MM-dd}" />
            </Columns>
        </asp:GridView>
        <div class="status">
            <asp:Label ID="lblStatus" runat="server" Text="准备就绪"></asp:Label>
        </div>
    </form>
</body>
</html>
    