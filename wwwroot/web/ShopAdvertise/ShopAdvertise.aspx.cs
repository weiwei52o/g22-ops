using System;
using System.Collections.Generic;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;
using System.Text;
using System.Web;

/// <summary>
/// 店铺广告页（重写版）
/// 原文件是误放的 PvP 排行页占位代码（类名 PvPRank_PvPRank + C#6 语法 + 空实现），
/// 本版改为自包含实现：直接读 shopadvertise_s2 的两张表并输出 HTML，
/// 不依赖 aspx 上的任何服务器控件。
/// </summary>
public partial class ShopAdvertise_ShopAdvertise : System.Web.UI.Page
{
    protected void Page_Load(object sender, EventArgs e)
    {
        Response.ContentType = "text/html";
        Response.ContentEncoding = Encoding.UTF8;
        Response.Charset = "utf-8";

        StringBuilder sb = new StringBuilder();
        sb.Append("<!DOCTYPE html>");
        sb.Append("<html lang=\"zh-CN\"><head>");
        sb.Append("<meta charset=\"utf-8\" />");
        sb.Append("<meta name=\"viewport\" content=\"width=device-width,initial-scale=1\" />");
        sb.Append("<title>店铺广告 - 洛奇</title>");
        sb.Append("<style>");
        sb.Append("*{box-sizing:border-box;margin:0;padding:0}");
        sb.Append("body{background:#12151c;color:#d8dee9;font-family:'Microsoft YaHei',Segoe UI,Arial,sans-serif;line-height:1.6;padding:32px 20px 60px}");
        sb.Append(".wrap{max-width:980px;margin:0 auto}");
        sb.Append("header{margin-bottom:26px;border-bottom:1px solid #2a3240;padding-bottom:18px}");
        sb.Append("h1{font-size:26px;font-weight:600;color:#e6edf5;letter-spacing:1px}");
        sb.Append(".sub{font-size:13px;color:#7b8798;margin-top:6px}");
        sb.Append(".empty{background:#1a1f28;border:1px dashed #2f3a4a;border-radius:10px;padding:46px 20px;text-align:center;color:#7b8798;font-size:14px}");
        sb.Append(".err{background:#2a1a1a;border:1px solid #5c2b2b;border-radius:10px;padding:20px;color:#e09393;font-size:13px;word-break:break-all}");
        sb.Append(".shop{background:#1a1f28;border:1px solid #2a3240;border-radius:12px;padding:20px 22px;margin-bottom:16px}");
        sb.Append(".shop-top{display:flex;justify-content:space-between;align-items:flex-start;gap:14px;flex-wrap:wrap}");
        sb.Append(".shop-name{font-size:18px;color:#8fd3ff;font-weight:600}");
        sb.Append(".meta{font-size:12px;color:#7b8798;margin-top:6px}");
        sb.Append(".meta span{margin-right:14px;white-space:nowrap}");
        sb.Append(".comment{margin-top:12px;padding:12px 14px;background:#141922;border-left:3px solid #3d6fa5;border-radius:4px;font-size:13px;color:#b8c4d4;white-space:pre-wrap;word-break:break-word}");
        sb.Append(".tag{display:inline-block;font-size:12px;background:#22303f;color:#8fd3ff;border-radius:5px;padding:2px 9px}");
        sb.Append("table{width:100%;border-collapse:collapse;margin-top:14px;font-size:13px}");
        sb.Append("th{text-align:left;color:#7b8798;font-weight:400;font-size:12px;padding:8px 10px;border-bottom:1px solid #2a3240}");
        sb.Append("td{padding:9px 10px;border-bottom:1px solid #232b37;color:#c8d3e0}");
        sb.Append("td.price{color:#e8c07d;text-align:right;white-space:nowrap}");
        sb.Append("tr:last-child td{border-bottom:none}");
        sb.Append(".noitem{margin-top:14px;font-size:12px;color:#5f6b7a}");
        sb.Append("footer{margin-top:34px;text-align:center;font-size:12px;color:#4f5966}");
        sb.Append("</style></head><body><div class=\"wrap\">");
        sb.Append("<header><h1>店铺广告</h1>");
        sb.Append("<div class=\"sub\">玩家在游戏内挂出的店铺广告，此处仅作展示</div></header>");

        try
        {
            List<ShopRow> shops = LoadShops();
            if (shops.Count == 0)
            {
                sb.Append("<div class=\"empty\">暂无店铺广告</div>");
            }
            else
            {
                for (int i = 0; i < shops.Count; i++)
                {
                    AppendShop(sb, shops[i]);
                }
            }
        }
        catch (Exception ex)
        {
            sb.Append("<div class=\"err\">读取店铺广告失败：");
            sb.Append(HttpUtility.HtmlEncode(ex.Message));
            sb.Append("</div>");
        }

        sb.Append("<footer>洛奇 G20S2</footer></div></body></html>");
        Response.Write(sb.ToString());
    }

    private void AppendShop(StringBuilder sb, ShopRow s)
    {
        sb.Append("<section class=\"shop\">");
        sb.Append("<div class=\"shop-top\"><div>");
        sb.Append("<div class=\"shop-name\">");
        sb.Append(Html(s.shopname, "未命名店铺"));
        sb.Append("</div>");
        sb.Append("<div class=\"meta\">");
        sb.Append("<span>店主：");
        sb.Append(Html(s.charactername, "-"));
        sb.Append("</span>");
        if (!string.IsNullOrEmpty(s.area))
        {
            sb.Append("<span>地区：");
            sb.Append(Html(s.area, "-"));
            sb.Append("</span>");
        }
        sb.Append("<span>坐标：");
        sb.Append(s.x);
        sb.Append(", ");
        sb.Append(s.y);
        sb.Append("</span>");
        sb.Append("<span>广告牌：");
        sb.Append(s.leafletCount);
        sb.Append("</span>");
        sb.Append("<span>开始：");
        sb.Append(FormatTime(s.starttime));
        sb.Append("</span>");
        sb.Append("</div></div>");

        if (!string.IsNullOrEmpty(s.server))
        {
            sb.Append("<div class=\"tag\">");
            sb.Append(Html(s.server, ""));
            sb.Append("</div>");
        }
        sb.Append("</div>");

        if (!string.IsNullOrEmpty(s.comment))
        {
            sb.Append("<div class=\"comment\">");
            sb.Append(Html(s.comment, ""));
            sb.Append("</div>");
        }

        List<ItemRow> items = s.items;
        if (items.Count == 0)
        {
            sb.Append("<div class=\"noitem\">该店铺暂无公开商品</div>");
        }
        else
        {
            sb.Append("<table><tr><th>商品</th><th>存放</th><th>染色</th><th style=\"text-align:right\">价格</th></tr>");
            for (int i = 0; i < items.Count; i++)
            {
                ItemRow it = items[i];
                sb.Append("<tr><td>");
                sb.Append(Html(it.itemname, "物品 #" + it.itemID));
                sb.Append("</td><td>");
                sb.Append(it.storedtype);
                sb.Append("</td><td>");
                sb.Append(ColorText(it.color_01));
                sb.Append(" ");
                sb.Append(ColorText(it.color_02));
                sb.Append(" ");
                sb.Append(ColorText(it.color_03));
                sb.Append("</td><td class=\"price\">");
                sb.Append(FormatPrice(it.price));
                sb.Append("</td></tr>");
            }
            sb.Append("</table>");
        }

        sb.Append("</section>");
    }

    private List<ShopRow> LoadShops()
    {
        List<ShopRow> shops = new List<ShopRow>();
        Dictionary<string, List<ItemRow>> itemMap = new Dictionary<string, List<ItemRow>>();
        string connStr = ConfigurationManager.ConnectionStrings["ShopAdvertise"].ConnectionString;

        using (SqlConnection conn = new SqlConnection(connStr))
        {
            conn.Open();

            string itemSql = "SELECT account, server, itemID, storedtype, itemname, price, class, color_01, color_02, color_03 FROM ShopAdvertise_item";
            using (SqlCommand cmd = new SqlCommand(itemSql, conn))
            {
                using (SqlDataReader rd = cmd.ExecuteReader())
                {
                    while (rd.Read())
                    {
                        ItemRow it = new ItemRow();
                        it.itemID = ToLong(rd["itemID"], 0);
                        it.storedtype = ToInt(rd["storedtype"], 0);
                        it.itemname = ToStr(rd["itemname"]);
                        it.price = ToLong(rd["price"], 0);
                        it.color_01 = ToInt(rd["color_01"], -1);
                        it.color_02 = ToInt(rd["color_02"], -1);
                        it.color_03 = ToInt(rd["color_03"], -1);

                        string k = ToStr(rd["account"]) + "\u0001" + ToStr(rd["server"]);
                        if (!itemMap.ContainsKey(k))
                        {
                            itemMap[k] = new List<ItemRow>();
                        }
                        itemMap[k].Add(it);
                    }
                }
            }

            string shopSql = "SELECT account, server, shopname, area, charactername, comment, starttime, region, x, y, leafletCount FROM ShopAdvertise";
            using (SqlCommand cmd = new SqlCommand(shopSql, conn))
            {
                using (SqlDataReader rd = cmd.ExecuteReader())
                {
                    while (rd.Read())
                    {
                        ShopRow s = new ShopRow();
                        s.account = ToStr(rd["account"]);
                        s.server = ToStr(rd["server"]);
                        s.shopname = ToStr(rd["shopname"]);
                        s.area = ToStr(rd["area"]);
                        s.charactername = ToStr(rd["charactername"]);
                        s.comment = ToStr(rd["comment"]);
                        s.starttime = ToLong(rd["starttime"], 0);
                        s.region = ToInt(rd["region"], 0);
                        s.x = ToInt(rd["x"], 0);
                        s.y = ToInt(rd["y"], 0);
                        s.leafletCount = ToInt(rd["leafletCount"], 0);

                        string k = s.account + "\u0001" + s.server;
                        if (itemMap.ContainsKey(k))
                        {
                            s.items = itemMap[k];
                        }
                        else
                        {
                            s.items = new List<ItemRow>();
                        }
                        shops.Add(s);
                    }
                }
            }
        }

        return shops;
    }

    private static string ToStr(object v)
    {
        if (v == null || v is DBNull)
        {
            return "";
        }
        return Convert.ToString(v).Trim();
    }

    private static int ToInt(object v, int def)
    {
        if (v == null || v is DBNull)
        {
            return def;
        }
        try
        {
            return Convert.ToInt32(v);
        }
        catch
        {
            return def;
        }
    }

    private static long ToLong(object v, long def)
    {
        if (v == null || v is DBNull)
        {
            return def;
        }
        try
        {
            return Convert.ToInt64(v);
        }
        catch
        {
            return def;
        }
    }

    private static string Html(string v, string def)
    {
        if (v == null || v.Length == 0)
        {
            return HttpUtility.HtmlEncode(def);
        }
        return HttpUtility.HtmlEncode(v);
    }

    private static string FormatTime(long t)
    {
        if (t <= 0)
        {
            return "-";
        }
        if (t > 1000000000L && t < 4000000000L)
        {
            try
            {
                DateTime dt = new DateTime(1970, 1, 1, 0, 0, 0, DateTimeKind.Utc).AddSeconds(t).ToLocalTime();
                return dt.ToString("yyyy-MM-dd HH:mm");
            }
            catch
            {
                return t.ToString();
            }
        }
        return t.ToString();
    }

    private static string FormatPrice(long p)
    {
        if (p <= 0)
        {
            return "-";
        }
        return p.ToString("N0") + " G";
    }

    private static string ColorText(int c)
    {
        if (c < 0)
        {
            return "-";
        }
        return c.ToString();
    }

    private class ShopRow
    {
        public string account;
        public string server;
        public string shopname;
        public string area;
        public string charactername;
        public string comment;
        public long starttime;
        public int region;
        public int x;
        public int y;
        public int leafletCount;
        public List<ItemRow> items;
    }

    private class ItemRow
    {
        public long itemID;
        public int storedtype;
        public string itemname;
        public long price;
        public int color_01;
        public int color_02;
        public int color_03;
    }
}
