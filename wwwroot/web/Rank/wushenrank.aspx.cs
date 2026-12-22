using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

public partial class Rank_wushenrank : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        string tableth = "<tr><th>排名</th><th>角色名</th><th>积分</th></tr>";
        string tabletd = "";
        List<NDRankInfo> _temp = DataBase.GetWSrank_top50();
        for (int i = 0; i < _temp.Count; i++)
        {
            tabletd = tabletd + "<tr><td>" + (i + 1).ToString() + "</td><td>" + _temp[i].name + "</td><td>" + _temp[i].count.ToString() + "</td></tr>";
        }
        rank.InnerHtml = "<table>" + tableth + tabletd + "</table>";
        updatetime.InnerText = "更新时间:" + DataBase.GetLevelRankUpdateTime("wushen");
    }
}