using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Web.UI;
using System.Web.UI.WebControls;

public partial class Rank_ndrank : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
		string rankname = Request.Form["select"];
        string tabletd = "";
		if(rankname == "1")
		{
			leveltype.InnerText = "累计等级排行榜";
			List<LevelRankInfo> _temp = DataBase.GetLevelRankInfo_top50();
			if(_temp.Count > 19)
			{
				userimg20.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[19].qq+"&s=140";
				name20.InnerText = _temp[19].name;
				level20.InnerText = "累计等级："+_temp[19].level.ToString();
				if(_temp[19].race == 10001 || _temp[19].race == 10002)
				{
					race20.InnerText = "人类";
				}
				else if(_temp[19].race == 9001 || _temp[19].race == 9002)
				{
					race20.InnerText = "精灵";
				}
				else if(_temp[19].race == 8001 || _temp[19].race == 8002)
				{
					race20.InnerText = "巨人";
				}
				rank20.InnerText = (20).ToString();
			}
			if(_temp.Count > 18)
			{
				userimg19.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[18].qq+"&s=140";
				name19.InnerText = _temp[18].name;
				level19.InnerText = "累计等级："+_temp[18].level.ToString();
				if(_temp[18].race == 10001 || _temp[18].race == 10002)
				{
					race19.InnerText = "人类";
				}
				else if(_temp[18].race == 9001 || _temp[18].race == 9002)
				{
					race19.InnerText = "精灵";
				}
				else if(_temp[18].race == 8001 || _temp[18].race == 8002)
				{
					race19.InnerText = "巨人";
				}
				rank19.InnerText = (19).ToString();
			}
			if(_temp.Count > 17)
			{
				userimg18.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[17].qq+"&s=140";
				name18.InnerText = _temp[17].name;
				level18.InnerText = "累计等级："+_temp[17].level.ToString();
				if(_temp[17].race == 10001 || _temp[17].race == 10002)
				{
					race18.InnerText = "人类";
				}
				else if(_temp[17].race == 9001 || _temp[17].race == 9002)
				{
					race18.InnerText = "精灵";
				}
				else if(_temp[17].race == 8001 || _temp[17].race == 8002)
				{
					race18.InnerText = "巨人";
				}
				rank18.InnerText = (18).ToString();
			}
			if(_temp.Count > 16)
			{
				userimg17.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[16].qq+"&s=140";
				name17.InnerText = _temp[16].name;
				level17.InnerText = "累计等级："+_temp[16].level.ToString();
				if(_temp[16].race == 10001 || _temp[16].race == 10002)
				{
					race17.InnerText = "人类";
				}
				else if(_temp[16].race == 9001 || _temp[16].race == 9002)
				{
					race17.InnerText = "精灵";
				}
				else if(_temp[16].race == 8001 || _temp[16].race == 8002)
				{
					race17.InnerText = "巨人";
				}
				rank17.InnerText = (17).ToString();
			}
			if(_temp.Count > 15)
			{
				userimg16.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[15].qq+"&s=140";
				name16.InnerText = _temp[15].name;
				level16.InnerText = "累计等级："+_temp[15].level.ToString();
				if(_temp[15].race == 10001 || _temp[15].race == 10002)
				{
					race16.InnerText = "人类";
				}
				else if(_temp[15].race == 9001 || _temp[15].race == 9002)
				{
					race16.InnerText = "精灵";
				}
				else if(_temp[15].race == 8001 || _temp[15].race == 8002)
				{
					race16.InnerText = "巨人";
				}
				rank16.InnerText = (16).ToString();
			}
			if(_temp.Count > 14)
			{
				userimg15.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[14].qq+"&s=140";
				name15.InnerText = _temp[14].name;
				level15.InnerText = "累计等级："+_temp[14].level.ToString();
				if(_temp[14].race == 10001 || _temp[14].race == 10002)
				{
					race15.InnerText = "人类";
				}
				else if(_temp[14].race == 9001 || _temp[14].race == 9002)
				{
					race15.InnerText = "精灵";
				}
				else if(_temp[14].race == 8001 || _temp[14].race == 8002)
				{
					race15.InnerText = "巨人";
				}
				rank15.InnerText = (15).ToString();
			}
			if(_temp.Count > 13)
			{
				userimg14.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[13].qq+"&s=140";
				name14.InnerText = _temp[13].name;
				level14.InnerText = "累计等级："+_temp[13].level.ToString();
				if(_temp[13].race == 10001 || _temp[13].race == 10002)
				{
					race14.InnerText = "人类";
				}
				else if(_temp[13].race == 9001 || _temp[13].race == 9002)
				{
					race14.InnerText = "精灵";
				}
				else if(_temp[13].race == 8001 || _temp[13].race == 8002)
				{
					race14.InnerText = "巨人";
				}
				rank14.InnerText = (14).ToString();
			}
			if(_temp.Count > 12)
			{
				userimg13.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[12].qq+"&s=140";
				name13.InnerText = _temp[12].name;
				level13.InnerText = "累计等级："+_temp[12].level.ToString();
				if(_temp[12].race == 10001 || _temp[12].race == 10002)
				{
					race13.InnerText = "人类";
				}
				else if(_temp[12].race == 9001 || _temp[12].race == 9002)
				{
					race13.InnerText = "精灵";
				}
				else if(_temp[12].race == 8001 || _temp[12].race == 8002)
				{
					race13.InnerText = "巨人";
				}
				rank13.InnerText = (13).ToString();
			}
			if(_temp.Count > 11)
			{
				userimg12.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[11].qq+"&s=140";
				name12.InnerText = _temp[11].name;
				level12.InnerText = "累计等级："+_temp[11].level.ToString();
				if(_temp[11].race == 10001 || _temp[11].race == 10002)
				{
					race12.InnerText = "人类";
				}
				else if(_temp[11].race == 9001 || _temp[11].race == 9002)
				{
					race12.InnerText = "精灵";
				}
				else if(_temp[11].race == 8001 || _temp[11].race == 8002)
				{
					race12.InnerText = "巨人";
				}
				rank12.InnerText = (12).ToString();
			}
			if(_temp.Count > 10)
			{
				userimg11.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[10].qq+"&s=140";
				name11.InnerText = _temp[10].name;
				level11.InnerText = "累计等级："+_temp[10].level.ToString();
				if(_temp[10].race == 10001 || _temp[10].race == 10002)
				{
					race11.InnerText = "人类";
				}
				else if(_temp[10].race == 9001 || _temp[10].race == 9002)
				{
					race11.InnerText = "精灵";
				}
				else if(_temp[10].race == 8001 || _temp[10].race == 8002)
				{
					race11.InnerText = "巨人";
				}
				rank11.InnerText = (11).ToString();
			}
			if(_temp.Count > 9)
			{
				userimg10.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[9].qq+"&s=140";
				name10.InnerText = _temp[9].name;
				level10.InnerText = "累计等级："+_temp[9].level.ToString();
				if(_temp[9].race == 10001 || _temp[9].race == 10002)
				{
					race10.InnerText = "人类";
				}
				else if(_temp[9].race == 9001 || _temp[9].race == 9002)
				{
					race10.InnerText = "精灵";
				}
				else if(_temp[9].race == 8001 || _temp[9].race == 8002)
				{
					race10.InnerText = "巨人";
				}
				rank10.InnerText = (10).ToString();
			}
			if(_temp.Count > 8)
			{
				userimg9.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[8].qq+"&s=140";
				name9.InnerText = _temp[8].name;
				level9.InnerText = "累计等级："+_temp[8].level.ToString();
				if(_temp[8].race == 10001 || _temp[8].race == 10002)
				{
					race9.InnerText = "人类";
				}
				else if(_temp[8].race == 9001 || _temp[8].race == 9002)
				{
					race9.InnerText = "精灵";
				}
				else if(_temp[8].race == 8001 || _temp[8].race == 8002)
				{
					race9.InnerText = "巨人";
				}
				rank9.InnerText = (9).ToString();
			}
			if(_temp.Count > 7)
			{
				userimg8.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[7].qq+"&s=140";
				name8.InnerText = _temp[7].name;
				level8.InnerText = "累计等级："+_temp[7].level.ToString();
				if(_temp[7].race == 10001 || _temp[7].race == 10002)
				{
					race8.InnerText = "人类";
				}
				else if(_temp[7].race == 9001 || _temp[7].race == 9002)
				{
					race8.InnerText = "精灵";
				}
				else if(_temp[7].race == 8001 || _temp[7].race == 8002)
				{
					race8.InnerText = "巨人";
				}
				rank8.InnerText = (8).ToString();
			}
			if(_temp.Count > 6)
			{
				userimg7.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[6].qq+"&s=140";
				name7.InnerText = _temp[6].name;
				level7.InnerText = "累计等级："+_temp[6].level.ToString();
				if(_temp[6].race == 10001 || _temp[6].race == 10002)
				{
					race7.InnerText = "人类";
				}
				else if(_temp[6].race == 9001 || _temp[6].race == 9002)
				{
					race7.InnerText = "精灵";
				}
				else if(_temp[6].race == 8001 || _temp[6].race == 8002)
				{
					race7.InnerText = "巨人";
				}
				rank7.InnerText = (7).ToString();
			}
			if(_temp.Count > 5)
			{
				userimg6.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[5].qq+"&s=140";
				name6.InnerText = _temp[5].name;
				level6.InnerText = "累计等级："+_temp[5].level.ToString();
				if(_temp[5].race == 10001 || _temp[5].race == 10002)
				{
					race6.InnerText = "人类";
				}
				else if(_temp[5].race == 9001 || _temp[5].race == 9002)
				{
					race6.InnerText = "精灵";
				}
				else if(_temp[5].race == 8001 || _temp[5].race == 8002)
				{
					race6.InnerText = "巨人";
				}
				rank6.InnerText = (6).ToString();
			}
			if(_temp.Count > 4)
			{
				userimg5.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[4].qq+"&s=140";
				name5.InnerText = _temp[4].name;
				level5.InnerText = "累计等级："+_temp[4].level.ToString();
				if(_temp[4].race == 10001 || _temp[4].race == 10002)
				{
					race5.InnerText = "人类";
				}
				else if(_temp[4].race == 9001 || _temp[4].race == 9002)
				{
					race5.InnerText = "精灵";
				}
				else if(_temp[4].race == 8001 || _temp[4].race == 8002)
				{
					race5.InnerText = "巨人";
				}
				rank5.InnerText = (5).ToString();
			}
			if(_temp.Count > 3)
			{
				userimg4.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[3].qq+"&s=140";
				name4.InnerText = _temp[3].name;
				level4.InnerText = "累计等级："+_temp[3].level.ToString();
				if(_temp[3].race == 10001 || _temp[3].race == 10002)
				{
					race4.InnerText = "人类";
				}
				else if(_temp[3].race == 9001 || _temp[3].race == 9002)
				{
					race4.InnerText = "精灵";
				}
				else if(_temp[3].race == 8001 || _temp[3].race == 8002)
				{
					race4.InnerText = "巨人";
				}
				rank4.InnerText = (4).ToString();
			}
			if(_temp.Count > 2)
			{
				userimg3.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[2].qq+"&s=140";
				name3.InnerText = _temp[2].name;
				level3.InnerText = "累计等级："+_temp[2].level.ToString();
				if(_temp[2].race == 10001 || _temp[2].race == 10002)
				{
					race3.InnerText = "人类";
				}
				else if(_temp[2].race == 9001 || _temp[2].race == 9002)
				{
					race3.InnerText = "精灵";
				}
				else if(_temp[2].race == 8001 || _temp[2].race == 8002)
				{
					race3.InnerText = "巨人";
				}
				rank3.InnerText = (3).ToString();
			}
			if(_temp.Count > 1)
			{
				userimg2.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[1].qq+"&s=140";
				name2.InnerText = _temp[1].name;
				level2.InnerText = "累计等级："+_temp[1].level.ToString();
				if(_temp[1].race == 10001 || _temp[1].race == 10002)
				{
					race2.InnerText = "人类";
				}
				else if(_temp[1].race == 9001 || _temp[1].race == 9002)
				{
					race2.InnerText = "精灵";
				}
				else if(_temp[1].race == 8001 || _temp[1].race == 8002)
				{
					race2.InnerText = "巨人";
				}
				rank2.InnerText = (2).ToString();
			}
			if(_temp.Count > 0)
			{
				userimg1.Src = "https://q4.qlogo.cn/g?b=qq&nk=" + _temp[0].qq+"&s=140";
				name1.InnerText = _temp[0].name;
				level1.InnerText = "累计等级："+_temp[0].level.ToString();
				if(_temp[0].race == 10001 || _temp[0].race == 10002)
				{
					race1.InnerText = "人类";
				}
				else if(_temp[0].race == 9001 || _temp[0].race == 9002)
				{
					race1.InnerText = "精灵";
				}
				else if(_temp[0].race == 8001 || _temp[0].race == 8002)
				{
					race1.InnerText = "巨人";
				}
				rank1.InnerText = (1).ToString();
			}
			
			
			
			
			updatetime.InnerText = "更新时间:"+  DataBase.GetLevelRankUpdateTime("level");
		}
		else if(rankname == "2")
		{
			List<NDRankInfo> _temp = DataBase.GetWSrank_top50();
			for (int i = 0; i < _temp.Count; i++)
			{
				tabletd = tabletd + "<tr><td>" + (i + 1).ToString() + "</td><td>" + _temp[i].name + "</td><td>" + _temp[i].count.ToString() + "</td></tr>";
			}
			updatetime.InnerText = "更新时间:"+  DataBase.GetLevelRankUpdateTime("wushen");
		}
		else if(rankname == "3")
		{
			List<KSRankInfo> _temp = DataBase.GetKSrank_top10();
			for (int i = 0; i < _temp.Count; i++)
			{
				tabletd = tabletd + "<tr><td>" + (i + 1).ToString() + "</td><td>" + _temp[i].name + "</td><td>" + _temp[i].count.ToString() + "</td></tr>";
				updatetime.InnerText = "更新时间:"+  DataBase.GetLevelRankUpdateTime("kaisa");
			}
		}
		
        

        
    }
}