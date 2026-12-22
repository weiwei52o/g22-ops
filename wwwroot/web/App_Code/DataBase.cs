using System;
using System.Collections.Generic;
using System.Linq;
using System.Web;
using System.Data;
using System.Data.SqlClient;
using System.Text;
using System.Security.Cryptography;
using System.Net.Sockets;
using System.Net;

public class UserInfo
{
    public string account { get; set; }
    public string password { get; set; }
    public string selectcharname { get; set; }
    public string server { get; set; }
    public int points { get; set; }
    public int credits { get; set; }
	public int leijicz { get; set; }
    public string key { get; set; }
    public string yaoqing { get; set; }
	
}
public class UserChar
{
    public string name { get; set; }
    public string server { get; set; }
}

public class LimitData
{
	public int stock { get; set; }
	public DateTime startdate { get; set; }
	public DateTime enddate { get; set; }
	public bool onlyone { get; set; }
}

public class ProductInfo
{
    public long salecode { get; set; }
    public byte type { get; set; }
    public string name { get; set; }
    public string desc { get; set; }
    public int classid { get; set; }
    public short count { get; set; }
    public int price { get; set; }
    public byte state { get; set; }
    public bool ishot { get; set; }
    public bool isCP { get; set; }
	public bool isLimit { get; set; }
    public string img { get; set; }
}


public class PageInfo
{

    public List<ProductInfo> InfoList { get; set; }
    public int PageCount { get; set; }

}

public class LevelRankInfo
{
    public string name { get; set; }
    public int clevel { get; set; }
	public int race { get; set; }
	public int level { get; set; }
    public int qq { get; set; }
}

public class SpendRankInfo
{
    public string name { get; set; }
    public int spend { get; set; }
}

public class NDRankInfo
{
    public string name { get; set; }
    public int count { get; set; }
}

public class KSRankInfo
{
    public string name { get; set; }
    public int count { get; set; }
    public int time { get; set; }
}

public class DataBase
{
    public static void TcpSendMsg(byte[] buf, byte[] msg)
    {
        TcpClient tcp = new TcpClient();
        tcp.SendTimeout = 50;
        try
        {
            tcp.Connect(new IPEndPoint(IPAddress.Parse("127.0.0.1"), 11200));
            byte[] _op = buf;
            byte[] _buf = _op.Concat(msg).ToArray();
            tcp.Client.Send(_buf);
        }
        catch
        {
            CloseUtil.Close(tcp);
        }
        CloseUtil.Close(tcp);
    }
    // 商城购买成功后通知服务端"该角色有新物件"，让 GameServer 立刻取单（不等轮询）
    public static void NotifyItemShop(string charname)
    {
        if (string.IsNullOrEmpty(charname)) return;
        try
        {
            byte[] buf = { 0xAA, 0x00, 0x00, 0x49, 0x00, 0x00, 0x00, 0x00, 0x64 };
            byte[] bname = System.Text.Encoding.GetEncoding("GB2312").GetBytes(charname);
            int len = Math.Min(255, bname.Length);
            byte[] msg = new byte[len + 1];
            msg[0] = (byte)len;
            Array.Copy(bname, 0, msg, 1, len);
            TcpSendMsg(buf, msg);
        }
        catch
        {
            // 通知失败不影响下单结果，服务端仍会在角色登录/轮询时发货
        }
    }
        // ===== 2026-12-03 设备记忆（Cookie 丢了也能免登录；同一 IP+UA 视为同一台机器） =====
    public static string DeviceKey()
    {
        string ip = "";
        string ua = "";
        try
        {
            HttpContext ctx = HttpContext.Current;
            ip = ctx.Request.ServerVariables["HTTP_X_FORWARDED_FOR"];
            if (!string.IsNullOrEmpty(ip)) ip = ip.Split(',')[0].Trim();
            if (string.IsNullOrEmpty(ip)) ip = ctx.Request.UserHostAddress;
            ua = ctx.Request.UserAgent;
        }
        catch (Exception) { }
        if (ip == null) ip = "";
        if (ua == null) ua = "";
        if (ua.Length > 150) ua = ua.Substring(0, 150);
        return md5has("g22dev|" + ip + "|" + ua);
    }

        public static string GetDeviceChar(string devkey)
    {
        if (string.IsNullOrEmpty(devkey)) return null;
        try
        {
            string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
            using (SqlConnection conn = new SqlConnection(connString))
            using (SqlCommand cmd = new SqlCommand("SELECT charname FROM web_device WHERE devkey=@k AND disabled=0", conn))
            {
                cmd.Parameters.AddWithValue("@k", devkey);
                conn.Open();
                object o = cmd.ExecuteScalar();
                if (o == null || o == DBNull.Value) return null;
                string s = o.ToString();
                return s.Length == 0 ? null : s;
            }
        }
        catch (Exception) { return null; }
    }

    public static void RememberDeviceChar(string account, string charname)
    {
        if (string.IsNullOrEmpty(account) || string.IsNullOrEmpty(charname)) return;
        try
        {
            string devkey = DeviceKey();
            string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
            using (SqlConnection conn = new SqlConnection(connString))
            using (SqlCommand cmd = new SqlCommand("UPDATE web_device SET charname=@c, account=@a, lastseen=GETDATE() WHERE devkey=@k AND disabled=0", conn))
            {
                cmd.Parameters.AddWithValue("@k", devkey);
                cmd.Parameters.AddWithValue("@a", account);
                cmd.Parameters.AddWithValue("@c", charname);
                conn.Open();
                cmd.ExecuteNonQuery();
            }
        }
        catch (Exception) { }
    }
public static string GetDeviceAccount(string devkey)
    {
        if (string.IsNullOrEmpty(devkey)) return null;
        try
        {
            string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
            using (SqlConnection conn = new SqlConnection(connString))
            using (SqlCommand cmd = new SqlCommand("SELECT account FROM web_device WHERE devkey=@k AND disabled=0 AND DATEDIFF(DAY,lastseen,GETDATE())<=90", conn))
            {
                cmd.Parameters.AddWithValue("@k", devkey);
                conn.Open();
                object o = cmd.ExecuteScalar();
                if (o == null || o == DBNull.Value) return null;
                using (SqlCommand up = new SqlCommand("UPDATE web_device SET lastseen=GETDATE() WHERE devkey=@k", conn))
                {
                    up.Parameters.AddWithValue("@k", devkey);
                    up.ExecuteNonQuery();
                }
                return o.ToString();
            }
        }
        catch (Exception) { return null; }
    }

    public static void RememberDevice(string account)
    {
        if (string.IsNullOrEmpty(account)) return;
        try
        {
            string devkey = DeviceKey();
            string ip = "";
            string ua = "";
            try
            {
                HttpContext ctx = HttpContext.Current;
                ip = ctx.Request.ServerVariables["HTTP_X_FORWARDED_FOR"];
                if (!string.IsNullOrEmpty(ip)) ip = ip.Split(',')[0].Trim();
                if (string.IsNullOrEmpty(ip)) ip = ctx.Request.UserHostAddress;
                ua = ctx.Request.UserAgent ?? "";
            }
            catch (Exception) { }
            if (ip == null) ip = "";
            if (ua.Length > 150) ua = ua.Substring(0, 150);

            string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
            using (SqlConnection conn = new SqlConnection(connString))
            {
                conn.Open();
                string old = null;
                using (SqlCommand q = new SqlCommand("SELECT account FROM web_device WHERE devkey=@k", conn))
                {
                    q.Parameters.AddWithValue("@k", devkey);
                    object o = q.ExecuteScalar();
                    if (o != null && o != DBNull.Value) old = o.ToString();
                }
                if (old == null)
                {
                    using (SqlCommand ins = new SqlCommand("INSERT INTO web_device(devkey,account,ip,ua,lastseen,binds,disabled) VALUES(@k,@a,@ip,@ua,GETDATE(),1,0)", conn))
                    {
                        ins.Parameters.AddWithValue("@k", devkey);
                        ins.Parameters.AddWithValue("@a", account);
                        ins.Parameters.AddWithValue("@ip", ip);
                        ins.Parameters.AddWithValue("@ua", ua);
                        ins.ExecuteNonQuery();
                    }
                }
                else if (old != account)
                {
                    using (SqlCommand up = new SqlCommand("UPDATE web_device SET disabled=1,lastseen=GETDATE(),ip=@ip,ua=@ua WHERE devkey=@k", conn))
                    {
                        up.Parameters.AddWithValue("@k", devkey);
                        up.Parameters.AddWithValue("@ip", ip);
                        up.Parameters.AddWithValue("@ua", ua);
                        up.ExecuteNonQuery();
                    }
                }
                else
                {
                    using (SqlCommand up = new SqlCommand("UPDATE web_device SET lastseen=GETDATE(),ip=@ip,ua=@ua WHERE devkey=@k", conn))
                    {
                        up.Parameters.AddWithValue("@k", devkey);
                        up.Parameters.AddWithValue("@ip", ip);
                        up.Parameters.AddWithValue("@ua", ua);
                        up.ExecuteNonQuery();
                    }
                }
            }
        }
        catch (Exception) { }
    }
public static string md5has(string tbPass)
    {
        byte[] result = Encoding.Default.GetBytes(tbPass.Trim());
        MD5 md5 = new MD5CryptoServiceProvider();
        byte[] output = md5.ComputeHash(result);
        string tbMd5pass = "";
        tbMd5pass = BitConverter.ToString(output).Replace("-", "");
        return tbMd5pass;
    }
    public static UserInfo GetUserInfo(string _id, string _pas)
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        SqlConnection connection = null;
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        SqlDataReader reader = null;
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = "Web_SelectUserInfoByPassword";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@account", SqlDbType.NVarChar,50).Value = _id;
            command.Parameters.Add("@password", SqlDbType.NVarChar,50).Value = _pas;
            reader = command.ExecuteReader();
            if (reader.HasRows)
            {
                UserInfo _userInfo = new UserInfo();
                if (reader.Read())
                {
                    _userInfo.account = reader.GetString(0);
                    _userInfo.password = reader.GetString(1);
                    _userInfo.points = !reader.IsDBNull(2) ? reader.GetInt32(2) : 0;
                    _userInfo.credits = !reader.IsDBNull(3) ? reader.GetInt32(3) : 0;
					_userInfo.leijicz = !reader.IsDBNull(4) ? reader.GetInt32(4) : 0;
                    return _userInfo;
                }
            }
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(reader);
            CloseUtil.Close(connection);
        }
        return null;
    }
	
	public static UserInfo GetUserInfoByUserid(string _id)
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        SqlConnection connection = null;
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        SqlDataReader reader = null;
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = "Web_GetUserInfoByUserID";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@account", SqlDbType.NVarChar,50).Value = _id;
            reader = command.ExecuteReader();
            if (reader.HasRows)
            {
                UserInfo _userInfo = new UserInfo();
                if (reader.Read())
                {
                    _userInfo.account = reader.GetString(0);
                    _userInfo.password = reader.GetString(1);
                    _userInfo.points = !reader.IsDBNull(2) ? reader.GetInt32(2) : 0;
                    _userInfo.credits = !reader.IsDBNull(3) ? reader.GetInt32(3) : 0;
					_userInfo.leijicz = !reader.IsDBNull(4) ? reader.GetInt32(4) : 0;
                    return _userInfo;
                }
            }
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(reader);
            CloseUtil.Close(connection);
        }
        return null;
    }
	public static string GetUserSession(string account)
	{
		string connString = System.Configuration.ConfigurationManager.ConnectionStrings["MabiDB"].ConnectionString;
		SqlConnection sqlConnection = null;
		try
		{
			sqlConnection = new SqlConnection(connString);
			sqlConnection.Open();
		}
		catch (Exception)
		{
		}
		try
		{
			SqlCommand sqlCommand = new SqlCommand();
			sqlCommand.CommandText = "SELECT TOP 1 session FROM account_session WHERE account=@account";
			sqlCommand.CommandType = CommandType.Text;
			sqlCommand.Connection = sqlConnection;
			sqlCommand.Parameters.Add("@account", SqlDbType.NVarChar, 32).Value = account;
			object obj = sqlCommand.ExecuteScalar();
			if (obj != null && !Convert.IsDBNull(obj))
			{
				return obj.ToString();
			}
		}
		catch (Exception)
		{
		}
		finally
		{
			CloseUtil.Close(sqlConnection);
		}
		return "";
	}

    public static List<UserChar> GetUserChar(string id, string server)
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        SqlConnection connection = null;
        List<UserChar> _userCharList = new List<UserChar>();
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        SqlDataReader reader = null;
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = "Web_GetUserChar";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@account", SqlDbType.NVarChar,50).Value = id;
            command.Parameters.Add("@server", SqlDbType.NVarChar,128).Value = server;
            reader = command.ExecuteReader();
            if (reader.HasRows)
            {
                while (reader.Read())
                {
                    UserChar _userChar = new UserChar();
                    _userChar.name = reader.GetString(0);
                    _userChar.server = reader.GetString(1);
                    _userCharList.Add(_userChar);
                }
            }
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(reader);
            CloseUtil.Close(connection);
        }
        return _userCharList;
    }
    
	public static int Sql(string sSql)
	{
	    int srcLen, decLen = 0;
	    sSql = sSql.ToLower().Trim();
	    srcLen = sSql.Length;
	    sSql = sSql.Replace("exec","");
	    sSql = sSql.Replace("delete","");
	    sSql = sSql.Replace("master","");
	    sSql = sSql.Replace("truncate","");
	    sSql = sSql.Replace("declare","");
	    sSql = sSql.Replace("create","");
	    sSql = sSql.Replace("'","''");
	    sSql = sSql.Replace("and","");
	    sSql = sSql.Replace("or","");
	    sSql = sSql.Replace("xp_","no");
	    decLen = sSql.Length;
	    if(srcLen == decLen)
	    {
	    return 0;
	    }
	    else 
	    {
	    return 1;      
	    }    
	}
	
    public static ProductInfo GetProductInfo(long salecode = 0)
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        SqlConnection connection = null;
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        SqlDataReader reader = null;
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = "Web_GetProductInfo";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@salecode", SqlDbType.BigInt).Value = salecode;
            reader = command.ExecuteReader();
            if (reader.HasRows)
            {
                ProductInfo _productInfo = new ProductInfo();
                if (reader.Read())
                {
                    _productInfo.salecode = reader.GetInt64(0);
                    _productInfo.type = reader.GetByte(1);
                    _productInfo.name = reader.GetString(2);
                    _productInfo.desc = reader.GetString(3);
                    _productInfo.classid = reader.GetInt32(4);
                    _productInfo.count = reader.GetInt16(5);
                    _productInfo.price = reader.GetInt32(6);
                    _productInfo.state = reader.GetByte(7);
                    _productInfo.ishot = reader.GetBoolean(8);
                    _productInfo.isCP = reader.GetBoolean(9);
			_productInfo.isLimit = reader.GetBoolean(10);
                    _productInfo.img = !reader.IsDBNull(11) ? reader.GetString(11) : "";
                    return _productInfo;
                }
            }
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(reader);
            CloseUtil.Close(connection);
        }
        return null;
    }
	
	
	public static LimitData GetProductLimitData(long salecode = 0)
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        SqlConnection connection = null;
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        SqlDataReader reader = null;
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = "Web_GetProductLimitData";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@salecode", SqlDbType.BigInt).Value = salecode;
            reader = command.ExecuteReader();
            if (reader.HasRows)
            {
                LimitData _limitData = new LimitData();
                if (reader.Read())
                {
                    _limitData.stock =  reader.GetInt32(0);
			_limitData.startdate = reader.GetDateTime(1);
                    _limitData.enddate = reader.GetDateTime(2);
			_limitData.onlyone = reader.GetBoolean(3);
                    return _limitData;
                }
            }
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(reader);
            CloseUtil.Close(connection);
        }
        return null;
    }
	
	
    public static PageInfo GetPageInfo(byte type = 1, int page = 1, bool ishot = false, bool isCP = false, bool isLimit = false)
    {
        PageInfo _pageInfo = new PageInfo();
        _pageInfo.InfoList = new List<ProductInfo>();
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        SqlConnection connection = null;
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        SqlDataReader reader = null;
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = "Web_SelectPageInfo";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@ProductType", SqlDbType.TinyInt).Value = type;
            command.Parameters.Add("@Page", SqlDbType.Int).Value = page;
            command.Parameters.Add("@ishot", SqlDbType.Bit).Value = ishot;
            command.Parameters.Add("@iscp", SqlDbType.Bit).Value = isCP;
			command.Parameters.Add("@islimit", SqlDbType.Bit).Value = isLimit;
            command.Parameters.Add("@RowCnt", SqlDbType.Int).Direction = ParameterDirection.Output;
            reader = command.ExecuteReader();
            if (reader.HasRows)
            {
                while (reader.Read())
                {
                    ProductInfo _productInfo = new ProductInfo();
                    _productInfo.salecode = reader.GetInt64(0);
                    _productInfo.type = reader.GetByte(1);
                    _productInfo.name = reader.GetString(2);
                    _productInfo.classid = reader.GetInt32(3);
                    _productInfo.count = reader.GetInt16(4);
                    _productInfo.price = reader.GetInt32(5);
                    _productInfo.state = reader.GetByte(6);
                    _productInfo.ishot = reader.GetBoolean(7);
                    _productInfo.isCP = reader.GetBoolean(8);
					_productInfo.isLimit = reader.GetBoolean(9);
                    _productInfo.img = !reader.IsDBNull(10) ? reader.GetString(10) : "";
                    _pageInfo.InfoList.Add(_productInfo);
                }
                CloseUtil.Close(reader);
                if (command.Parameters[5].Value != null)
                    _pageInfo.PageCount = (int)Math.Ceiling(Convert.ToInt32(command.Parameters[5].Value) / 12.0);
            }
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(reader);
            CloseUtil.Close(connection);
        }
        return _pageInfo;
    }

    /// <summary>召唤口哨列表（type=8），分页规格与宠物卡片一致</summary>
    public static PageInfo GetWhistlePageInfo(int page = 1)
    {
        PageInfo _pageInfo = new PageInfo();
        _pageInfo.InfoList = new List<ProductInfo>();
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        SqlConnection connection = null;
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {
        }
        SqlDataReader reader = null;
        SqlCommand command = new SqlCommand();
        try
        {
            command.CommandText = "Web_SelectWhistlePage";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@Page", SqlDbType.Int).Value = page;
            command.Parameters.Add("@RowCnt", SqlDbType.Int).Direction = ParameterDirection.Output;
            reader = command.ExecuteReader();
            if (reader.HasRows)
            {
                while (reader.Read())
                {
                    ProductInfo _productInfo = new ProductInfo();
                    _productInfo.salecode = reader.GetInt64(0);
                    _productInfo.type = reader.GetByte(1);
                    _productInfo.name = reader.GetString(2);
                    _productInfo.classid = reader.GetInt32(3);
                    _productInfo.count = reader.GetInt16(4);
                    _productInfo.price = reader.GetInt32(5);
                    _productInfo.state = reader.GetByte(6);
                    _productInfo.ishot = reader.GetBoolean(7);
                    _productInfo.isCP = reader.GetBoolean(8);
                    _productInfo.isLimit = reader.GetBoolean(9);
                    _productInfo.img = !reader.IsDBNull(10) ? reader.GetString(10) : "";
                    _pageInfo.InfoList.Add(_productInfo);
                }
            }
            CloseUtil.Close(reader);
            if (command.Parameters[1].Value != null && command.Parameters[1].Value != DBNull.Value)
                _pageInfo.PageCount = (int)Math.Ceiling(Convert.ToInt32(command.Parameters[1].Value) / 12.0);
        }
        catch (Exception exception2)
        {
        }
        finally
        {
            CloseUtil.Close(reader);
            CloseUtil.Close(connection);
        }
        return _pageInfo;
    }

    public static int BuyItem(string id, string pas, long salecode, string buytype, short buycount, string charactername, string receivername, string server)
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        SqlConnection connection = null;
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = "Web_BuyItem";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@id", SqlDbType.NVarChar, 50).Value = id;
            command.Parameters.Add("@pas", SqlDbType.NVarChar, 50).Value = pas;
            command.Parameters.Add("@salecode", SqlDbType.BigInt).Value = salecode;
            command.Parameters.Add("@btype", SqlDbType.VarChar,1).Value = buytype;
            command.Parameters.Add("@buycount", SqlDbType.SmallInt).Value = buycount;
            command.Parameters.Add("@charactername", SqlDbType.NVarChar, 32).Value = charactername;
            command.Parameters.Add("@receivername", SqlDbType.NVarChar, 32).Value = receivername;
            command.Parameters.Add("@server", SqlDbType.NVarChar, 50).Value = server;
            object returnValue  = command.ExecuteScalar();
            if (returnValue != null)
                return (Convert.ToInt32(returnValue));
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(connection);
        }
        return 0;
    }
	
    public static int BuyItemCP(string id, string pas, long salecode, string buytype, short buycount, string charactername, string receivername, string server)
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        SqlConnection connection = null;
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = "Web_BuyItemCP";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@id", SqlDbType.NVarChar, 50).Value = id;
            command.Parameters.Add("@pas", SqlDbType.NVarChar, 50).Value = pas;
            command.Parameters.Add("@salecode", SqlDbType.BigInt).Value = salecode;
            command.Parameters.Add("@btype", SqlDbType.VarChar, 1).Value = buytype;
            command.Parameters.Add("@buycount", SqlDbType.SmallInt).Value = buycount;
            command.Parameters.Add("@charactername", SqlDbType.NVarChar, 32).Value = charactername;
            command.Parameters.Add("@receivername", SqlDbType.NVarChar, 32).Value = receivername;
            command.Parameters.Add("@server", SqlDbType.NVarChar, 50).Value = server;
            object returnValue = command.ExecuteScalar();
            if (returnValue != null)
                return (Convert.ToInt32(returnValue));
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(connection);
        }
        return 0;
    }

    // 判断 classid 是否为宠物种族号（webshop.dbo.petrace，535 个种族）。
    // 宠物类商品有两条发货通道：
    //   classid 是种族号        -> BuyPetCard，写 mabi_shop.shop_petcard，游戏端直接建宠物（status=2 已实测能发）
    //   classid 是口哨/宠物卡道具 -> BuyItem，发道具给玩家自己召唤
    // 结果缓存 5 分钟，避免每次购买都查库。
    private static HashSet<int> _petRaceCache = null;
    private static DateTime _petRaceCacheAt = DateTime.MinValue;
    public static bool IsPetRace(int classid)
    {
        if (_petRaceCache == null || (DateTime.Now - _petRaceCacheAt).TotalMinutes > 5)
        {
            HashSet<int> set = new HashSet<int>();
            try
            {
                string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
                using (SqlConnection connection = new SqlConnection(connString))
                {
                    connection.Open();
                    using (SqlCommand cmd = new SqlCommand("SELECT raceid FROM dbo.petrace", connection))
                    using (SqlDataReader dr = cmd.ExecuteReader())
                    {
                        while (dr.Read())
                        {
                            if (!dr.IsDBNull(0)) set.Add(dr.GetInt32(0));
                        }
                    }
                }
            }
            catch (Exception) { }
            _petRaceCache = set;
            _petRaceCacheAt = DateTime.Now;
        }
        return _petRaceCache.Contains(classid);
    }

    public static int BuyPetCard(string id, string pas, long salecode, string buytype, short buycount, string charactername, string receivername, string server)
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        SqlConnection connection = null;
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = "Web_BuyPetCard";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@id", SqlDbType.NVarChar, 50).Value = id;
            command.Parameters.Add("@pas", SqlDbType.NVarChar, 50).Value = pas;
            command.Parameters.Add("@salecode", SqlDbType.BigInt).Value = salecode;
            command.Parameters.Add("@btype", SqlDbType.VarChar, 1).Value = buytype;
            command.Parameters.Add("@buycount", SqlDbType.SmallInt).Value = buycount;
            command.Parameters.Add("@charactername", SqlDbType.NVarChar, 32).Value = charactername;
            command.Parameters.Add("@receivername", SqlDbType.NVarChar, 32).Value = receivername;
            command.Parameters.Add("@server", SqlDbType.NVarChar, 50).Value = server;
            object returnValue = command.ExecuteScalar();
            if (returnValue != null)
                return (Convert.ToInt32(returnValue));
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(connection);
        }
        return 0;
    }

    public static int BuyPetCardCP(string id, string pas, long salecode, string buytype, short buycount, string charactername, string receivername, string server)
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        SqlConnection connection = null;
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = "Web_BuyPetCardCP";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@id", SqlDbType.NVarChar, 50).Value = id;
            command.Parameters.Add("@pas", SqlDbType.NVarChar, 50).Value = pas;
            command.Parameters.Add("@salecode", SqlDbType.BigInt).Value = salecode;
            command.Parameters.Add("@btype", SqlDbType.VarChar, 1).Value = buytype;
            command.Parameters.Add("@buycount", SqlDbType.SmallInt).Value = buycount;
            command.Parameters.Add("@charactername", SqlDbType.NVarChar, 32).Value = charactername;
            command.Parameters.Add("@receivername", SqlDbType.NVarChar, 32).Value = receivername;
            command.Parameters.Add("@server", SqlDbType.NVarChar, 50).Value = server;
            object returnValue = command.ExecuteScalar();
            if (returnValue != null)
                return (Convert.ToInt32(returnValue));
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(connection);
        }
        return 0;
    }

    public static int BuyCharacterCard(string id, string pas, long salecode, string buytype, short buycount, string charactername, string receivername, string server)
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        SqlConnection connection = null;
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = "Web_BuyCharacterCard";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@id", SqlDbType.NVarChar, 50).Value = id;
            command.Parameters.Add("@pas", SqlDbType.NVarChar, 50).Value = pas;
            command.Parameters.Add("@salecode", SqlDbType.BigInt).Value = salecode;
            command.Parameters.Add("@btype", SqlDbType.VarChar, 1).Value = buytype;
            command.Parameters.Add("@buycount", SqlDbType.SmallInt).Value = buycount;
            command.Parameters.Add("@charactername", SqlDbType.NVarChar, 32).Value = charactername;
            command.Parameters.Add("@receivername", SqlDbType.NVarChar, 32).Value = receivername;
            command.Parameters.Add("@server", SqlDbType.NVarChar, 50).Value = server;
            object returnValue = command.ExecuteScalar();
            if (returnValue != null)
                return (Convert.ToInt32(returnValue));
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(connection);
        }
        return 0;
    }

    public static int BuyCharacterCardCP(string id, string pas, long salecode, string buytype, short buycount, string charactername, string receivername, string server)
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        SqlConnection connection = null;
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = "Web_BuyCharacterCardCP";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@id", SqlDbType.NVarChar, 50).Value = id;
            command.Parameters.Add("@pas", SqlDbType.NVarChar, 50).Value = pas;
            command.Parameters.Add("@salecode", SqlDbType.BigInt).Value = salecode;
            command.Parameters.Add("@btype", SqlDbType.VarChar, 1).Value = buytype;
            command.Parameters.Add("@buycount", SqlDbType.SmallInt).Value = buycount;
            command.Parameters.Add("@charactername", SqlDbType.NVarChar, 32).Value = charactername;
            command.Parameters.Add("@receivername", SqlDbType.NVarChar, 32).Value = receivername;
            command.Parameters.Add("@server", SqlDbType.NVarChar, 50).Value = server;
            object returnValue = command.ExecuteScalar();
            if (returnValue != null)
                return (Convert.ToInt32(returnValue));
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(connection);
        }
        return 0;
    }
	
	public static int BuyVIP(string id, string pas, long salecode, string buytype, short buycount, string charactername, string receivername, string server)
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        SqlConnection connection = null;
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = "Web_BuyVIP";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@id", SqlDbType.NVarChar, 50).Value = id;
            command.Parameters.Add("@pas", SqlDbType.NVarChar, 50).Value = pas;
            command.Parameters.Add("@salecode", SqlDbType.BigInt).Value = salecode;
            command.Parameters.Add("@btype", SqlDbType.VarChar, 1).Value = buytype;
            command.Parameters.Add("@buycount", SqlDbType.SmallInt).Value = buycount;
            command.Parameters.Add("@charactername", SqlDbType.NVarChar, 32).Value = charactername;
            command.Parameters.Add("@receivername", SqlDbType.NVarChar, 32).Value = receivername;
            command.Parameters.Add("@server", SqlDbType.NVarChar, 50).Value = server;
            object returnValue = command.ExecuteScalar();
            if (returnValue != null)
                return (Convert.ToInt32(returnValue));
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(connection);
        }
        return 0;
    }



    public static void updateYqjl(string _account, string _name)
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        SqlConnection connection = null;
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = "updateYqjl";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@account", SqlDbType.NVarChar, 20).Value = _account;
            command.Parameters.Add("@charname", SqlDbType.NVarChar, 50).Value = _name;
            command.ExecuteNonQuery();
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(connection);
        }
    }

    public static List<string> selectYcoupon(string _account, bool _isby)
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
        SqlConnection connection = null;
        List<string> coupons = new List<string>();
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        SqlDataReader reader = null;
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = "selectYcoupon";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@account", SqlDbType.NVarChar, 20).Value = _account;
            command.Parameters.Add("@isby", SqlDbType.Bit).Value = _isby;
            reader = command.ExecuteReader();
            if (reader.HasRows)
            {
                while (reader.Read())
                {
                    coupons.Add(reader.GetString(0));
                }
            }
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(reader);
            CloseUtil.Close(connection);
        }
        return coupons;
    }

	public static List<LevelRankInfo> GetLevelRankInfo_top50()
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["web"].ConnectionString;
        SqlConnection connection = null;
        List<LevelRankInfo> L_levelRankinfo = new List<LevelRankInfo>();
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        SqlDataReader reader = null;
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = string.Format("select top 50 name, cumulatedlevel from levelranktemp order by cumulatedlevel desc");
            command.CommandType = CommandType.Text;
            command.Connection = connection;
            reader = command.ExecuteReader();
            if (reader.HasRows)
            {
                while (reader.Read())
                {
                    LevelRankInfo _userlevelrankinfo = new LevelRankInfo();
                    _userlevelrankinfo.name = reader.GetString(0);
                    _userlevelrankinfo.clevel = reader.GetInt32(1);
                    L_levelRankinfo.Add(_userlevelrankinfo);
                }
            }
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            if (reader != null) // 先判空再关闭
                CloseUtil.Close(reader);
			if (connection != null) // 先判空再关闭
                CloseUtil.Close(connection);
        }
        return L_levelRankinfo;
    }

	public static List<SpendRankInfo> GetSpendRankInfo_top50()
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["web"].ConnectionString;
        SqlConnection connection = null;
        List<SpendRankInfo> L_spendRankinfo = new List<SpendRankInfo>();
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        SqlDataReader reader = null;
        try
        {
            SqlCommand command = new SqlCommand();
            command.CommandText = string.Format("select top 50 name, spend from spendranktemp order by spend desc");
            command.CommandType = CommandType.Text;
            command.Connection = connection;
            reader = command.ExecuteReader();
            if (reader.HasRows)
            {
                while (reader.Read())
                {
                    SpendRankInfo _userspendrankinfo = new SpendRankInfo();
                    _userspendrankinfo.name = reader.GetString(0);
                    _userspendrankinfo.spend = reader.GetInt32(1);
                    L_spendRankinfo.Add(_userspendrankinfo);
                }
            }
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(reader);
            CloseUtil.Close(connection);
        }
        return L_spendRankinfo;
    }
	
	public static List<NDRankInfo> GetWSrank_top50()
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["web"].ConnectionString;
        SqlConnection connection = null;
        List<NDRankInfo> L_NDRankinfo = new List<NDRankInfo>();
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        SqlDataReader reader = null;
        try
        {
			SqlCommand command = new SqlCommand();
			command.CommandText = "GetWSrank";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            reader = command.ExecuteReader();

            if (reader.HasRows)
            {
                while (reader.Read())
                {
                    NDRankInfo _userndrankinfo = new NDRankInfo();
                    _userndrankinfo.name = reader.GetString(0);
                    _userndrankinfo.count = reader.GetInt32(1);
                    L_NDRankinfo.Add(_userndrankinfo);
                }
            }
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(reader);
            CloseUtil.Close(connection);
        }
        return L_NDRankinfo;
    }
	
	public static List<KSRankInfo> GetKSrank_top10()
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["web"].ConnectionString;
        SqlConnection connection = null;
        List<KSRankInfo> K_NDRankinfo = new List<KSRankInfo>();
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        SqlDataReader reader = null;
        try
        {
			SqlCommand command = new SqlCommand();
			command.CommandText = "GetKSrank";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            reader = command.ExecuteReader();

            if (reader.HasRows)
            {
                while (reader.Read())
                {
                    KSRankInfo _userksrankinfo = new KSRankInfo();
                    _userksrankinfo.name = reader.GetString(0);
                    _userksrankinfo.count = reader.GetInt32(1);
                    _userksrankinfo.time = reader.GetInt32(2);
                    K_NDRankinfo.Add(_userksrankinfo);
                }
            }
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(reader);
            CloseUtil.Close(connection);
        }
        return K_NDRankinfo;
    }
	
	public static string GetLevelRankUpdateTime(string ranktype)
    {
        string connString = System.Configuration.ConfigurationManager.ConnectionStrings["web"].ConnectionString;
        SqlConnection connection = null;
        try
        {
            connection = new SqlConnection(connString);
            connection.Open();
        }
        catch (Exception exception)
        {

        }
        SqlDataReader reader = null;
        try
        {
            SqlCommand command = new SqlCommand();
			command.CommandText = "GetUpdateTime";
            command.CommandType = CommandType.StoredProcedure;
            command.Connection = connection;
            command.Parameters.Add("@ranktype", SqlDbType.NVarChar, 50).Value = ranktype;
            command.Connection = connection;
            object returnValue = command.ExecuteScalar();
            if (returnValue != null)
                return returnValue.ToString();
        }
        catch (Exception exception2)
        {

        }
        finally
        {
            CloseUtil.Close(connection);
        }
        return "";
	}
	


	// ===== 以下三个方法补自旧版（bdchar / CharConfirm / qiandao 页依赖）=====
	public static string CheckCharName(string account, string bdname)
	{
		return CallScalarProc("Web_CheckChar", "@account", account, "@CharName", bdname);
	}

	public static string BDChar(string account, string bdchar)
	{
		return CallScalarProc("Web_BDChar", "@account", account, "@bdchar", bdchar);
	}

	public static string QianDao(string account)
	{
		return CallScalarProc("Web_GetFuli", "@account", account, null, null);
	}

	private static string CallScalarProc(string procName, string p1Name, string p1Value, string p2Name, string p2Value)
	{
		string connString = System.Configuration.ConfigurationManager.ConnectionStrings["webshop"].ConnectionString;
		SqlConnection sqlConnection = null;
		try { sqlConnection = new SqlConnection(connString); sqlConnection.Open(); }
		catch (Exception) { }
		try
		{
			SqlCommand sqlCommand = new SqlCommand();
			sqlCommand.CommandText = procName;
			sqlCommand.CommandType = CommandType.StoredProcedure;
			sqlCommand.Connection = sqlConnection;
			sqlCommand.Parameters.Add(p1Name, SqlDbType.NVarChar, 50).Value = p1Value;
			if (p2Name != null) sqlCommand.Parameters.Add(p2Name, SqlDbType.NVarChar, 50).Value = p2Value;
			object obj = sqlCommand.ExecuteScalar();
			if (obj != null && !Convert.IsDBNull(obj)) return obj.ToString();
		}
		catch (Exception) { }
		finally { CloseUtil.Close(sqlConnection); }
		return "";
	}

	// ===== GuestBook backend (added 2026-11-30, rebuilt because original package shipped without it) =====
	private static int EnsureGuestBookId(string server, string account, SqlConnection conn)
	{
		SqlCommand sel = new SqlCommand("SELECT TOP 1 ID FROM GuestBook WHERE Server=@s AND Account=@a", conn);
		sel.Parameters.Add("@s", SqlDbType.NVarChar, 128).Value = server;
		sel.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = account;
		object found = sel.ExecuteScalar();
		if (found != null && !Convert.IsDBNull(found)) { return Convert.ToInt32(found); }
		SqlCommand ins = new SqlCommand("INSERT INTO GuestBook(Server, Account, Msg, valid) VALUES(@s, @a, @m, 1); SELECT SCOPE_IDENTITY()", conn);
		ins.Parameters.Add("@s", SqlDbType.NVarChar, 128).Value = server;
		ins.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = account;
		ins.Parameters.Add("@m", SqlDbType.NVarChar, 1000).Value = "";
		object created = ins.ExecuteScalar();
		if (created != null && !Convert.IsDBNull(created)) { return Convert.ToInt32(created); }
		return 0;
	}
	public static string GetAccountForName(string server, string charName)
	{
		string account = null;
		string connString = System.Configuration.ConfigurationManager.ConnectionStrings["MabiDB"].ConnectionString;
		SqlConnection conn = null;
		try
		{
			conn = new SqlConnection(connString);
			conn.Open();
			SqlCommand cmd = new SqlCommand("SELECT TOP 1 a.id FROM account_character_ref a INNER JOIN Character c ON a.characterid = c.id WHERE c.name = @n AND UPPER(a.server) = UPPER(@s)", conn);
			cmd.Parameters.Add("@n", SqlDbType.NVarChar, 128).Value = charName;
			cmd.Parameters.Add("@s", SqlDbType.NVarChar, 128).Value = server;
			object obj = cmd.ExecuteScalar();
			if (obj != null && !Convert.IsDBNull(obj)) { account = Convert.ToString(obj); }
			if (account == null)
			{
				SqlCommand cmd2 = new SqlCommand("SELECT TOP 1 id FROM account_character_ref WHERE charactername = @n AND UPPER(server) = UPPER(@s)", conn);
				cmd2.Parameters.Add("@n", SqlDbType.NVarChar, 128).Value = charName;
				cmd2.Parameters.Add("@s", SqlDbType.NVarChar, 128).Value = server;
				object obj2 = cmd2.ExecuteScalar();
				if (obj2 != null && !Convert.IsDBNull(obj2)) { account = Convert.ToString(obj2); }
			}
		}
		catch (Exception) { }
		finally { CloseUtil.Close(conn); }
		return account;
	}
	public static VisitorBoardInfo GetGuestBook(string server, string account, int page, int row)
	{
		if (page < 1) { page = 1; }
		if (row < 1) { row = 10; }
		VisitorBoardInfo board = new VisitorBoardInfo();
		board.Greetings_text = "";
		board.notes = new List<Note>();
		board.current = page;
		board.max = 1;
		board.notenum = 0;
		string connString = System.Configuration.ConfigurationManager.ConnectionStrings["MabiDB"].ConnectionString;
		SqlConnection conn = null;
		try
		{
			conn = new SqlConnection(connString);
			conn.Open();
			SqlCommand cmd1 = new SqlCommand("SELECT TOP 1 Msg FROM GuestBook WHERE Server=@s AND Account=@a", conn);
			cmd1.Parameters.Add("@s", SqlDbType.NVarChar, 128).Value = server;
			cmd1.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = account;
			object greet = cmd1.ExecuteScalar();
			if (greet != null && !Convert.IsDBNull(greet)) { board.Greetings_text = Convert.ToString(greet); }

			SqlCommand cmd2 = new SqlCommand("SELECT COUNT(*) FROM GuestBookComment WHERE Server=@s AND Account=@a AND Depth=0", conn);
			cmd2.Parameters.Add("@s", SqlDbType.NVarChar, 128).Value = server;
			cmd2.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = account;
			object cnt = cmd2.ExecuteScalar();
			if (cnt != null && !Convert.IsDBNull(cnt)) { board.notenum = Convert.ToInt32(cnt); }
			board.max = (board.notenum + row - 1) / row;
			if (board.max < 1) { board.max = 1; }
			if (board.current > board.max) { board.current = board.max; }

			int fromRow = (board.current - 1) * row + 1;
			int toRow = board.current * row;
			SqlCommand cmd3 = new SqlCommand("SELECT Sn, Name, Writedate, Type, Msg, ReplyNum FROM (SELECT Sn, Name, Writedate, Type, Msg, ReplyNum, ROW_NUMBER() OVER (ORDER BY Sn DESC) AS rn FROM GuestBookComment WHERE Server=@s AND Account=@a AND Depth=0) t WHERE rn BETWEEN @f AND @t ORDER BY Sn DESC", conn);
			cmd3.Parameters.Add("@s", SqlDbType.NVarChar, 128).Value = server;
			cmd3.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = account;
			cmd3.Parameters.Add("@f", SqlDbType.Int).Value = fromRow;
			cmd3.Parameters.Add("@t", SqlDbType.Int).Value = toRow;
			using (SqlDataReader reader = cmd3.ExecuteReader())
			{
				while (reader.Read())
				{
					Note note = new Note();
					note.id = Convert.ToInt64(reader["Sn"]);
					note.time = Convert.ToInt64(reader["Writedate"]);
					note.numreply = Convert.ToInt32(reader["ReplyNum"]);
					note.name = Convert.ToString(reader["Name"]);
					note._private = Convert.ToBoolean(reader["Type"]);
					note.text = Convert.ToString(reader["Msg"]);
					note.visitorReplys = new List<Note>();
					board.notes.Add(note);
				}
			}
		}
		catch (Exception) { }
		finally { CloseUtil.Close(conn); }
		return board;
	}

	public static void GuestBook_Prs(string _Server, string _HouseAccount, string _ViewName, string _ViewAccount, long _Wdate, byte _GType, string _Msg, long _Parent, long _EditSn, long _DelSn, byte _GreetingEdit)
	{
		string connString = System.Configuration.ConfigurationManager.ConnectionStrings["MabiDB"].ConnectionString;
		SqlConnection conn = null;
		try
		{
			conn = new SqlConnection(connString);
			conn.Open();
			int bookId = EnsureGuestBookId(_Server, _HouseAccount, conn);
			if (_GreetingEdit == 1)
			{
				SqlCommand cmdG = new SqlCommand("UPDATE GuestBook SET Msg=@m WHERE Server=@s AND Account=@a", conn);
				cmdG.Parameters.Add("@m", SqlDbType.NVarChar, 1000).Value = (_Msg == null ? "" : _Msg);
				cmdG.Parameters.Add("@s", SqlDbType.NVarChar, 128).Value = _Server;
				cmdG.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = _HouseAccount;
				if (cmdG.ExecuteNonQuery() == 0)
				{
					SqlCommand cmdI = new SqlCommand("INSERT INTO GuestBook(Server, Account, Msg, valid) VALUES(@s, @a, @m, 1)", conn);
					cmdI.Parameters.Add("@s", SqlDbType.NVarChar, 128).Value = _Server;
					cmdI.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = _HouseAccount;
					cmdI.Parameters.Add("@m", SqlDbType.NVarChar, 1000).Value = (_Msg == null ? "" : _Msg);
					cmdI.ExecuteNonQuery();
				}
			}
			if (_DelSn > 0)
			{
				SqlCommand cmdD = new SqlCommand("DELETE FROM GuestBookComment WHERE Sn=@sn OR Thread=@sn", conn);
				cmdD.Parameters.Add("@sn", SqlDbType.BigInt).Value = _DelSn;
				cmdD.ExecuteNonQuery();
			}
			if (_EditSn > 0)
			{
				SqlCommand cmdE = new SqlCommand("UPDATE GuestBookComment SET Msg=@m, Type=@ty WHERE Sn=@sn", conn);
				cmdE.Parameters.Add("@m", SqlDbType.NVarChar, 1000).Value = (_Msg == null ? "" : _Msg);
				cmdE.Parameters.Add("@ty", SqlDbType.Bit).Value = (_GType == 1);
				cmdE.Parameters.Add("@sn", SqlDbType.BigInt).Value = _EditSn;
				cmdE.ExecuteNonQuery();
			}
			if (_GreetingEdit != 1 && _EditSn <= 0 && _DelSn <= 0)
			{
				if (_Parent > 0)
				{
					SqlCommand cmdR = new SqlCommand("INSERT INTO GuestBookComment(ID, Server, Account, Name, Thread, Depth, Writedate, Type, Msg, ReplyNum, Realdate) VALUES(@bid, @s, @a, @n, @th, 1, @w, @ty, @m, 0, GETDATE()); UPDATE GuestBookComment SET ReplyNum=ReplyNum+1 WHERE Sn=@th", conn);
					cmdR.Parameters.Add("@s", SqlDbType.NVarChar, 128).Value = _Server;
					cmdR.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = _HouseAccount;
					cmdR.Parameters.Add("@n", SqlDbType.NVarChar, 32).Value = _ViewName;
					cmdR.Parameters.Add("@bid", SqlDbType.Int).Value = bookId;
					cmdR.Parameters.Add("@th", SqlDbType.BigInt).Value = _Parent;
					cmdR.Parameters.Add("@w", SqlDbType.BigInt).Value = _Wdate;
					cmdR.Parameters.Add("@ty", SqlDbType.Bit).Value = (_GType == 1);
					cmdR.Parameters.Add("@m", SqlDbType.NVarChar, 1000).Value = (_Msg == null ? "" : _Msg);
					cmdR.ExecuteNonQuery();
				}
				else
				{
					SqlCommand cmdN = new SqlCommand("INSERT INTO GuestBookComment(ID, Server, Account, Name, Thread, Depth, Writedate, Type, Msg, ReplyNum, Realdate) VALUES(@bid, @s, @a, @n, 0, 0, @w, @ty, @m, 0, GETDATE()); UPDATE GuestBookComment SET Thread=SCOPE_IDENTITY() WHERE Sn=SCOPE_IDENTITY()", conn);
					cmdN.Parameters.Add("@s", SqlDbType.NVarChar, 128).Value = _Server;
					cmdN.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = _HouseAccount;
					cmdN.Parameters.Add("@n", SqlDbType.NVarChar, 32).Value = _ViewName;
					cmdN.Parameters.Add("@bid", SqlDbType.Int).Value = bookId;
					cmdN.Parameters.Add("@w", SqlDbType.BigInt).Value = _Wdate;
					cmdN.Parameters.Add("@ty", SqlDbType.Bit).Value = (_GType == 1);
					cmdN.Parameters.Add("@m", SqlDbType.NVarChar, 1000).Value = (_Msg == null ? "" : _Msg);
					cmdN.ExecuteNonQuery();
				}
			}
		}
		catch (Exception) { }
		finally { CloseUtil.Close(conn); }
	}

	public static Note GuestBook_Reply(string server, string account, long noteId)
	{
		Note result = null;
		string connString = System.Configuration.ConfigurationManager.ConnectionStrings["MabiDB"].ConnectionString;
		SqlConnection conn = null;
		try
		{
			conn = new SqlConnection(connString);
			conn.Open();
			SqlCommand cmd1 = new SqlCommand("SELECT Sn, Name, Writedate, Type, Msg, ReplyNum FROM GuestBookComment WHERE Sn=@sn AND Server=@s AND Account=@a", conn);
			cmd1.Parameters.Add("@sn", SqlDbType.BigInt).Value = noteId;
			cmd1.Parameters.Add("@s", SqlDbType.NVarChar, 128).Value = server;
			cmd1.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = account;
			using (SqlDataReader reader = cmd1.ExecuteReader())
			{
				if (reader.Read())
				{
					result = new Note();
					result.id = Convert.ToInt64(reader["Sn"]);
					result.time = Convert.ToInt64(reader["Writedate"]);
					result.numreply = Convert.ToInt32(reader["ReplyNum"]);
					result.name = Convert.ToString(reader["Name"]);
					result._private = Convert.ToBoolean(reader["Type"]);
					result.text = Convert.ToString(reader["Msg"]);
					result.visitorReplys = new List<Note>();
				}
			}
			if (result == null) { return null; }
			SqlCommand cmd2 = new SqlCommand("SELECT Sn, Name, Writedate, Type, Msg, ReplyNum FROM GuestBookComment WHERE Thread=@sn AND Depth>0 AND Server=@s AND Account=@a ORDER BY Sn", conn);
			cmd2.Parameters.Add("@sn", SqlDbType.BigInt).Value = noteId;
			cmd2.Parameters.Add("@s", SqlDbType.NVarChar, 128).Value = server;
			cmd2.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = account;
			using (SqlDataReader reader2 = cmd2.ExecuteReader())
			{
				while (reader2.Read())
				{
					Note reply = new Note();
					reply.id = Convert.ToInt64(reader2["Sn"]);
					reply.time = Convert.ToInt64(reader2["Writedate"]);
					reply.numreply = Convert.ToInt32(reader2["ReplyNum"]);
					reply.name = Convert.ToString(reader2["Name"]);
					reply._private = Convert.ToBoolean(reader2["Type"]);
					reply.text = Convert.ToString(reader2["Msg"]);
					reply.visitorReplys = new List<Note>();
					result.visitorReplys.Add(reply);
				}
			}
		}
		catch (Exception) { return null; }
		finally { CloseUtil.Close(conn); }
		return result;
	}}