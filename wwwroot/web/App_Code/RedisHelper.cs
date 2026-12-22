using StackExchange.Redis;
using System;
using System.Configuration;

// 全局类，无命名空间（根目录 App_Code 中）
public static class RedisHelper
{
    private static readonly string _connStr = ConfigurationManager.AppSettings["redisConnectionString"];
    private static readonly Lazy<ConnectionMultiplexer> _redisConn = new Lazy<ConnectionMultiplexer>(() =>
    {
        return ConnectionMultiplexer.Connect(_connStr);
    });

    public static IDatabase GetDb()
    {
        return _redisConn.Value.GetDatabase();
    }

    #region 道具待发放队列（无修改）
    public static bool PushPendingItem(string charName, long saleCode, int count)
    {
        try
        {
            IDatabase db = GetDb();
            string itemKey = string.Format("Item:Pending:{0}", charName);
            string itemVal = string.Format("{{\"SaleCode\":{0},\"Count\":{1},\"Time\":\"{2}\"}}",
                saleCode, count, DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss"));
            return db.ListRightPush(itemKey, itemVal) > 0;
        }
        catch
        {
            return false;
        }
    }
    #endregion

    #region 修复：用户资产同步（修改返回逻辑）
    public static bool UpdateUserAsset(string account, int points, int credits)
    {
        try
        {
            IDatabase db = GetDb();
            string assetKey = string.Format("User:Asset:{0}", account);
            HashEntry[] entries = new HashEntry[3];
            entries[0] = new HashEntry("Points", points);
            entries[1] = new HashEntry("Credits", credits);
            entries[2] = new HashEntry("UpdateTime", DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss"));

            // 修复：StackExchange.Redis 1.2.6 中 HashSet 无返回值，执行后直接返回 true
            db.HashSet(assetKey, entries);
            return true; // 执行成功返回 true
        }
        catch
        {
            return false; // 异常返回 false
        }
    }
    #endregion

    #region 读取用户资产（无修改）
    public static Tuple<int, int> GetUserAsset(string account)
    {
        try
        {
            IDatabase db = GetDb();
            string assetKey = string.Format("User:Asset:{0}", account);
            HashEntry[] hash = db.HashGetAll(assetKey);
            int points = 0, credits = 0;
            foreach (HashEntry entry in hash)
            {
                if (entry.Name == "Points") int.TryParse(entry.Value.ToString(), out points);
                if (entry.Name == "Credits") int.TryParse(entry.Value.ToString(), out credits);
            }
            return Tuple.Create(points, credits);
        }
        catch
        {
            return Tuple.Create(0, 0);
        }
    }
    #endregion

    #region 订单同步（无修改）
    public static bool SetOrder(string orderNo, string account, string charName, long saleCode, int count)
    {
        try
        {
            IDatabase db = GetDb();
            string orderKey = string.Format("Order:{0}", orderNo);
            string orderVal = string.Format("{{\"Account\":\"{0}\",\"CharName\":\"{1}\",\"SaleCode\":{2},\"Count\":{3},\"Status\":0}}",
                account, charName, saleCode, count);
            return db.StringSet(orderKey, orderVal, TimeSpan.FromHours(24));
        }
        catch
        {
            return false;
        }
    }
    #endregion
}