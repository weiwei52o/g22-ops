using System;
using System.Web;
using System.IO;
using System.Text;
using StackExchange.Redis;
using System.Configuration;

public partial class err : System.Web.UI.Page
{
    // 修正配置读取方式（移除多余的Settings）
    private static string _redisConnStr = ConfigurationManager.AppSettings["redisConnectionString"];
    // Redis连接复用器（单例模式）
    private static readonly Lazy<ConnectionMultiplexer> _redis = new Lazy<ConnectionMultiplexer>(() =>
    {
        return ConnectionMultiplexer.Connect(_redisConnStr);
    });

    protected void Page_Load(object sender, EventArgs e)
    {
                string errMsg = null;

        // 1) URL 直达参数（最可靠，不依赖 Session/Redis）：err.aspx?m=xxx
        string m = null;
        string _q = Request.Url.Query;
        if (_q.Length > 1)
        {
            foreach (string _kv in _q.Substring(1).Split('&'))
            {
                int _p = _kv.IndexOf('=');
                if (_p > 0 && _kv.Substring(0, _p).Equals("m", StringComparison.OrdinalIgnoreCase))
                {
                    m = HttpUtility.UrlDecode(_kv.Substring(_p + 1), Encoding.UTF8);
                    break;
                }
            }
        }
        if (!string.IsNullOrEmpty(m)) errMsg = m;

        // 2) 会话内的错误信息
        if (string.IsNullOrEmpty(errMsg) && Session["ErrMsg"] != null)
        {
        errMsg = Session["ErrMsg"].ToString();
        Session["ErrMsg"] = null;
        }

        // 3) Redis 为可选项：只有配置了连接串才尝试。
        //    2026-12-05 修：原先连接串为 null 时 ConnectionMultiplexer.Connect(null) 必抛异常，
        //    整个 try 被跳出，下面的 Session 分支永远不执行，所有错误一律显示“未获取到错误信息”。
        if (string.IsNullOrEmpty(errMsg) && !string.IsNullOrEmpty(_redisConnStr))
        {
        try
        {
        string redisKey = "ErrMsg_" + Session.SessionID;
        var redisValue = _redis.Value.GetDatabase().StringGet(redisKey);
        if (!redisValue.IsNull)
        {
        errMsg = redisValue.ToString();
        _redis.Value.GetDatabase().KeyDelete(redisKey);
        }
        }
        catch (Exception) { }
        }

        // 4) 兜底：给可操作的提示，而不是一句查不到原因的话
        if (string.IsNullOrEmpty(errMsg))
        errMsg = "登录信息已过期，或该页面已失效。请点下方“返回商城”重新进入；若反复出现，请关闭本窗口，从游戏启动器重新打开商城。";

        errmsg.InnerText = errMsg;
        LogErrorToFile(errMsg);
    }

    private void LogErrorToFile(string errorMessage)
    {
        try
        {
            string logContent = GetBaseLogContent(errorMessage);
            WriteToLogFile(logContent, "Error");
        }
        catch (Exception ex)
        {
            errmsg.InnerText += "\r\n日志系统异常: " + ex.Message;
        }
    }

    private string GetBaseLogContent(string errorDetail)
    {
        return string.Format(
            "[{0}] 错误信息: {1}\r\n" +
            "访问路径: {2}\r\n" +
            "客户端IP: {3}\r\n" +
            "----------------------------------------\r\n",
            DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss.fff"),
            errorDetail,
            Request.Url != null ? Request.Url.AbsoluteUri : "未知URL",
            Request.UserHostAddress
        );
    }

    private void WriteToLogFile(string content, string logType)
    {
        try
        {
            string logFolder = HttpContext.Current.Server.MapPath("~/ErrorLogs/" + logType + "/");
            if (!Directory.Exists(logFolder))
            {
                Directory.CreateDirectory(logFolder);
            }
            string logFile = Path.Combine(logFolder, logType + "Error_" + DateTime.Now.ToString("yyyyMMdd") + ".log");
            File.AppendAllText(logFile, content);
        }
        catch (Exception ex)
        {
            errmsg.InnerText += "\r\n" + logType + "日志写入失败: " + ex.Message + 
                               " (请检查网站根目录是否有写入权限)";
        }
    }
}