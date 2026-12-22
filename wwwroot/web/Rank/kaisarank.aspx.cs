using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

public partial class Rank_kaisarank : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
		string tableth1 = "<tr><th>排名</th><th>角色名</th><th>秘境等级</th><th>通关时间</th></tr>";
        string tabletd1 = "";
		List<KSRankInfo> _temp = DataBase.GetKSrank_top10();
      
        
        for (int i = 0; i < _temp.Count; i++)
        {
            tabletd1 = tabletd1 + "<tr><td>" + (i + 1).ToString() + "</td><td>" + _temp[i].name + "</td><td>" + _temp[i].count.ToString()+ "</td><td>"+ _temp[i].time.ToString() + "</td></tr>";
        }
        rank1.InnerHtml = "<table>" + tableth1 + tabletd1 + "</table>";
        updatetime1.InnerText = "更新时间:" + DataBase.GetLevelRankUpdateTime("kaisa");
    }
}