<%@ Page Language="C#" AutoEventWireup="true" CodeFile="PvPRank.aspx.cs" Inherits="PvPRank_PvPRank" %>

<!DOCTYPE html>
<html xmlns="http://www.w3.org/1999/xhtml">
<head runat="server">
    <meta http-equiv="Content-Type" content="text/html; charset=utf-8" />
    <title>PVP排名</title>
    <style type="text/css">
        body { font-family:"Microsoft YaHei"; padding:20px; background:#f5f7fa; margin:0; overflow:hidden; }/* 禁止页面滚动，适配固定窗口 */
        .container { max-width:760px; margin:0 auto; background:#fff; padding:25px; border-radius:8px; box-shadow:0 2px 8px rgba(0,0,0,0.08); }/* 容器宽度适配800窗口 */
        h1 { color:#333; margin:0 0 20px; border-bottom:1px solid #eee; padding-bottom:10px; font-size:22px; text-align:center; }
        .sort-bar { text-align:center; margin-bottom:15px; }
        .sort-btn { padding:8px 20px; margin:0 8px; border:1px solid #dcdfe6; border-radius:4px; background:#fff; color:#666; cursor:pointer; font-size:14px; }
        .sort-btn.active { background:#409eff; color:#fff; border-color:#409eff; }
        .sort-btn:hover:not(.active) { border-color:#409eff; color:#409eff; }
        .tips { padding:10px 15px; margin-bottom:15px; border-radius:4px; font-size:14px; text-align:center; }
        .tips-success { background:#f0f9eb; border:1px solid #e1f3d8; color:#67c23a; }
        .tips-error { background:#fef0f0; border:1px solid #fde2e2; color:#f56c6c; }
        .rank-table { width:100%; border-collapse:collapse; text-align:center; font-size:14px; }
        .rank-table th { background:#f5f7fa; color:#666; padding:6px 0; border-bottom:1px solid #e6e6e6; font-weight:500; }
        .rank-table td { padding:6px 0; border-bottom:1px solid #f2f2f2; color:#333; }
        .rank-table tr:hover { background:#fafafa; }
        .rank-top3 { color:#f56c6c; font-weight:bold; }
        .page-info { margin-top:15px; text-align:right; color:#666; font-size:14px; }
        .page-info a { color:#409eff; text-decoration:none; margin-left:5px; }
        .page-info a:hover { text-decoration:underline; }
    </style>
    <!-- 关键：页面加载时固定窗口大小为800×600，适配.NET Framework 4.0 -->
    <script type="text/javascript">
        // 页面加载完成后执行（兼容旧版IE和Chrome）
        window.onload = function () {
            // 固定窗口大小：宽800px，高600px
            window.resizeTo(600, 600);
            // 可选：将窗口居中显示（提升体验）
            var screenWidth = window.screen.width;
            var screenHeight = window.screen.height;
            var left = (screenWidth - 600) / 2;
            var top = (screenHeight - 600) / 2;
            window.moveTo(left, top);
            // 禁止用户调整窗口大小（可选，按需求保留）
            window.onresize = function () {
                window.resizeTo(600, 600);
            };
        };
    </script>
</head>
<body>
    <div class="container">
        <h1>PVP排名查询</h1>
        
        <form id="pvpForm" runat="server" method="get">
            <div class="sort-bar">
                <asp:Button ID="btnSortWinCount" runat="server" Text="按多胜排名" CssClass="sort-btn active" OnClick="BtnSort_Click" CommandArgument="1" />
                <asp:Button ID="btnSortWinRate" runat="server" Text="按胜率排名" CssClass="sort-btn" OnClick="BtnSort_Click" CommandArgument="2" />
            </div>

            <asp:HiddenField ID="hfCurrentSortType" runat="server" Value="1" />
            <asp:HiddenField ID="hfCurrentPage" runat="server" Value="1" />

            <asp:Literal ID="litTips" runat="server" EnableViewState="False"></asp:Literal>


            <asp:GridView ID="gvPvPRank" runat="server" CssClass="rank-table" AutoGenerateColumns="False" 
                EmptyDataText="暂无PVP排名数据" EnableViewState="False" OnRowDataBound="GvPvPRank_RowDataBound">
                <Columns>
                    <asp:BoundField DataField="Rank" HeaderText="排名" ItemStyle-CssClass="rank-col" />
                    <asp:BoundField DataField="CharacterName" HeaderText="角色名" />
                    <asp:BoundField DataField="WinCount" HeaderText="胜利次数" />
                    <asp:BoundField DataField="LoseCount" HeaderText="负场次数" />
                    <asp:BoundField DataField="WinRate" HeaderText="胜率(%)" DataFormatString="{0:F2}" />
                </Columns>
            </asp:GridView>
            <div class="page-info">
                <asp:Literal ID="litPageInfo" runat="server" EnableViewState="False"></asp:Literal>
            </div>
        </form>
    </div>
</body>
</html>