<%@ Page Language="C#" %>
<%@ Import Namespace="System" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="System.Text" %>
<%@ Import Namespace="System.Security.Cryptography" %>
<%@ Import Namespace="System.Web" %>
<%@ Import Namespace="System.Web.Configuration" %>
<%@ Import Namespace="System.Collections.Generic" %>
<%@ Import Namespace="System.IO" %>
<%@ Import Namespace="System.Text.RegularExpressions" %>
<%@ Import Namespace="System.Diagnostics" %>
<%@ Import Namespace="System.Net" %>
<%@ Import Namespace="System.Net.NetworkInformation" %>
<script runat="server">

    // ===== 可改配置 =====
    // 20261225 G22-369：口令不再硬编码，改为逐次读服务器本地文件（改文件即生效，不必回收应用池）
    static string GMPASS { get { return GmSecret("gm.pass"); } }
    static readonly string SECRET = System.Configuration.ConfigurationManager.AppSettings["GmSignSalt"];   // 签名盐（改这里所有旧 Cookie 失效）
    const string COOKIE = "gm_auth";

    // 客户端物品库（发物品时按名字搜 ID 用）
    static readonly string[] ITEMDB = new string[] {
        @"D:\MabinogiPotato\data\local\xml\itemdb.china.txt",
        @"D:\g22\_extract_client\Mabinogi\data\local\xml\itemdb.china.txt",
        @"D:\g22\_newshop\server\_master\updates\data\local\xml\itemdb.china.txt"
    };

    // 端口速查表（从各 ServerInfo.ini 抄的）
    static readonly string[,] PORTS = new string[,] {
        {"13001","XMLDB 数据库"},
        {"21000","LoginServer 登录"},
        {"12021","LoginServer 管理"},
        {"11110","Coordinator64 协调"},
        {"21020","GameServer_ch1 主服"},
        {"11031","GameServer_house 房屋"},
        {"11700","AuctionServer 拍卖"},
        {"11002","AuctionServer 内联"},
        {"8379","Redis 缓存"},
        {"18085","IIS 站点"}
    };

    string ConnString() { return WebConfigurationManager.ConnectionStrings["MabiDB"].ConnectionString; }
    string ShopConnString() { return ConnString().Replace("database=mabinogi", "database=mabi_shop"); }
    string GuildConnString() { return ConnString().Replace("database=mabinogi", "database=mabi_guild"); }

    // ===== 20261225 G22-369：/gm 安全加固（口令外置 + IP 白名单 + 认证留痕）=====
    static readonly string[] GMSECS = new string[] { @"D:\g22\_newshop\server\server_gmsecret", @"D:\g22_newshop\server\server_gmsecret" };
    // 依次找第一个存在的目录；都不存在时返回首选路径（写入失败即 fail-closed，口令读空 => 拒绝登录）
    static string GmDir()
    {
        foreach (string d in GMSECS) { try { if (System.IO.Directory.Exists(d)) return d; } catch (Exception) { } }
        return GMSECS[0];
    }
    static string GmSecret(string file)
    {
        try { return System.IO.File.ReadAllText(System.IO.Path.Combine(GmDir(), file), Encoding.UTF8).Trim(); }
        catch (Exception) { return ""; }
    }
    // 20261225 G22-373：gm.allow.txt 含 # 注释行；整串按逗号切分会把注释文字粘到首个 IP 上（127.0.0.1 永远匹配不到）
    // 先按行去注释/去空行再拼成纯 CSV，语义不变（空文件/全注释 => 空串 => fail-closed 拒绝）
    static string AllowClean(string s)
    {
        if (string.IsNullOrEmpty(s)) return "";
        StringBuilder b = new StringBuilder();
        string[] lines = s.Replace("\r", "").Split('\n');
        foreach (string ln in lines)
        {
            string t = ln.Trim();
            if (t.Length == 0) continue;
            if (t.StartsWith("#")) continue;
            if (b.Length > 0) b.Append(',');
            b.Append(t);
        }
        return b.ToString();
    }
    static bool IpAllowed()
    {
        string allow = AllowClean(GmSecret("gm.allow.txt"));
        if (allow.Length == 0) { GmAuthLog("deny-noallow", "default"); return false; }   // 20261225 G22-372：fail-closed，白名单缺失/为空/读取失败一律拒绝（原为 fail-open）
        string ip = Convert.ToString(System.Web.HttpContext.Current.Request.UserHostAddress).Trim();
        if (ip == "::1") ip = "127.0.0.1";
        if (ip.StartsWith("::ffff:", StringComparison.OrdinalIgnoreCase)) ip = ip.Substring(7);
        foreach (string s in allow.Split(','))
        {
            string t = s.Trim();
            if (t.Length == 0) continue;
            if (t.EndsWith("*")) { if (ip.StartsWith(t.Substring(0, t.Length - 1), StringComparison.OrdinalIgnoreCase)) return true; }
            else if (string.Equals(ip, t, StringComparison.OrdinalIgnoreCase)) return true;
        }
        return false;
    }
    static bool Same(string a, string b)
    {
        if (a == null) a = "";
        if (b == null) b = "";
        if (a.Length != b.Length) return false;
        int diff = 0;
        for (int i = 0; i < a.Length; i++) diff |= (a[i] ^ b[i]);
        return diff == 0;
    }
    // 20261225 G22-372：审计写入失败不再静默吞掉 —— 主落点失败退到 ASP.NET 编译目录(必可写)，再失败留 AUTHLOG_ERR 并通过 Trace 暴露
    static string AUTHLOG_ERR = "";
    // 20261225 G22-378：审计字段清洗 —— 去掉 CR/LF/竖线（防止换行伪造日志记录、防竖线破坏字段分隔），并限长（防超长输入撑爆单行/文件）
    static string LogSafe(string s, int max)
    {
        if (s == null) return "";
        s = s.Replace("\r", "").Replace("\n", "").Replace("|", "/");
        if (s.Length > max) s = s.Substring(0, max) + "~";
        return s;
    }
    static void GmAuthLog(string result, string tag)
    {
        string line = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + " | " + LogSafe(tag, 32) + " | " + LogSafe(result, 64) + " | ip=" + LogSafe(Convert.ToString(System.Web.HttpContext.Current.Request.UserHostAddress), 64) + "\r\n";   // 20261225 G22-378：全部字段先清洗再落盘
        try
        {
            System.IO.File.AppendAllText(System.IO.Path.Combine(GmDir(), "_gm_auth.log"), line, Encoding.UTF8);
            return;
        }
        catch (Exception ex1)
        {
            try
            {
                System.IO.File.AppendAllText(System.IO.Path.Combine(System.Web.HttpRuntime.CodegenDir, "g22_gm_auth.log"), line, Encoding.UTF8);
                AUTHLOG_ERR = "主审计目录不可写，已退到 CodegenDir（" + ex1.GetType().Name + "）";
            }
            catch (Exception ex2)
            {
                AUTHLOG_ERR = "审计双落点均失败（" + ex1.GetType().Name + " / " + ex2.GetType().Name + "）";
                System.Diagnostics.Trace.TraceError("G22-372 GM 审计写入失败: " + AUTHLOG_ERR);
            }
        }
    }    string Token()
    {
        SHA256 sha = SHA256.Create();
        byte[] h = sha.ComputeHash(Encoding.UTF8.GetBytes(SECRET + "|" + GMPASS));
        StringBuilder s = new StringBuilder();
        for (int i = 0; i < h.Length; i++) { s.Append(h[i].ToString("x2")); }
        return s.ToString();
    }
    bool Authed()
    {
        HttpCookie c = Request.Cookies[COOKIE];
        return c != null && c.Value == Token();
    }
    string E(object o) { return HttpUtility.HtmlEncode(o == null ? "" : o.ToString()); }

    // ===== 表单/网址参数：修复被 GBK 误解码的 UTF-8（web.config 是 GBK，浏览器按页面 utf-8 提交）=====
    string U(string s)
    {
        if (string.IsNullOrEmpty(s)) return s;
        try
        {
            byte[] b = Encoding.GetEncoding(936).GetBytes(s);
            string r = Encoding.UTF8.GetString(b);
            if (r.IndexOf('\uFFFD') < 0) return r;
        }
        catch (Exception) { }
        return s;
    }
    // 参数直读：/gm 已在 web.config 单独设 requestEncoding=utf-8，浏览器提交的就是 UTF-8，不能再做二次转换
    // （曾经用 GBK→UTF8 还原，但「染色」「美容」这类词的 GBK 字节恰好是合法 UTF-8，会被转成 Ⱦɫ 之类的乱码）
    string F(string k) { return Request.Form[k] ?? ""; }
    string Q(string k) { return Request.QueryString[k]; }
    string Qa(string k) { return Request.QueryString[k]; }   // 纯 ASCII 参数（tab 名）

    void EnsureLogTable(SqlConnection conn)
    {
        new SqlCommand("IF OBJECT_ID('mabinogi.dbo.gm_ops_log','U') IS NULL CREATE TABLE mabinogi.dbo.gm_ops_log(id int identity(1,1) primary key, optime datetime NULL, operator nvarchar(50) NULL, action nvarchar(40) NULL, target nvarchar(64) NULL, amount int NULL, memo nvarchar(400) NULL)", conn).ExecuteNonQuery();
    }
    void LogOp(SqlConnection conn, string action, string target, int amount, string memo)
    {
        try
        {
            SqlCommand c = new SqlCommand("INSERT INTO gm_ops_log(optime, operator, action, target, amount, memo) VALUES(GETDATE(), @op, @ac, @tg, @am, @mm)", conn);
            c.Parameters.Add("@op", SqlDbType.NVarChar, 50).Value = "gm";
            c.Parameters.Add("@ac", SqlDbType.NVarChar, 40).Value = action;
            c.Parameters.Add("@tg", SqlDbType.NVarChar, 64).Value = target;
            c.Parameters.Add("@am", SqlDbType.Int).Value = amount;
            c.Parameters.Add("@mm", SqlDbType.NVarChar, 400).Value = (memo == null ? "" : memo);
            c.ExecuteNonQuery();
        }
        catch (Exception) { }
    }

    // 删物品的回收站：删前整行抄一份，能恢复
    void EnsureArchiveTable(SqlConnection conn)
    {
        new SqlCommand("IF OBJECT_ID('mabinogi.dbo.gm_item_archive','U') IS NULL CREATE TABLE mabinogi.dbo.gm_item_archive(archive_id bigint identity(1,1) primary key, char_id bigint NULL, char_name varchar(50) NULL, itemID bigint NULL, itemLoc tinyint NULL, pocketid int NULL, class int NULL, pos_x int NULL, pos_y int NULL, varint int NULL, color_01 int NULL, color_02 int NULL, color_03 int NULL, price int NULL, bundle smallint NULL, linked_pocket int NULL, flag tinyint NULL, durability int NULL, sellingprice int NULL, expiration int NULL, deleted_at datetime NULL, restored tinyint NULL)", conn).ExecuteNonQuery();
    }

    // 登录失败限流（连错 5 次锁 5 分钟，按访问 IP）
    static readonly Dictionary<string, string> LOGIN_FAIL = new Dictionary<string, string>();
    static readonly object LOGIN_LOCK = new object();

    // 物品名缓存（一次请求内读一次 itemdb，按编号查名）
    static Dictionary<int, string> _itemMap = null;
    static readonly object _itemLock = new object();
    Dictionary<int, string> ItemMap()
    {
        lock (_itemLock)
        {
            if (_itemMap != null) return _itemMap;
            Dictionary<int, string> d = new Dictionary<int, string>();
            foreach (string f in ITEMDB)
            {
                try
                {
                    if (!File.Exists(f)) continue;
                    using (StreamReader sr = new StreamReader(f, Encoding.UTF8, true))
                    {
                        string line;
                        while ((line = sr.ReadLine()) != null)
                        {
                            string[] p = line.Split('\t');
                            if (p.Length < 2) continue;
                            int id;
                            if (!int.TryParse(p[0].Trim(), out id)) continue;
                            if (!d.ContainsKey(id)) d[id] = p[1].Trim();
                        }
                    }
                    if (d.Count > 0) break;
                }
                catch (Exception) { }
            }
            _itemMap = d;
            return d;
        }
    }

    // 端口监听集合
    HashSet<int> ListenSet()
    {
        HashSet<int> set = new HashSet<int>();
        try
        {
            IPEndPoint[] eps = IPGlobalProperties.GetIPGlobalProperties().GetActiveTcpListeners();
            foreach (IPEndPoint ep in eps) set.Add(ep.Port);
        }
        catch (Exception) { }
        return set;
    }

    // ===== 20261225 G22-379：GM 失败锁定统一核心（落盘持久化 + 原子替换 + fail-closed）=====
    // 设计要点（三页逐字相同，便于核对；不用 App_Code 是为了避免一次改动触发全站重编译）：
    // 1) 状态落盘 server_gmsecret\_gmfail\state.tsv，应用池回收/站点重启后锁定状态保留；
    // 2) 读改写全程在命名互斥体 G22_GM_FAIL_MUTEX 内，临时文件 + File.Replace 原子替换（并发不丢计数、不会读到半截文件）；
    // 3) 文件在但解析失败、或状态目录不存在 => fail-closed（本机回环 127.0.0.1 除外），不能靠"删半行/改一行"绕过；
    // 4) 连错 5 次触发锁定，首次 5 分钟，之后 5/10/20/30 分钟指数退避，上限 30 分钟 —— 不会永久锁死；
    // 5) 127.0.0.1 永远豁免计数与锁定：这是管理员恢复通道（配套 clear_gm_fail.ps1）。
    const int GMFAIL_THRESHOLD = 5;
    const int GMFAIL_BASE_MIN = 5;
    const int GMFAIL_MAX_MIN = 30;
    const int GMFAIL_MAX_ENTRIES = 200;
    const int GMFAIL_STALE_HOURS = 24;
    // 20261225 G22-383（D2）：状态无法可靠写盘时的临时拒绝窗口 + 可写性探测缓存，避免保护静默降级
    const int GMFAIL_PERSIST_MIN = 5;
    static long gmFailPersistBadUntil = 0;
    static string gmFailPersistBadWhy = "";
    static long gmFailProbeUntil = 0;
    static bool gmFailProbeOk = true;
    static readonly object GMFAIL_LOCK = new object();
    static System.Threading.Mutex gmFailMutex = null;

    class GmFailRec { public int Fails; public int LockCount; public long Until; }

    static string GmFailPath() { return System.IO.Path.Combine(System.IO.Path.Combine(GmDir(), "_gmfail"), "state.tsv"); }

    static string GmIpNorm(string ip)
    {
        if (ip == null) return "";
        ip = ip.Trim();
        if (ip.Length == 0) return "";
        if (ip.StartsWith("::ffff:", StringComparison.OrdinalIgnoreCase)) ip = ip.Substring(7);
        int z = ip.IndexOf('%');
        if (z > 0) ip = ip.Substring(0, z);
        if (ip == "::1") ip = "127.0.0.1";
        return ip.ToLowerInvariant();
    }
    static bool GmIpExempt(string nip) { return nip == "127.0.0.1"; }

    static System.Threading.Mutex GmFailMutex()
    {
        lock (GMFAIL_LOCK) { if (gmFailMutex == null) gmFailMutex = new System.Threading.Mutex(false, "G22_GM_FAIL_MUTEX"); }
        return gmFailMutex;
    }

    // 读：ok=true 表示状态可用（含"文件不存在=空状态"）；ok=false 表示损坏/不可用，调用方必须 fail-closed
    static bool GmFailRead(System.Collections.Generic.Dictionary<string, GmFailRec> map, out string err)
    {
        map.Clear(); err = "";
        string p = GmFailPath();
        string dir = System.IO.Path.GetDirectoryName(p);
        try { if (!System.IO.Directory.Exists(dir)) { err = "nodir"; return false; } }
        catch (Exception ex) { err = "statdir:" + ex.GetType().Name; return false; }
        try { if (!System.IO.File.Exists(p)) return true; }
        catch (Exception ex) { err = "stat:" + ex.GetType().Name; return false; }
        try
        {
            string all = System.IO.File.ReadAllText(p, new System.Text.UTF8Encoding(false));
            string[] lines = all.Replace("\r", "").Split('\n');
            for (int i = 0; i < lines.Length; i++)
            {
                string ln = lines[i];
                if (ln.Length == 0) continue;
                string[] f = ln.Split('\t');
                if (f.Length != 4 || f[0].Length == 0) { err = "badfields:line" + (i + 1); return false; }
                int fails; int lc; long until;
                if (!int.TryParse(f[1], out fails) || fails < 0) { err = "badfails:line" + (i + 1); return false; }
                if (!int.TryParse(f[2], out lc) || lc < 0) { err = "badlockcount:line" + (i + 1); return false; }
                if (!long.TryParse(f[3], out until) || until < 0) { err = "baduntil:line" + (i + 1); return false; }
                GmFailRec r = new GmFailRec(); r.Fails = fails; r.LockCount = lc; r.Until = until;
                map[f[0]] = r;
            }
            return true;
        }
        catch (Exception ex) { err = "read:" + ex.GetType().Name; return false; }
    }

    // 写：成功返回空串；失败返回错误标记（调用方写入审计，不静默）
    // 20261225 G22-383（D1）：超 200 条不再按字典枚举序中途 break（新 IP 可能永远写不进），
    // 改为先按"淘汰顺序"排序再裁剪，并强制保留本次变更的 IP（keepKey）；state.tsv 字段不变。
    // 淘汰顺序：①既无失败计数也无锁定(空闲) ②锁定时间更旧 ③失败计数更少 —— 优先丢保护价值最低的记录。
    static string GmFailWrite(System.Collections.Generic.Dictionary<string, GmFailRec> map, string keepKey)
    {
        string p = GmFailPath();
        long stale = DateTime.UtcNow.AddHours(-GMFAIL_STALE_HOURS).Ticks;
        System.Collections.Generic.List<System.Collections.Generic.KeyValuePair<string, GmFailRec>> keep =
            new System.Collections.Generic.List<System.Collections.Generic.KeyValuePair<string, GmFailRec>>();
        foreach (System.Collections.Generic.KeyValuePair<string, GmFailRec> kv in map)
        {
            GmFailRec r = kv.Value;
            if (r.Fails == 0 && r.Until > 0 && r.Until < stale) continue;   // 过期锁定记录顺手回收（原语义不变）
            keep.Add(kv);
        }
        if (keep.Count > GMFAIL_MAX_ENTRIES)
        {
            keep.Sort(delegate(System.Collections.Generic.KeyValuePair<string, GmFailRec> x, System.Collections.Generic.KeyValuePair<string, GmFailRec> y)
            {
                int vx = (x.Value.Fails > 0 || x.Value.Until > 0) ? 1 : 0;
                int vy = (y.Value.Fails > 0 || y.Value.Until > 0) ? 1 : 0;
                if (vx != vy) return vx - vy;
                if (x.Value.Until != y.Value.Until) return x.Value.Until < y.Value.Until ? -1 : 1;
                return x.Value.Fails - y.Value.Fails;
            });
            int over = keep.Count - GMFAIL_MAX_ENTRIES;
            System.Collections.Generic.List<System.Collections.Generic.KeyValuePair<string, GmFailRec>> cut =
                new System.Collections.Generic.List<System.Collections.Generic.KeyValuePair<string, GmFailRec>>(keep.Count);
            for (int i = 0; i < keep.Count; i++)
            {
                if (over > 0 && keep[i].Key != keepKey) { over--; continue; }   // 按淘汰顺序裁剪，但不裁掉本次变更项
                cut.Add(keep[i]);
            }
            keep = cut;
        }
        System.Text.StringBuilder b = new System.Text.StringBuilder();
        for (int i = 0; i < keep.Count; i++)
        {
            GmFailRec r = keep[i].Value;
            b.Append(keep[i].Key).Append('\t').Append(r.Fails).Append('\t').Append(r.LockCount).Append('\t').Append(r.Until).Append('\n');
        }
        string tmp = p + "." + Guid.NewGuid().ToString("N").Substring(0, 8) + ".tmp";
        try
        {
            System.IO.File.WriteAllText(tmp, b.ToString(), new System.Text.UTF8Encoding(false));
            if (System.IO.File.Exists(p)) System.IO.File.Replace(tmp, p, null);   // 同目录同卷，替换保留目标 ACL
            else System.IO.File.Move(tmp, p);
            return "";
        }
        catch (Exception ex)
        {
            try { if (System.IO.File.Exists(tmp)) System.IO.File.Delete(tmp); } catch (Exception) { }
            return "write:" + ex.GetType().Name;
        }
    }

    // 是否被锁：locked=true 时 remainSec>0（或 why=fail-corrupt 表示状态损坏的 fail-closed）
    static bool GmFailLocked(string nip, out int remainSec, out string why)
    {
        remainSec = 0; why = "";
        if (GmIpExempt(nip)) return false;
        // 20261225 G22-383（D2）：状态写入失败后的窗口内，对所有非回环来源 fail-closed，不静默放行
        long pbad = System.Threading.Interlocked.Read(ref gmFailPersistBadUntil);
        if (pbad > DateTime.UtcNow.Ticks)
        {
            long pLeft = (pbad - DateTime.UtcNow.Ticks) / TimeSpan.TicksPerSecond;
            remainSec = (int)(pLeft < 1 ? 1 : pLeft);
            why = "fail-persist:" + gmFailPersistBadWhy;
            return true;
        }
        System.Threading.Mutex m = GmFailMutex();
        bool got = false;
        try { got = m.WaitOne(3000); } catch (Exception) { got = false; }
        try
        {
            System.Collections.Generic.Dictionary<string, GmFailRec> map = new System.Collections.Generic.Dictionary<string, GmFailRec>();
            string err;
            if (!GmFailRead(map, out err)) { why = "fail-corrupt:" + err; remainSec = GMFAIL_MAX_MIN * 60; return true; }
            if (!GmFailWritable()) { why = "fail-state-ro:" + gmFailPersistBadWhy; remainSec = GMFAIL_MAX_MIN * 60; return true; }
            GmFailRec r;
            if (map.TryGetValue(nip, out r) && r.Until > DateTime.UtcNow.Ticks)
            {
                long left = (r.Until - DateTime.UtcNow.Ticks) / TimeSpan.TicksPerSecond;
                remainSec = (int)(left < 1 ? 1 : left);
                why = "locked";
                return true;
            }
            return false;
        }
        finally { if (got) { try { m.ReleaseMutex(); } catch (Exception) { } } }
    }

    // 记一次失败：lockSec>0 表示刚刚触发（或继续处于）锁定；err 非空表示落盘异常
    static void GmFailRegister(string nip, out int lockSec, out string err)
    {
        lockSec = 0; err = "";
        if (GmIpExempt(nip)) return;
        System.Threading.Mutex m = GmFailMutex();
        bool got = false;
        try { got = m.WaitOne(5000); } catch (Exception) { got = false; }
        try
        {
            System.Collections.Generic.Dictionary<string, GmFailRec> map = new System.Collections.Generic.Dictionary<string, GmFailRec>();
            string rerr;
            if (!GmFailRead(map, out rerr)) { err = "corrupt:" + rerr; lockSec = GMFAIL_MAX_MIN * 60; return; }
            GmFailRec r;
            if (!map.TryGetValue(nip, out r)) { r = new GmFailRec(); map[nip] = r; }
            r.Fails = r.Fails + 1;
            if (r.Fails >= GMFAIL_THRESHOLD)
            {
                r.Fails = 0;
                r.LockCount = r.LockCount + 1;
                int min = GMFAIL_BASE_MIN;
                for (int i = 1; i < r.LockCount && min < GMFAIL_MAX_MIN; i++) min = min * 2;
                if (min > GMFAIL_MAX_MIN) min = GMFAIL_MAX_MIN;
                r.Until = DateTime.UtcNow.AddMinutes(min).Ticks;
                lockSec = min * 60;
            }
            err = GmFailWrite(map, nip);
            if (err.Length > 0)
            {
                // 20261225 G22-383（D2）：状态无法可靠保存 => 本次及随后 5 分钟按锁定处理（fail-closed），并留审计标记
                err = "persist-" + err;
                GmFailMarkPersistBad(err);
                if (lockSec < GMFAIL_PERSIST_MIN * 60) lockSec = GMFAIL_PERSIST_MIN * 60;
            }
        }
        finally { if (got) { try { m.ReleaseMutex(); } catch (Exception) { } } }
    }

    // 认证成功：清掉该 IP 的计数与锁定（同时把 lockCount 归零，避免历史放大）
    static void GmFailClear(string nip)
    {
        if (GmIpExempt(nip)) return;
        System.Threading.Mutex m = GmFailMutex();
        bool got = false;
        try { got = m.WaitOne(5000); } catch (Exception) { got = false; }
        try
        {
            System.Collections.Generic.Dictionary<string, GmFailRec> map = new System.Collections.Generic.Dictionary<string, GmFailRec>();
            string rerr;
            if (!GmFailRead(map, out rerr)) return;   // 损坏时不清（保持 fail-closed），由 clear_gm_fail.ps1 人工处理
            if (map.Remove(nip)) GmFailWrite(map, "");
        }
        finally { if (got) { try { m.ReleaseMutex(); } catch (Exception) { } } }
    }

    // 20261225 G22-383（D2）：置"状态不可写"临时拒绝窗口（取较晚者，避免被更短窗口覆盖）
    static void GmFailMarkPersistBad(string why)
    {
        gmFailPersistBadWhy = why;
        long until = DateTime.UtcNow.AddMinutes(GMFAIL_PERSIST_MIN).Ticks;
        long cur = System.Threading.Interlocked.Read(ref gmFailPersistBadUntil);
        while (until > cur)
        {
            long prev = System.Threading.Interlocked.CompareExchange(ref gmFailPersistBadUntil, until, cur);
            if (prev == cur) break;
            cur = prev;
        }
    }

    // 20261225 G22-383（D2）：状态文件（或状态目录）是否可写；60 秒缓存，避免每次请求都探测
    static bool GmFailWritable()
    {
        long now = DateTime.UtcNow.Ticks;
        if (now < System.Threading.Interlocked.Read(ref gmFailProbeUntil)) return gmFailProbeOk;
        bool ok = true; string why = "";
        try
        {
            string p = GmFailPath();
            if (System.IO.File.Exists(p))
            {
                using (System.IO.FileStream fs = new System.IO.FileStream(p, System.IO.FileMode.Open, System.IO.FileAccess.ReadWrite, System.IO.FileShare.ReadWrite)) { }
            }
            else
            {
                string dir = System.IO.Path.GetDirectoryName(p);
                string tmp = System.IO.Path.Combine(dir, ".g22wtest." + Guid.NewGuid().ToString("N").Substring(0, 8) + ".tmp");
                System.IO.File.WriteAllText(tmp, "", new System.Text.UTF8Encoding(false));
                System.IO.File.Delete(tmp);
            }
        }
        catch (Exception ex) { ok = false; why = "probe:" + ex.GetType().Name; }
        gmFailProbeOk = ok;
        System.Threading.Interlocked.Exchange(ref gmFailProbeUntil, now + 60L * TimeSpan.TicksPerSecond);
        if (!ok) GmFailMarkPersistBad(why);
        return ok;
    }
    // ================= 主入口 =================
    protected void Page_Load(object sender, EventArgs e)
    {
        Response.ContentEncoding = Encoding.UTF8;
        Response.Charset = "utf-8";
        Response.Cache.SetCacheability(HttpCacheability.NoCache);
        if (!IpAllowed()) { GmAuthLog("deny-ip", "default"); Response.StatusCode = 404; Response.Write("Not Found"); return; }

        string op = F("op");
        // G22-370：POST 动作必须带 CSRF token（页面脚本自动填充），否则拒绝
        if (op.Length > 0 && !CsrfOk())
        {
            Response.StatusCode = 403;
            Response.Write("CSRF 校验失败：请刷新页面后重试");
            return;
        }

        if (op == "login")
        {
            string ip = GmIpNorm(Convert.ToString(Request.UserHostAddress));
            int lockRemain = 0; string lockWhy = "";
            if (GmFailLocked(ip, out lockRemain, out lockWhy))   // 20261225 G22-379：锁定状态改为落盘读取（应用池回收/站点重启后仍生效）
            {
                GmAuthLog("login-locked:" + lockWhy + ":" + (lockRemain / 60 + 1) + "min", "default");
                Response.Write(LoginHtml(lockWhy.StartsWith("fail-corrupt") ? "登录状态文件异常，已按安全策略临时拒绝（请用本机 127.0.0.1 进入并清理 _gm_fail）" : ("密码连错太多次，已锁定，约 " + (lockRemain / 60 + 1) + " 分钟后再试")));
                return;
            }
            if (GMPASS.Length > 0 && Same(F("pw"), GMPASS))
            {
                GmFailClear(ip);   // 20261225 G22-379：登录成功清零计数与锁定
                GmAuthLog("login-ok", "default");   // 20261225 G22-378：登录成功留审计（只记结果/IP，不记口令、Cookie、Token）
                HttpCookie c = new HttpCookie(COOKIE, Token());
                c.Expires = DateTime.Now.AddHours(12); c.HttpOnly = true; c.Path = "/gm"; c.SameSite = System.Web.SameSiteMode.Lax;
                Response.Cookies.Add(c);
                Response.Redirect("default.aspx"); return;
            }
            int lockSec = 0; string perr = "";
            GmFailRegister(ip, out lockSec, out perr);   // 20261225 G22-379：失败计数落盘（5 次触发，5/10/20/30 分钟指数退避）
            GmAuthLog("login-bad" + (lockSec > 0 ? ":locked" + (lockSec / 60) + "min" : "") + (perr.Length > 0 ? ":" + perr : ""), "default");
            Response.Write(LoginHtml(lockSec > 0 ? ("密码不对，本 IP 已锁定 " + (lockSec / 60) + " 分钟") : ("密码不对（同一 IP 连错 " + GMFAIL_THRESHOLD + " 次开始锁定）"))); return;
        }
        if (op == "logout")
        {
            HttpCookie c = new HttpCookie(COOKIE, ""); c.Expires = DateTime.Now.AddDays(-1); c.Path = "/gm";
            Response.Cookies.Add(c);
            Response.Redirect("default.aspx"); return;
        }
        if (!Authed()) { Response.Write(LoginHtml("")); return; }
        if (AUTHLOG_ERR.Length > 0) Response.Write("<div style='background:#fdecec;border:1px solid #f3c2c2;color:#a12f2f;padding:9px 13px;border-radius:6px;margin-bottom:14px'>审计日志异常：" + E(AUTHLOG_ERR) + "</div>");

        string tab = F("t");
        if (string.IsNullOrEmpty(tab)) tab = Qa("t");
        if (string.IsNullOrEmpty(tab)) tab = "home";

        if (!string.IsNullOrEmpty(op) && op != "search" && op != "itemsearch" && op != "charsearch")
        {
            string msg = ""; string kind = "ok";
            try
            {
                switch (op)
                {
                    case "add": msg = DoAdd(F("acc"), F("kind"), F("amount")); break;
                    case "card": msg = DoIssueCard(F("acc"), F("cardno")); break;
                    case "passwd": msg = DoPasswd(F("acc"), F("newpw")); break;
                    case "block": msg = DoBlock(F("acc"), F("days"), true); break;
                    case "unblock": msg = DoBlock(F("acc"), "0", false); break;
                    case "gold": msg = DoGold(F("chargname"), F("gold")); break;
                    case "giveitem": msg = DoGiveItem(F("chargname"), F("clsid"), F("qty")); break;
                    case "delchar": msg = DoDeleteCharacter(F("chargname")); break;
                    case "delacc": msg = DoDeleteAccount(F("acc2")); break;
                    case "clean": msg = DoCleanOrphans(); break;
                    case "createacc": msg = DoCreateAccount(F("acc"), F("pw"), F("maxslot")); break;
                    case "delcard": msg = DoDeleteCard(F("acc"), F("cardid")); break;
                    case "delpetcard": msg = DoDeletePetCard(F("acc"), F("cardid")); break;
                    case "fixflag": msg = DoFixFlag(F("acc")); break;
                    case "delitem": msg = DoDeleteItem(F("chargname"), F("itemid")); break;
                    case "restoreitem": msg = DoRestoreItem(F("aid")); break;
                    case "delpet": msg = DoDeletePet(F("acc"), F("petid")); break;
                    case "giveitemmulti": msg = DoGiveItemMulti(F("chargnames"), F("clsid"), F("qty")); break;
                    case "payok": msg = DoPayOk(F("id")); break;
                    case "payno": msg = DoPayNo(F("id")); break;
                    case "paybatch": msg = DoPayBatch(F("text")); break;
                    default: msg = "未知操作"; kind = "err"; break;
                }
            }
            catch (Exception ex) { msg = "失败：" + ex.Message; kind = "err"; }
            string back = F("q");
            string bk2 = F("itemkey");
            Response.Redirect("default.aspx?t=" + HttpUtility.UrlEncode(tab) +
                "&m=" + HttpUtility.UrlEncode(msg) + "&k=" + kind +
                "&q=" + HttpUtility.UrlEncode(back ?? "") +
                "&ip=" + HttpUtility.UrlEncode(F("ip") ?? "") +
                "&itemkey=" + HttpUtility.UrlEncode(bk2 ?? "")); return;
        }

        string q = F("q");
        string itemKey = F("itemkey");
        string note = Q("m");
        string noteKind = Q("k");
        if (string.IsNullOrEmpty(noteKind)) noteKind = "ok";
        if (string.IsNullOrEmpty(q)) q = Q("q");
        if (string.IsNullOrEmpty(itemKey)) itemKey = Q("itemkey");

        int pg = 1;
        string pStr = F("p"); if (string.IsNullOrEmpty(pStr)) pStr = Qa("p");
        int tmpPg; if (int.TryParse(pStr, out tmpPg) && tmpPg > 0) pg = tmpPg;

        string gid = F("gid"); if (string.IsNullOrEmpty(gid)) gid = Qa("gid");
        string logq = F("logq"); if (string.IsNullOrEmpty(logq)) logq = Q("logq");

        StringBuilder sb = new StringBuilder();
        sb.Append(Head());
        sb.Append("<div class='wrap'>");
        sb.Append("<div class='bar'><b>幽幽服 GM 后台</b><span class='sp'></span><a href='/gm/dl.aspx' style='color:#ffd479;font-weight:700'>下载授权</a><a href='default.aspx?t=home'>刷新</a><form method='post' style='display:inline'><input type='hidden' name='op' value='logout'/><button class='lk' type='submit'>退出</button></form></div>");
        sb.Append(Nav(tab));
        if (!string.IsNullOrEmpty(note)) sb.Append("<div class='msg " + (noteKind == "err" ? "bad" : "good") + "'>" + E(note) + "</div>");

        SqlConnection conn = null;
        try
        {
            conn = new SqlConnection(ConnString()); conn.Open(); EnsureLogTable(conn); EnsureArchiveTable(conn);

            if (tab == "home")
            {
                sb.Append(ServerCard(conn));
                sb.Append(QuickCard());
                sb.Append(LogCard(conn, 12, ""));
            }
            else if (tab == "acc")
            {
                sb.Append(SearchBox(q, "账号ID 或 角色名（留空＝看全部账号）", "查账号", "acc"));
                if (!string.IsNullOrEmpty(q))
                {
                    string acc = ResolveAccount(conn, q);
                    if (acc == null) sb.Append("<div class='msg bad'>没找到账号或角色：" + E(q) + "（下面是按账号ID模糊匹配的列表）</div>");
                    else sb.Append(AccountCard(conn, acc));
                }
                sb.Append(AccListCard(conn, q, pg));
                sb.Append(CreateAccountCard());
            }
            else if (tab == "char")
            {
                sb.Append(SearchBox(q, "角色名（精确）", "查角色", "char"));
                if (!string.IsNullOrEmpty(q)) sb.Append(CharCard(conn, q));
            }
            else if (tab == "give")
            {
                sb.Append(ItemCenter(conn, itemKey, q));
            }
            else if (tab == "rank")
            {
                sb.Append(RankCard(conn));
            }
            else if (tab == "guild")
            {
                sb.Append(SearchBox(q, "公会名关键词（可空）", "查公会", "guild"));
                sb.Append(GuildCard(q, gid));
            }
            else if (tab == "pay")
            {
                sb.Append(PayCard());
            }
            else if (tab == "maint")
            {
                sb.Append(BlockedCard(conn));
                sb.Append(CardListCard());
                sb.Append(ArchiveCard(conn));
                sb.Append(OrphanCard(conn));
                sb.Append(PathsCard());
                sb.Append(LogCard(conn, 40, logq));
            }
            else if (tab == "events")
            {
                sb.Append(EventCard());
            }
        }
        catch (Exception ex) { sb.Append("<div class='msg bad'>页面出错：" + E(ex.Message) + "</div>"); }
        finally { if (conn != null) { try { conn.Close(); } catch (Exception) { } } }

        sb.Append("<div class='hint' style='margin-top:14px'>http://rd.343499.xyz:18085/gm/default.aspx ｜ 登录口令见服务器 server_gmsecret\\gm.pass ｜ 改金币/发物品/删角色前先让角色下线</div>");
        sb.Append("</div></body></html>");
        Response.Write(sb.ToString());
    }

    string Nav(string tab)
    {
        string[] keys = new string[] { "home", "acc", "char", "give", "pay", "rank", "guild", "events", "maint" };
        string[] names = new string[] { "概览", "账号", "角色", "发放", "充值", "榜单", "公会", "活动", "维护" };
        StringBuilder sb = new StringBuilder();
        sb.Append("<div class='nav'>");
        for (int i = 0; i < keys.Length; i++)
        {
            string cls = (keys[i] == tab) ? "on" : "";
            sb.Append("<a class='" + cls + "' href='default.aspx?t=" + keys[i] + "'>" + names[i] + "</a>");
        }
        sb.Append("</div>");
        return sb.ToString();
    }

    // ============ 充值核销（webshop 库） ============
    string WebShopConn()
    {
        SqlConnectionStringBuilder b = new SqlConnectionStringBuilder(ConnString());
        b.InitialCatalog = "webshop";
        return b.ConnectionString;
    }

    string PayCard()
    {
        StringBuilder sb = new StringBuilder();
        SqlConnection w = new SqlConnection(WebShopConn());
        try
        {
            w.Open();
            int pending = 0;
            sb.Append("<div class='card'><div class='t'>待核销的扫码充值</div>");
            sb.Append("<div class='hint'>核对微信确实收到「应付」那一串（带零头、30 分钟内唯一）再点确认；确认即加点，不能撤销。超过 30 分钟会标红，别确认。</div>");
            sb.Append("<table><tr><th>单号</th><th>时间</th><th>账号</th><th>应付</th><th>点券</th><th>备注</th><th>操作</th></tr>");
            SqlCommand cmd = new SqlCommand("SELECT TOP 80 id,createtime,account,amount,ISNULL(payamount,amount),points,ISNULL(remark,'') FROM recharge_order WHERE state=0 AND ordertype='scan' ORDER BY id DESC", w);
            using (SqlDataReader r = cmd.ExecuteReader())
            {
                while (r.Read())
                {
                    pending++;
                    int id = r.GetInt32(0);
                    DateTime ct = r.GetDateTime(1);
                    bool expired = (DateTime.Now - ct).TotalMinutes > 30;
                    string hid = "<input type='hidden' name='t' value='pay'/><input type='hidden' name='id' value='" + id + "'/>";
                    sb.Append("<tr><td>" + id + "</td><td>" + ct.ToString("MM-dd HH:mm") + "</td><td>" + E(r.GetString(2)) + "</td>");
                    sb.Append("<td><b style='font-size:15px'>" + r.GetDecimal(4).ToString("0.00") + "</b> 元" + (expired ? "<br/><span style='color:#ff9090;font-size:12px'>已过期</span>" : "") + "</td>");
                    sb.Append("<td>" + r.GetInt32(5) + "</td><td>" + E(r.GetString(6)) + "</td>");
                    sb.Append("<td><form method='post' style='display:inline'><input type='hidden' name='op' value='payok'/>" + hid + "<button type='submit'>确认到账</button></form> ");
                    sb.Append("<form method='post' style='display:inline'><input type='hidden' name='op' value='payno'/>" + hid + "<button type='submit' class='danger'>驳回</button></form></td></tr>");
                }
            }
            if (pending == 0) sb.Append("<tr><td colspan='7'>当前没有待付款的扫码订单。玩家在充值页生成应付金额后会自动出现在这里。</td></tr>");
            sb.Append("</table></div>");

            sb.Append("<div class='card'><div class='t'>批量对账（粘贴微信账单）</div><div class='hint'>把微信「账单详情」整段复制进来，按转账单号或应付金额匹配待处理订单，匹配上的全部到账。</div>");
            sb.Append("<form method='post'><input type='hidden' name='op' value='paybatch'/><input type='hidden' name='t' value='pay'/>");
            sb.Append("<textarea name='text' rows='4' style='width:100%;padding:8px;border:1px solid #2a3648;border-radius:6px;background:#0f1622;color:#dfe7f2;font-family:Consolas,monospace;font-size:13px' placeholder='微信账单详情文字…'></textarea>");
            sb.Append("<div style='margin-top:8px'><button type='submit'>匹配并到账</button></div></form></div>");

            sb.Append("<div class='card'><div class='t'>最近处理的充值</div><table><tr><th>时间</th><th>账号</th><th>方式</th><th>金额</th><th>点券</th><th>状态</th><th>处理人</th></tr>");
            SqlCommand c2 = new SqlCommand("SELECT TOP 20 confirmtime,account,ordertype,amount,points,state,ISNULL(operator,'') FROM recharge_order WHERE state<>0 ORDER BY id DESC", w);
            int any = 0;
            using (SqlDataReader r2 = c2.ExecuteReader())
            {
                while (r2.Read())
                {
                    any++;
                    int st = (int)r2.GetByte(5);
                    string stTxt = (st == 1) ? "已到账" : ((st == 2) ? "已驳回" : ((st == 3) ? "已取消" : st.ToString()));
                    sb.Append("<tr><td>" + (r2.IsDBNull(0) ? "" : r2.GetDateTime(0).ToString("MM-dd HH:mm")) + "</td><td>" + E(r2.GetString(1)) + "</td><td>" + (r2.GetString(2) == "card" ? "卡密" : "扫码") + "</td><td>" + r2.GetDecimal(3).ToString("0.##") + " 元</td><td>" + r2.GetInt32(4) + "</td><td>" + stTxt + "</td><td>" + E(r2.GetString(6)) + "</td></tr>");
                }
            }
            if (any == 0) sb.Append("<tr><td colspan='7'>还没有处理记录</td></tr>");
            sb.Append("</table></div>");
        }
        catch (Exception ex) { sb.Append("<div class='msg bad'>充值数据读取失败：" + E(ex.Message) + "</div>"); }
        finally { try { w.Close(); } catch (Exception) { } }
        return sb.ToString();
    }

    string DoPayOk(string idStr)
    {
        int id; if (!int.TryParse(idStr, out id)) return "单号不对";
        SqlConnection c = new SqlConnection(WebShopConn());
        try
        {
            c.Open();
            using (SqlTransaction t = c.BeginTransaction())
            {
                string acc = ""; int pts = 0;
                SqlCommand q = new SqlCommand("SELECT account,points,state FROM recharge_order WITH (UPDLOCK,ROWLOCK) WHERE id=@id", c, t);
                q.Parameters.Add("@id", SqlDbType.Int).Value = id;
                using (SqlDataReader r = q.ExecuteReader())
                {
                    if (!r.Read()) { r.Close(); t.Rollback(); return "单号 " + id + " 不存在"; }
                    acc = r.GetString(0); pts = r.GetInt32(1);
                    if ((int)r.GetByte(2) != 0) { r.Close(); t.Rollback(); return "单号 " + id + " 已经处理过"; }
                }
                SqlCommand u = new SqlCommand("UPDATE mabinogi.dbo.account SET points=ISNULL(points,0)+@p WHERE id=@a", c, t);
                u.Parameters.Add("@p", SqlDbType.Int).Value = pts;
                u.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = acc;
                if (u.ExecuteNonQuery() != 1) { t.Rollback(); return "账号 " + acc + " 不存在，未加点"; }
                SqlCommand u2 = new SqlCommand("UPDATE recharge_order SET state=1, confirmtime=GETDATE(), operator='gm' WHERE id=@id AND state=0", c, t);
                u2.Parameters.Add("@id", SqlDbType.Int).Value = id;
                u2.ExecuteNonQuery();
                t.Commit();
                return "已确认：账号 " + acc + " +" + pts + " 点券";
            }
        }
        catch (Exception ex) { return "确认失败：" + ex.Message; }
        finally { try { c.Close(); } catch (Exception) { } }
    }

    string DoPayNo(string idStr)
    {
        int id; if (!int.TryParse(idStr, out id)) return "单号不对";
        SqlConnection c = new SqlConnection(WebShopConn());
        try
        {
            c.Open();
            SqlCommand u = new SqlCommand("UPDATE recharge_order SET state=2, confirmtime=GETDATE(), operator='gm' WHERE id=@id AND state=0", c);
            u.Parameters.Add("@id", SqlDbType.Int).Value = id;
            int n = u.ExecuteNonQuery();
            return (n == 1) ? ("已驳回单号 " + id) : ("单号 " + id + " 无法驳回（不存在或已处理）");
        }
        catch (Exception ex) { return "驳回失败：" + ex.Message; }
        finally { try { c.Close(); } catch (Exception) { } }
    }

    string DoPayBatch(string text)
    {
        if (string.IsNullOrEmpty(text)) return "没粘内容";
        if (text.Length > 200000) text = text.Substring(0, 200000);
        HashSet<string> toks = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        foreach (Match mm in Regex.Matches(text, "[0-9A-Za-z_-]{8,64}")) toks.Add(mm.Value);
        HashSet<string> amts = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        foreach (Match mm in Regex.Matches(text, "[0-9]+\\.[0-9]{1,2}"))
        {
            string[] ap = mm.Value.Split('.');
            amts.Add(ap[0] + "." + (ap[1].Length == 1 ? ap[1] + "0" : ap[1]));
        }
        if (toks.Count == 0 && amts.Count == 0) return "没识别出单号或金额";
        List<int> ids = new List<int>();
        List<string> accs = new List<string>();
        List<int> ps = new List<int>();
        SqlConnection c = new SqlConnection(WebShopConn());
        try
        {
            c.Open();
            SqlCommand q = new SqlCommand("SELECT id,account,points,ISNULL(tradeno,''),ISNULL(payamount,amount) FROM recharge_order WHERE state=0 AND ordertype='scan' ORDER BY id", c);
            using (SqlDataReader r = q.ExecuteReader())
            {
                while (r.Read())
                {
                    string tr = r.GetString(3);
                    string pay = r.GetDecimal(4).ToString("0.00");
                    if ((tr != "" && toks.Contains(tr)) || amts.Contains(pay))
                    {
                        ids.Add(r.GetInt32(0)); accs.Add(r.GetString(1)); ps.Add(r.GetInt32(2));
                    }
                }
            }
            if (ids.Count == 0) return "待处理订单里没有匹配到（识别金额 " + amts.Count + " 个、单号 " + toks.Count + " 个）";
            int ok = 0, sum = 0;
            using (SqlTransaction t = c.BeginTransaction())
            {
                try
                {
                    for (int i = 0; i < ids.Count; i++)
                    {
                        SqlCommand u = new SqlCommand("UPDATE mabinogi.dbo.account SET points=ISNULL(points,0)+@p WHERE id=@a", c, t);
                        u.Parameters.Add("@p", SqlDbType.Int).Value = ps[i];
                        u.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = accs[i];
                        if (u.ExecuteNonQuery() != 1) continue;
                        SqlCommand u2 = new SqlCommand("UPDATE recharge_order SET state=1, confirmtime=GETDATE(), operator='gm-batch' WHERE id=@id AND state=0", c, t);
                        u2.Parameters.Add("@id", SqlDbType.Int).Value = ids[i];
                        if (u2.ExecuteNonQuery() == 1) { ok++; sum += ps[i]; }
                    }
                    t.Commit();
                }
                catch (Exception ex) { try { t.Rollback(); } catch (Exception) { } return "批量失败已回滚：" + ex.Message; }
            }
            return "批量确认 " + ok + " 笔，共 +" + sum + " 点券";
        }
        catch (Exception ex) { return "批量对账失败：" + ex.Message; }
        finally { try { c.Close(); } catch (Exception) { } }
    }

    string SearchBox(string q, string ph, string btn, string tab)
    {
        StringBuilder sb = new StringBuilder();
        sb.Append("<div class='card'><form method='post'><input type='hidden' name='op' value='search'/><input type='hidden' name='t' value='" + tab + "'/>");
        sb.Append("<input name='q' value='" + E(q) + "' placeholder='" + E(ph) + "' style='width:64%' maxlength='40'/> <button type='submit'>" + E(btn) + "</button></form>");
        sb.Append("</div>");
        return sb.ToString();
    }

    string ResolveAccount(SqlConnection conn, string q)
    {
        q = (q ?? "").Trim();
        SqlCommand cq = new SqlCommand("SELECT TOP 1 id FROM account WHERE id=@q", conn);
        cq.Parameters.Add("@q", SqlDbType.NVarChar, 50).Value = q;
        object o = cq.ExecuteScalar(); if (o != null && o != DBNull.Value) return Convert.ToString(o);

        SqlCommand cq2 = new SqlCommand("SELECT TOP 1 r.id FROM account_character_ref r INNER JOIN Character c ON r.characterid=c.id WHERE c.name=@n", conn);
        cq2.Parameters.Add("@n", SqlDbType.NVarChar, 128).Value = q;
        object o2 = cq2.ExecuteScalar(); if (o2 != null && o2 != DBNull.Value) return Convert.ToString(o2);

        SqlCommand cq3 = new SqlCommand("SELECT TOP 1 id FROM account_character_ref WHERE charactername=@n", conn);
        cq3.Parameters.Add("@n", SqlDbType.NVarChar, 128).Value = q;
        object o3 = cq3.ExecuteScalar(); if (o3 != null && o3 != DBNull.Value) return Convert.ToString(o3);

        SqlCommand cq4 = new SqlCommand("SELECT TOP 1 idAccount FROM account_pawncoin WHERE idAccount=@q", conn);
        cq4.Parameters.Add("@q", SqlDbType.NVarChar, 50).Value = q;
        object o4 = cq4.ExecuteScalar(); if (o4 != null && o4 != DBNull.Value) return Convert.ToString(o4);
        return null;
    }

    // ============ 概览：服务器状态 ============
    string ServerCard(SqlConnection conn)
    {
        StringBuilder sb = new StringBuilder();
        sb.Append("<div class='card'><div class='t'>服务器状态</div>");

        HashSet<int> listen = ListenSet();
        sb.Append("<div class='grid'>");
        for (int i = 0; i < PORTS.GetLength(0); i++)
        {
            int p = 0; int.TryParse(PORTS[i, 0], out p);
            bool on = listen.Contains(p);
            sb.Append("<span class='pill " + (on ? "up" : "down") + "'>" + E(PORTS[i, 1]) + " <b>" + p + "</b> " + (on ? "监听中" : "未监听") + "</span>");
        }
        sb.Append("</div>");

        string[] kw = new string[] { "GameServer", "LoginServer", "Coordinator", "Auction", "XMLDB", "NpcClient", "redis", "ShopServer", "Messenger" };
        sb.Append("<div class='hr'></div><table><tr><th>进程</th><th>PID</th><th>内存</th></tr>");
        int pc = 0;
        try
        {
            Process[] ps = Process.GetProcesses();
            foreach (Process p in ps)
            {
                string nm = p.ProcessName;
                bool hit = false;
                foreach (string k in kw) if (nm.IndexOf(k, StringComparison.OrdinalIgnoreCase) >= 0) { hit = true; break; }
                if (!hit) continue;
                pc++;
                long mb = 0; try { mb = p.WorkingSet64 / 1048576; } catch (Exception) { }
                sb.Append("<tr><td>" + E(nm) + "</td><td>" + E(p.Id) + "</td><td>" + mb + " MB</td></tr>");
            }
        }
        catch (Exception) { }
        if (pc == 0) sb.Append("<tr><td colspan='3'>没检测到服务端进程（用户手动启动，属正常）</td></tr>");
        sb.Append("</table>");

        sb.Append("<div class='hr'></div><div class='t2'>库内规模</div><div class='kv'>");
        sb.Append("<span>账号 <b>" + Scalar(conn, "SELECT COUNT(*) FROM account") + "</b></span>");
        sb.Append("<span>角色 <b>" + Scalar(conn, "SELECT COUNT(*) FROM Character WHERE delete_time IS NULL") + "</b></span>");
        sb.Append("<span>伙伴 <b>" + Scalar(conn, "SELECT COUNT(*) FROM pet") + "</b></span>");
        sb.Append("<span>物品 <b>" + Scalar(conn, "SELECT COUNT(*) FROM CharItemSmall") + "</b></span>");
        sb.Append("<span>名字登记 <b>" + Scalar(conn, "SELECT COUNT(*) FROM gameid") + "</b></span>");
        sb.Append("</div></div>");
        return sb.ToString();
    }

    string QuickCard()
    {
        StringBuilder sb = new StringBuilder();
        sb.Append("<div class='card'><div class='t'>常用入口</div><div class='kv'>");
        sb.Append("<a class='btn' href='default.aspx?t=acc'>查账号 / 充值</a>");
        sb.Append("<a class='btn' href='default.aspx?t=char'>查角色 / 改金币</a>");
        sb.Append("<a class='btn' href='default.aspx?t=give'>发货中心</a>");
        sb.Append("<a class='btn' href='default.aspx?t=guild'>公会</a>");
        sb.Append("<a class='btn' href='default.aspx?t=maint'>名字卫生 / 日志</a>");
        sb.Append("</div>");
        sb.Append("<div class='hint'>点券=account.points　积分=account.credits　美容点=account_pawncoin.pawncoin　金币=Character.wealth（角色级）</div>");
        sb.Append("</div>");
        return sb.ToString();
    }

    // ============ 账号列表（分页，点进去看详情/充值）============
    string AccListCard(SqlConnection conn, string key, int page)
    {
        int pageSize = 30;
        string k = (key ?? "").Trim();
        StringBuilder sb = new StringBuilder();

        SqlCommand cCount = new SqlCommand("SELECT COUNT(*) FROM account WHERE (@k='' OR id LIKE '%'+@k+'%')", conn);
        cCount.Parameters.Add("@k", SqlDbType.NVarChar, 50).Value = k;
        int total = Convert.ToInt32(cCount.ExecuteScalar());
        int pages = (total + pageSize - 1) / pageSize; if (pages < 1) pages = 1;
        if (page > pages) page = pages;
        int off = (page - 1) * pageSize;

        sb.Append("<div class='card'><div class='t'>账号列表（共 " + total + " 个" + (k == "" ? "" : "，按「" + E(k) + "」过滤") + "，点账号进详情充值）</div>");
        sb.Append("<table><tr><th>账号</th><th>角色</th><th>点券</th><th>积分</th><th>美容点</th><th>状态</th></tr>");

        SqlCommand c = new SqlCommand(
            "SELECT a.id, a.points, a.credits, a.flag, ISNULL(p.pawncoin,0) pawn, " +
            "(SELECT COUNT(*) FROM account_character_ref r WHERE r.id=a.id) chars " +
            "FROM account a LEFT JOIN account_pawncoin p ON p.idAccount=a.id " +
            "WHERE (@k='' OR a.id LIKE '%'+@k+'%') ORDER BY a.id " +
            "OFFSET @off ROWS FETCH NEXT @ps ROWS ONLY", conn);
        c.Parameters.Add("@k", SqlDbType.NVarChar, 50).Value = k;
        c.Parameters.Add("@off", SqlDbType.Int).Value = off;
        c.Parameters.Add("@ps", SqlDbType.Int).Value = pageSize;
        using (SqlDataReader r = c.ExecuteReader())
        {
            bool any = false;
            while (r.Read())
            {
                any = true;
                string id = Convert.ToString(r["id"]);
                int fl = Convert.ToInt32(r["flag"]);
                string st = (fl == 0) ? "正常" : ("flag " + fl);
                sb.Append("<tr><td><a href='default.aspx?t=acc&q=" + HttpUtility.UrlEncode(id) + "'>" + E(id) + "</a></td>");
                sb.Append("<td>" + E(r["chars"]) + "</td><td>" + E(r["points"]) + "</td><td>" + E(r["credits"]) + "</td><td>" + E(r["pawn"]) + "</td><td>" + E(st) + "</td></tr>");
            }
            if (!any) sb.Append("<tr><td colspan='6'>没有账号</td></tr>");
        }
        sb.Append("</table>");

        if (pages > 1)
        {
            sb.Append("<div class='pager'>");
            if (page > 1) sb.Append("<a class='btn' href='default.aspx?t=acc&p=" + (page - 1) + "&q=" + HttpUtility.UrlEncode(k) + "'>上一页</a>");
            sb.Append("<span class='hint'>第 " + page + " / " + pages + " 页</span>");
            if (page < pages) sb.Append("<a class='btn' href='default.aspx?t=acc&p=" + (page + 1) + "&q=" + HttpUtility.UrlEncode(k) + "'>下一页</a>");
            sb.Append("</div>");
        }
        sb.Append("</div>");
        return sb.ToString();
    }

    // ============ 新建账号 ============
    string CreateAccountCard()
    {
        StringBuilder sb = new StringBuilder();
        sb.Append("<div class='card'><div class='t'>新建账号（无注册限制，绕过官网注册页）</div>");
        sb.Append("<form method='post' class='addf' onsubmit=\"return confirm('确认新建这个账号？')\">");
        sb.Append("<input type='hidden' name='op' value='createacc'/><input type='hidden' name='t' value='acc'/>");
        sb.Append("<input name='acc' placeholder='账号ID（4-20 位字母数字）' style='width:210px'/> ");
        sb.Append("<input name='pw' placeholder='密码（4-20 位）' style='width:170px'/> ");
        sb.Append("<input name='maxslot' value='5' title='角色栏位' style='width:52px'/> 栏位 ");
        sb.Append("<button type='submit'>建号</button></form>");
        sb.Append("<div class='hint'>会同时写 account / accountref / account_pawncoin 三张表；请在设置-账号安全里让玩家自己改密码。</div></div>");
        return sb.ToString();
    }

    string DoCreateAccount(string acc, string pw, string slotStr)
    {
        acc = (acc ?? "").Trim(); pw = pw ?? "";
        if (acc.Length < 4 || acc.Length > 20) return "账号 ID 要 4-20 位";
        foreach (char ch in acc) if (!char.IsLetterOrDigit(ch)) return "账号 ID 只能字母和数字";
        if (pw.Length < 4 || pw.Length > 20) return "密码要 4-20 位";
        int maxslot = 5; if (!int.TryParse(slotStr, out maxslot) || maxslot < 0 || maxslot > 20) maxslot = 5;

        string md5;
        MD5 m = MD5.Create();
        byte[] h = m.ComputeHash(Encoding.UTF8.GetBytes(pw));
        StringBuilder s = new StringBuilder();
        for (int i = 0; i < h.Length; i++) s.Append(h[i].ToString("X2"));
        md5 = s.ToString();

        SqlConnection conn = new SqlConnection(ConnString());
        try
        {
            conn.Open(); EnsureLogTable(conn);
            SqlCommand ck = new SqlCommand("SELECT COUNT(*) FROM account WHERE id=@a", conn);
            ck.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
            if (Convert.ToInt32(ck.ExecuteScalar()) > 0) return "账号已存在：" + acc;

            SqlTransaction tx = conn.BeginTransaction();
            try
            {
                SqlCommand ca = new SqlCommand(
                    "INSERT INTO account(id,password,name,serialnumber,email,flag,blocking_date,blocking_duration,points,credits,CumPoints,CumCredits,cumday,leijicz) " +
                    "VALUES(@a,@p,@a,'','',-1,CONVERT(datetime,'2005-08-02'),0,0,0,0,0,0,0)", conn, tx);
                ca.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
                ca.Parameters.Add("@p", SqlDbType.NVarChar, 50).Value = md5;
                ca.ExecuteNonQuery();

                SqlCommand cf = new SqlCommand(
                    "INSERT INTO accountref(id,flag,maxslot,[in],[out],playabletime,supportRace,supportRewardState,lobbyOption,supportLastChangeTime,macroCheckFailure,beginnerFlag,macroCheckSuccess) " +
                    "SELECT @a, flag, @ms, GETDATE(), GETDATE(), playabletime, supportRace, supportRewardState, lobbyOption, supportLastChangeTime, macroCheckFailure, beginnerFlag, macroCheckSuccess " +
                    "FROM (SELECT TOP 1 * FROM accountref WHERE id='1111') t", conn, tx);
                cf.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
                cf.Parameters.Add("@ms", SqlDbType.SmallInt).Value = maxslot;
                int refRows = cf.ExecuteNonQuery();
                if (refRows == 0)
                {
                    SqlCommand cf2 = new SqlCommand(
                        "INSERT INTO accountref(id,flag,maxslot,[in],[out],playabletime,supportRace,supportRewardState,lobbyOption,supportLastChangeTime,macroCheckFailure,beginnerFlag,macroCheckSuccess) " +
                        "SELECT @a, flag, @ms, GETDATE(), GETDATE(), playabletime, supportRace, supportRewardState, lobbyOption, supportLastChangeTime, macroCheckFailure, beginnerFlag, macroCheckSuccess " +
                        "FROM (SELECT TOP 1 * FROM accountref ORDER BY LEN(id), id) t", conn, tx);
                    cf2.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
                    cf2.Parameters.Add("@ms", SqlDbType.SmallInt).Value = maxslot;
                    cf2.ExecuteNonQuery();
                }

                SqlCommand cp = new SqlCommand("IF NOT EXISTS(SELECT 1 FROM account_pawncoin WHERE idAccount=@a) INSERT INTO account_pawncoin(idAccount,pawncoin,updatedate) VALUES(@a,0,GETDATE())", conn, tx);
                cp.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
                cp.ExecuteNonQuery();

                tx.Commit();
                LogOp(conn, "createacc", acc, maxslot, "新号");
                return "已新建账号 " + acc + "（密码 " + pw + "，角色栏位 " + maxslot + "）。让玩家首次登录后自行改密码。";
            }
            catch (Exception ex) { try { tx.Rollback(); } catch (Exception) { } return "建号失败已回滚：" + ex.Message; }
        }
        finally { try { conn.Close(); } catch (Exception) { } }
    }

    // ============ 充值：点券 / 积分 / 美容点 ============
    string DoAdd(string acc, string kind, string amt)
    {
        if (string.IsNullOrEmpty(acc)) return "账号为空";
        int amount; if (!int.TryParse(amt, out amount) || amount == 0) return "数量填个非 0 整数（负数是扣）";
        if (kind != "points" && kind != "credits" && kind != "pawncoin") return "类型不对";
        SqlConnection conn = new SqlConnection(ConnString());
        try
        {
            conn.Open(); EnsureLogTable(conn);
            if (kind == "pawncoin")
            {
                SqlCommand ck0 = new SqlCommand("SELECT COUNT(*) FROM account WHERE id=@a", conn);
                ck0.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
                if (Convert.ToInt32(ck0.ExecuteScalar()) == 0) return "账号不存在：" + acc;
                SqlCommand c = new SqlCommand(
                    "IF NOT EXISTS(SELECT 1 FROM account_pawncoin WHERE idAccount=@a) INSERT INTO account_pawncoin(idAccount,pawncoin,updatedate) VALUES(@a,@n,GETDATE()) " +
                    "ELSE UPDATE account_pawncoin SET pawncoin=pawncoin+@n, updatedate=GETDATE() WHERE idAccount=@a", conn);
                c.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
                c.Parameters.Add("@n", SqlDbType.Int).Value = amount;
                c.ExecuteNonQuery();
                LogOp(conn, "beauty", acc, amount, "美容点");
                SqlCommand cv = new SqlCommand("SELECT ISNULL(pawncoin,0) FROM account_pawncoin WHERE idAccount=@a", conn);
                cv.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
                object nowv = cv.ExecuteScalar();
                return "已充值美容点 " + acc + " " + (amount > 0 ? "+" : "") + amount + "，库里现在是 " + (nowv == null ? "0" : nowv.ToString()) + "（游戏内美容室/角色需重新登录或换线才会刷新）";
            }
            string col = (kind == "points") ? "points" : "credits";
            SqlCommand cu = new SqlCommand("UPDATE account SET " + col + "=" + col + "+@n WHERE id=@a", conn);
            cu.Parameters.Add("@n", SqlDbType.Int).Value = amount;
            cu.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
            if (cu.ExecuteNonQuery() == 0) return "账号不存在：" + acc;
            LogOp(conn, col, acc, amount, "");
            SqlCommand cv2 = new SqlCommand("SELECT ISNULL(" + col + ",0) FROM account WHERE id=@a", conn);
            cv2.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
            object v2 = cv2.ExecuteScalar();
            return "已充值" + (kind == "points" ? "点券 " : "积分 ") + acc + " " + (amount > 0 ? "+" : "") + amount + "，现在是 " + (v2 == null ? "0" : v2.ToString()) + "（商城页点刷新即可看到）";
        }
        finally { try { conn.Close(); } catch (Exception) { } }
    }

    // ============ 角色金币（Character.wealth）============
    string DoGold(string charName, string amt)
    {
        charName = (charName ?? "").Trim();
        int amount; if (!int.TryParse(amt, out amount) || amount == 0) return "金币数量填个非 0 整数（负数是扣）";
        SqlConnection conn = new SqlConnection(ConnString());
        try
        {
            conn.Open(); EnsureLogTable(conn);
            long cid; int before;
            SqlCommand cf = new SqlCommand("SELECT TOP 1 id, ISNULL(wealth,0) FROM Character WHERE name=@n AND delete_time IS NULL", conn);
            cf.Parameters.Add("@n", SqlDbType.VarChar, 50).Value = charName;
            using (SqlDataReader r = cf.ExecuteReader())
            {
                if (!r.Read()) return "没找到角色：" + charName;
                cid = Convert.ToInt64(r[0]); before = Convert.ToInt32(r[1]);
            }
            if (before + amount < 0) return "扣多了，当前金币只有 " + before;
            SqlCommand cu = new SqlCommand("UPDATE Character SET wealth=ISNULL(wealth,0)+@n WHERE id=@c", conn);
            cu.Parameters.Add("@n", SqlDbType.Int).Value = amount;
            cu.Parameters.Add("@c", SqlDbType.BigInt).Value = cid;
            cu.ExecuteNonQuery();
            LogOp(conn, "gold", charName, amount, "before=" + before);
            return "已给角色 " + charName + " 金币 " + (amount > 0 ? "+" : "") + amount + "（原 " + before + "）";
        }
        finally { try { conn.Close(); } catch (Exception) { } }
    }

    // ============ 发物品（CharItemSmall + ItemSmallID）============
    string DoGiveItem(string charName, string clsStr, string qtyStr)
    {
        charName = (charName ?? "").Trim();
        int cls; if (!int.TryParse(clsStr, out cls) || cls <= 0) return "物品编号不对";
        int qty; if (!int.TryParse(qtyStr, out qty) || qty <= 0) qty = 1;
        if (qty > 30) return "一次最多 30 件，分几次发";

        SqlConnection conn = new SqlConnection(ConnString());
        try
        {
            conn.Open(); EnsureLogTable(conn);
            long cid;
            SqlCommand cf = new SqlCommand("SELECT TOP 1 id FROM Character WHERE name=@n AND delete_time IS NULL", conn);
            cf.Parameters.Add("@n", SqlDbType.VarChar, 50).Value = charName;
            object oc = cf.ExecuteScalar();
            if (oc == null || oc == DBNull.Value) return "没找到角色：" + charName;
            cid = Convert.ToInt64(oc);

            List<string> notes = new List<string>();
            SqlTransaction tx = conn.BeginTransaction(System.Data.IsolationLevel.Serializable);
            try
            {
                long maxId = 0;
                SqlCommand cm = new SqlCommand("SELECT ISNULL(MAX(id),0) FROM ItemSmallID", conn, tx);
                maxId = Convert.ToInt64(cm.ExecuteScalar());
                SqlCommand cm2 = new SqlCommand("SELECT ISNULL(MAX(itemID),0) FROM CharItemSmall", conn, tx);
                long m2 = Convert.ToInt64(cm2.ExecuteScalar());
                if (m2 > maxId) maxId = m2;

                HashSet<string> used = new HashSet<string>();
                SqlCommand cs = new SqlCommand("SELECT pos_x, pos_y FROM CharItemSmall WHERE id=@c AND pocketid=2", conn, tx);
                cs.Parameters.Add("@c", SqlDbType.BigInt).Value = cid;
                using (SqlDataReader r = cs.ExecuteReader())
                {
                    while (r.Read()) used.Add(r.GetInt32(0) + "," + r.GetInt32(1));
                }

                // 优先塞进“整行都空”的格子（从最下一行往上），避免压到 2x2 之类多格物品；不够再逐格兜底
                List<int[]> slots = new List<int[]>();
                HashSet<string> taken = new HashSet<string>();
                for (int y = 9; y >= 0 && slots.Count < qty; y--)
                {
                    bool emptyRow = true;
                    for (int x = 0; x < 10; x++) { if (used.Contains(x + "," + y)) { emptyRow = false; break; } }
                    if (!emptyRow) continue;
                    for (int x = 0; x < 10 && slots.Count < qty; x++) { slots.Add(new int[] { x, y }); taken.Add(x + "," + y); }
                }
                for (int y = 0; y < 10 && slots.Count < qty; y++)
                    for (int x = 0; x < 10 && slots.Count < qty; x++)
                        if (!used.Contains(x + "," + y) && !taken.Contains(x + "," + y)) slots.Add(new int[] { x, y });
                if (slots.Count < qty) { tx.Rollback(); return "主背包空位不够（找到 " + slots.Count + " 格，要 " + qty + " 格），先清点东西再发"; }

                StringBuilder ids = new StringBuilder();
                for (int i = 0; i < qty; i++)
                {
                    long iid = ++maxId;
                    SqlCommand ci = new SqlCommand(
                        "INSERT INTO CharItemSmall(id,itemID,itemLoc,pocketid,class,pos_x,pos_y,varint,color_01,color_02,color_03,price,bundle,linked_pocket,flag,durability,sellingprice,expiration,update_time) " +
                        "VALUES(@c,@iid,0,2,@cls,@x,@y,0,0,0,0,0,1,0,1,0,0,0,GETDATE())", conn, tx);
                    ci.Parameters.Add("@c", SqlDbType.BigInt).Value = cid;
                    ci.Parameters.Add("@iid", SqlDbType.BigInt).Value = iid;
                    ci.Parameters.Add("@cls", SqlDbType.Int).Value = cls;
                    ci.Parameters.Add("@x", SqlDbType.Int).Value = slots[i][0];
                    ci.Parameters.Add("@y", SqlDbType.Int).Value = slots[i][1];
                    ci.ExecuteNonQuery();

                    SqlCommand cid2 = new SqlCommand("INSERT INTO ItemSmallID(id,itemLoc) VALUES(@iid,0)", conn, tx);
                    cid2.Parameters.Add("@iid", SqlDbType.BigInt).Value = iid;
                    cid2.ExecuteNonQuery();
                    if (i > 0) ids.Append(",");
                    ids.Append(iid);
                }
                tx.Commit();

                string itemName = LookupItemName(cls);
                LogOp(conn, "giveitem", charName, qty, "class=" + cls + " " + itemName + " ids=" + ids.ToString());
                return "已给角色 " + charName + " 发放「" + itemName + "」×" + qty + "（编号 " + cls + "，实例 " + ids.ToString() + "）。重新登录角色即可在背包看到。";
            }
            catch (Exception ex) { try { tx.Rollback(); } catch (Exception) { } return "发放失败已回滚：" + ex.Message; }
        }
        finally { try { conn.Close(); } catch (Exception) { } }
    }

    string LookupItemName(int cls)
    {
        try
        {
            Dictionary<int, string> d = ItemMap();
            if (d.ContainsKey(cls)) return d[cls];
        }
        catch (Exception) { }
        return "编号 " + cls;
    }

    string ItemCenter(SqlConnection conn, string key, string charHint)
    {
        StringBuilder sb = new StringBuilder();
        sb.Append("<div class='card'><div class='t'>发货中心（物品直接进主背包）</div>");
        sb.Append("<form method='post'><input type='hidden' name='op' value='itemsearch'/><input type='hidden' name='t' value='give'/>");
        sb.Append("<input name='itemkey' value='" + E(key) + "' placeholder='物品名关键词，如 美容券 / 染发' style='width:50%'/> ");
        sb.Append("<input name='q' value='" + E(charHint) + "' placeholder='角色名' style='width:26%'/> ");
        sb.Append("<button type='submit'>搜索</button></form>");
        sb.Append("<div class='hint'>搜到列表后，确认左边的角色名和数量，点「发」即可。也可在下面直接用编号发。</div></div>");

        if (!string.IsNullOrEmpty(key))
        {
            string k = key.Trim();
            int cnt = 0;
            StringBuilder rows = new StringBuilder();
            foreach (string f in ITEMDB)
            {
                if (!File.Exists(f)) continue;
                try
                {
                    using (StreamReader sr = new StreamReader(f, Encoding.UTF8, true))
                    {
                        string line;
                        while ((line = sr.ReadLine()) != null)
                        {
                            string[] p = line.Split('\t');
                            if (p.Length < 2) continue;
                            string nm = p[1].Trim();
                            if (nm.IndexOf(k, StringComparison.OrdinalIgnoreCase) < 0) continue;
                            if (nm.Length > 40 || nm.IndexOf("\\n") >= 0) continue;   // 跳过描述性长条目
                            cnt++;
                            if (cnt > 60) break;
                            rows.Append("<tr><td>" + E(p[0]) + "</td><td>" + E(nm) + "</td><td>");
                            rows.Append("<form method='post' style='display:flex;gap:4px'><input type='hidden' name='op' value='giveitem'/><input type='hidden' name='t' value='give'/><input type='hidden' name='clsid' value='" + E(p[0]) + "'/>");
                            rows.Append("<input name='chargname' value='" + E(charHint) + "' placeholder='角色名' style='width:110px'/>");
                            rows.Append("<input name='qty' value='1' style='width:46px'/>");
                            rows.Append("<button type='submit' class='sm'>发</button></form></td></tr>");
                        }
                    }
                }
                catch (Exception) { }
                if (cnt > 60) break;
            }
            sb.Append("<div class='card'><div class='t2'>「" + E(k) + "」的搜索结果（最多 60 条）</div><table><tr><th>编号</th><th>名称</th><th>发</th></tr>");
            if (cnt == 0) sb.Append("<tr><td colspan='3'>没搜到，换个关键词或用编号直接发</td></tr>");
            else sb.Append(rows.ToString());
            sb.Append("</table></div>");
        }

        sb.Append(CommonItemsCard(charHint));
        sb.Append(CatsCard(charHint));

        sb.Append("<div class='card'><div class='t2'>按编号直接发</div>");
        sb.Append("<form method='post' class='addf'><input type='hidden' name='op' value='giveitem'/><input type='hidden' name='t' value='give'/>");
        sb.Append("<input name='chargname' placeholder='角色名' style='width:150px'/> ");
        sb.Append("<input name='clsid' placeholder='物品编号' style='width:120px'/> ");
        sb.Append("<input name='qty' value='1' style='width:56px'/> <button type='submit'>发放</button></form>");
        sb.Append("<div class='hint'>物品编号＝客户端 itemdb 第一列。不知道编号就用上面的清单或分类。</div></div>");
        return sb.ToString();
    }

    // 常用发放清单（编号 / 名称 / 分类）
    static readonly string[][] GMITEMS = new string[][] {
        new string[] { "59715", "蓬松齐刘海发型美容券（男式）", "发型" },
        new string[] { "59716", "贵族发型美容券（男式）", "发型" },
        new string[] { "59717", "运动男孩发型美容券（男式）", "发型" },
        new string[] { "59718", "优雅的发型美容券（女式）", "发型" },
        new string[] { "59720", "长卷马尾美容券（女式）", "发型" },
        new string[] { "59721", "欧兰发型美容券（男式）", "发型" },
        new string[] { "59722", "萩发型美容券（男式）", "发型" },
        new string[] { "1161", "染色药水", "染色" },
        new string[] { "1167", "固定颜色染色药水", "染色" },
        new string[] { "61387", "染发剂礼箱", "染色" },
        new string[] { "1140", "女神的翅膀", "翅膀" },
        new string[] { "1148", "红色女神翅膀", "翅膀" },
        new string[] { "1164", "蜜蜡翅膀", "翅膀" },
        new string[] { "1170", "伊比低级魔族通行证", "通行证" },
        new string[] { "1171", "伊比中级魔族通行证", "通行证" },
        new string[] { "919", "生命药水 10 点", "药水" },
        new string[] { "920", "生命药水 30 点", "药水" },
        new string[] { "361", "花边礼服", "时装" },
        new string[] { "324", "剑士学校校服", "时装" },
        new string[] { "515", "托克帽子", "时装" },
        new string[] { "786", "燕型盾牌", "装备" },
        new string[] { "247", "护身符", "杂项" },
        new string[] { "1328", "宝箱的钥匙", "杂项" },
        new string[] { "36225", "圣诞彩袜礼盒", "礼盒" },
        new string[] { "39495", "初夏缤纷礼盒", "礼盒" },
        new string[] { "921", "生命药水 50 点", "药水" },
        new string[] { "924", "魔法药水 10 点", "药水" },
        new string[] { "926", "魔法药水 50 点", "药水" },
        new string[] { "929", "体力药水 10 点", "药水" },
        new string[] { "931", "体力药水 50 点", "药水" },
        new string[] { "1139", "凤凰羽毛", "杂项" },
        new string[] { "1169", "宠物用宠物羽毛", "宠物" },
        new string[] { "1172", "伊比高级魔族通行证", "通行证" },
        new string[] { "918", "制作药水工具", "工具" },
        new string[] { "993", "裁缝工具箱", "工具" },
        new string[] { "995", "绷带", "工具" },
        new string[] { "4175", "帐篷工具", "工具" },
        new string[] { "6934", "纺织机", "工具" },
        new string[] { "47355", "神秘篝火工具", "工具" },
        new string[] { "34458", "执事服饰（男性伙伴）", "伙伴" },
        new string[] { "34459", "女仆服饰（女性伙伴）", "伙伴" },
        new string[] { "34460", "执事鞋子（男性伙伴）", "伙伴" },
        new string[] { "36100", "爱蕾雯的背包", "时装" }
    };

    string CommonItemsCard(string charHint)
    {
        StringBuilder sb = new StringBuilder();
        sb.Append("<div class='card'><div class='t'>常用物品清单（点「发」直接给）</div>");
        sb.Append("<div class='hint'>先在上面搜索框填好角色名再来点，或每行自己填。全部是客户端 itemdb 里能查到的真实编号。</div>");
        sb.Append("<form method='post' class='batch'><input type='hidden' name='op' value='giveitemmulti'/><input type='hidden' name='t' value='give'/>");
        sb.Append("<span class='batchlbl'>批量发</span>");
        sb.Append("<label>编号 <input name='clsid' placeholder='如 1161'/></label>");
        sb.Append("<label>数量 <input name='qty' value='1'/></label>");
        sb.Append("<label class='grow'>角色名 <input name='chargnames' placeholder='多个角色名，逗号或换行分隔，最多 50 个'/></label>");
        sb.Append("<button type='submit'>批量发</button></form>");
        sb.Append("<table><tr><th>编号</th><th>物品</th><th>分类</th><th>发</th></tr>");
        for (int i = 0; i < GMITEMS.Length; i++)
        {
            string[] it = GMITEMS[i];
            sb.Append("<tr><td>" + it[0] + "</td><td>" + E(it[1]) + "</td><td>" + E(it[2]) + "</td><td>");
            sb.Append("<form method='post' style='display:flex;gap:4px'><input type='hidden' name='op' value='giveitem'/><input type='hidden' name='t' value='give'/><input type='hidden' name='clsid' value='" + it[0] + "'/>");
            sb.Append("<input name='chargname' value='" + E(charHint) + "' placeholder='角色名' style='width:110px'/>");
            sb.Append("<input name='qty' value='1' style='width:44px'/>");
            sb.Append("<button type='submit' class='sm'>发</button></form></td></tr>");
        }
        sb.Append("</table></div>");
        return sb.ToString();
    }

    string CatsCard(string charHint)
    {
        string[] cats = new string[] { "美容券", "染发", "染色", "礼服", "翅膀", "通行证", "药水", "礼盒", "帽子", "手套", "鞋子", "盾牌", "弓", "剑", "法杖", "披风", "校服", "护身符" };
        StringBuilder sb = new StringBuilder();
        sb.Append("<div class='card'><div class='t'>按分类翻（点一下＝按这个名字搜前 60 条）</div><div class='grid'>");
        foreach (string c in cats)
        {
            string url = "default.aspx?t=give&q=" + HttpUtility.UrlEncode(charHint ?? "") + "&itemkey=" + HttpUtility.UrlEncode(c);
            sb.Append("<a class='btn' href='" + url + "'>" + E(c) + "</a>");
        }
        sb.Append("</div><div class='hint'>中文名搜不到就换简称（比如「美容券」「染色」「药水」），或者直接问我要编号。</div></div>");
        return sb.ToString();
    }

    // ============ 改密码（MD5 大写） ============
    string DoPasswd(string acc, string newpw)
    {
        if (string.IsNullOrEmpty(acc)) return "账号为空";
        if (string.IsNullOrEmpty(newpw) || newpw.Length < 4) return "新密码至少 4 位";
        MD5 md5 = MD5.Create();
        byte[] h = md5.ComputeHash(Encoding.UTF8.GetBytes(newpw));
        StringBuilder s = new StringBuilder();
        for (int i = 0; i < h.Length; i++) s.Append(h[i].ToString("X2"));
        SqlConnection conn = new SqlConnection(ConnString());
        try
        {
            conn.Open(); EnsureLogTable(conn);
            SqlCommand cu = new SqlCommand("UPDATE account SET password=@p WHERE id=@a", conn);
            cu.Parameters.Add("@p", SqlDbType.NVarChar, 50).Value = s.ToString();
            cu.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
            if (cu.ExecuteNonQuery() == 0) return "账号不存在：" + acc;
            LogOp(conn, "passwd", acc, 0, "");
            return "账号 " + acc + " 的密码已改（MD5 大写，与登录器一致）";
        }
        finally { try { conn.Close(); } catch (Exception) { } }
    }

    // ============ 封停 / 解封 ============
    // 事实：库内正常账号 account.flag 全部是 -1（位掩码全开）。所以封停只动 blocking_date/blocking_duration，
    //       不再改 flag（旧版写 flag=1 / flag|1，对 -1 等于没变；解封写 flag=0 反而会把正常号改成 0，属破坏性写法）
    string DoBlock(string acc, string daysStr, bool block)
    {
        if (string.IsNullOrEmpty(acc)) return "账号为空";
        int days; if (!int.TryParse(daysStr, out days) || days < 0) days = 0;
        SqlConnection conn = new SqlConnection(ConnString());
        try
        {
            conn.Open(); EnsureLogTable(conn);
            if (!block)
            {
                SqlCommand cu = new SqlCommand("UPDATE account SET blocking_duration=0 WHERE id=@a", conn);
                cu.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
                if (cu.ExecuteNonQuery() == 0) return "账号不存在：" + acc;
                LogOp(conn, "unblock", acc, 0, "duration 归零，flag 不动");
                return "已解封账号 " + acc + "（封停时长归零，flag 保持原值）";
            }
            int dur = days * 1440;
            SqlCommand cb = new SqlCommand("UPDATE account SET blocking_date=GETDATE(), blocking_duration=@d WHERE id=@a", conn);
            cb.Parameters.Add("@d", SqlDbType.SmallInt).Value = (dur > 32767 ? 32767 : dur);
            cb.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
            if (cb.ExecuteNonQuery() == 0) return "账号不存在：" + acc;
            LogOp(conn, "block", acc, days, "只写 blocking_duration=" + dur + " 分钟，未改 flag");
            return "已封停账号 " + acc + (days > 0 ? "（" + days + " 天 / " + dur + " 分钟）" : "（时长 0＝永久）") + "；flag 未动";
        }
        finally { try { conn.Close(); } catch (Exception) { } }
    }

    // 修复被旧版封停/解封改坏的 flag（正常应为 -1）
    string DoFixFlag(string acc)
    {
        if (string.IsNullOrEmpty(acc)) return "账号为空";
        SqlConnection conn = new SqlConnection(ConnString());
        try
        {
            conn.Open(); EnsureLogTable(conn);
            SqlCommand cq = new SqlCommand("SELECT flag FROM account WHERE id=@a", conn);
            cq.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
            object o = cq.ExecuteScalar();
            if (o == null || o == DBNull.Value) return "账号不存在：" + acc;
            int before = Convert.ToInt32(o);
            if (before == -1) return "账号 " + acc + " 的 flag 已经是 -1，无需修复";
            SqlCommand cu = new SqlCommand("UPDATE account SET flag=-1 WHERE id=@a", conn);
            cu.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
            cu.ExecuteNonQuery();
            LogOp(conn, "fixflag", acc, before, "flag " + before + " -> -1");
            return "账号 " + acc + " 的 flag 由 " + before + " 修回 -1（正常值）";
        }
        finally { try { conn.Close(); } catch (Exception) { } }
    }

    // ============ 背包物品回收（删前整行进回收站，可恢复）============
    string DoDeleteItem(string charName, string itemIdStr)
    {
        charName = (charName ?? "").Trim();
        long iid; if (!long.TryParse((itemIdStr ?? "").Trim(), out iid) || iid <= 0) return "物品实例 ID 不对";
        SqlConnection conn = new SqlConnection(ConnString());
        try
        {
            conn.Open(); EnsureLogTable(conn); EnsureArchiveTable(conn);
            SqlCommand cf = new SqlCommand("SELECT TOP 1 id FROM Character WHERE name=@n AND delete_time IS NULL", conn);
            cf.Parameters.Add("@n", SqlDbType.VarChar, 128).Value = charName;
            object oc = cf.ExecuteScalar();
            if (oc == null || oc == DBNull.Value) return "没找到角色：" + charName;
            long cid = Convert.ToInt64(oc);

            SqlTransaction tx = conn.BeginTransaction(System.Data.IsolationLevel.Serializable);
            try
            {
                int cls = 0; int bundle = 0;
                SqlCommand cg = new SqlCommand("SELECT class, bundle FROM CharItemSmall WHERE id=@c AND itemID=@i", conn, tx);
                cg.Parameters.Add("@c", SqlDbType.BigInt).Value = cid;
                cg.Parameters.Add("@i", SqlDbType.BigInt).Value = iid;
                using (SqlDataReader r = cg.ExecuteReader())
                {
                    if (!r.Read()) { tx.Rollback(); return "没找到这件物品（可能已经被删了）"; }
                    cls = Convert.ToInt32(r["class"]); bundle = Convert.ToInt32(r["bundle"]);
                }

                SqlCommand ca = new SqlCommand(
                    "INSERT INTO gm_item_archive(char_id,char_name,itemID,itemLoc,pocketid,class,pos_x,pos_y,varint,color_01,color_02,color_03,price,bundle,linked_pocket,flag,durability,sellingprice,expiration,deleted_at,restored) " +
                    "SELECT s.id,@cn,s.itemID,s.itemLoc,s.pocketid,s.class,s.pos_x,s.pos_y,s.varint,s.color_01,s.color_02,s.color_03,s.price,s.bundle,s.linked_pocket,s.flag,s.durability,s.sellingprice,s.expiration,GETDATE(),0 " +
                    "FROM CharItemSmall s WHERE s.id=@c AND s.itemID=@i", conn, tx);
                ca.Parameters.Add("@cn", SqlDbType.VarChar, 50).Value = charName;
                ca.Parameters.Add("@c", SqlDbType.BigInt).Value = cid;
                ca.Parameters.Add("@i", SqlDbType.BigInt).Value = iid;
                if (ca.ExecuteNonQuery() != 1) { tx.Rollback(); return "归档失败，没删（再试一次）"; }

                SqlCommand cd = new SqlCommand("DELETE FROM CharItemSmall WHERE id=@c AND itemID=@i", conn, tx);
                cd.Parameters.Add("@c", SqlDbType.BigInt).Value = cid;
                cd.Parameters.Add("@i", SqlDbType.BigInt).Value = iid;
                cd.ExecuteNonQuery();

                SqlCommand cd2 = new SqlCommand("DELETE FROM ItemSmallID WHERE id=@i", conn, tx);
                cd2.Parameters.Add("@i", SqlDbType.BigInt).Value = iid;
                cd2.ExecuteNonQuery();
                tx.Commit();

                string nm = LookupItemName(cls);
                LogOp(conn, "delitem", charName, bundle, "itemID=" + iid + " class=" + cls + " " + nm);
                return "已从 " + charName + " 的背包移除「" + nm + "」×" + bundle + "（实例 " + iid + "）。要反悔去维护页回收站点恢复。";
            }
            catch (Exception ex) { try { tx.Rollback(); } catch (Exception) { } return "移除失败已回滚：" + ex.Message; }
        }
        finally { try { conn.Close(); } catch (Exception) { } }
    }

    // 从回收站恢复（原实例 ID 与原格位都空着才原样放回，否则不动）
    string DoRestoreItem(string aidStr)
    {
        long aid; if (!long.TryParse((aidStr ?? "").Trim(), out aid) || aid <= 0) return "回收站编号不对";
        SqlConnection conn = new SqlConnection(ConnString());
        try
        {
            conn.Open(); EnsureLogTable(conn); EnsureArchiveTable(conn);
            long cid = 0, iid = 0; int restored = 0, pocket = 0, px = 0, py = 0, cls = 0, loc = 0;
            SqlCommand cq = new SqlCommand("SELECT char_id,itemID,restored,pocketid,pos_x,pos_y,class,itemLoc FROM gm_item_archive WHERE archive_id=@a", conn);
            cq.Parameters.Add("@a", SqlDbType.BigInt).Value = aid;
            using (SqlDataReader r = cq.ExecuteReader())
            {
                if (!r.Read()) return "回收站里没有这条记录";
                cid = Convert.ToInt64(r["char_id"]); iid = Convert.ToInt64(r["itemID"]);
                restored = Convert.ToInt32(r["restored"]); pocket = Convert.ToInt32(r["pocketid"]);
                px = Convert.ToInt32(r["pos_x"]); py = Convert.ToInt32(r["pos_y"]); cls = Convert.ToInt32(r["class"]);
                loc = Convert.ToInt32(r["itemLoc"]);
            }
            if (restored == 1) return "这条已经恢复过了，不用再恢复";

            int busyId = Scalar(conn, "SELECT COUNT(*) FROM CharItemSmall WHERE itemID=" + iid);
            if (busyId > 0) return "原实例 ID " + iid + " 已被别的物品占用，不能原样恢复";
            int busySlot = Scalar(conn, "SELECT COUNT(*) FROM CharItemSmall WHERE id=" + cid + " AND pocketid=" + pocket + " AND pos_x=" + px + " AND pos_y=" + py);
            if (busySlot > 0) return "原格位（" + px + "," + py + "）已被占，先清空那格再恢复";

            SqlTransaction tx = conn.BeginTransaction();
            try
            {
                SqlCommand ci = new SqlCommand(
                    "INSERT INTO CharItemSmall(id,itemID,itemLoc,pocketid,class,pos_x,pos_y,varint,color_01,color_02,color_03,price,bundle,linked_pocket,flag,durability,sellingprice,expiration,update_time) " +
                    "SELECT char_id,itemID,itemLoc,pocketid,class,pos_x,pos_y,varint,color_01,color_02,color_03,price,bundle,linked_pocket,flag,durability,sellingprice,expiration,GETDATE() " +
                    "FROM gm_item_archive WHERE archive_id=@a", conn, tx);
                ci.Parameters.Add("@a", SqlDbType.BigInt).Value = aid;
                ci.ExecuteNonQuery();

                SqlCommand c2 = new SqlCommand("INSERT INTO ItemSmallID(id,itemLoc) VALUES(@i,@l)", conn, tx);
                c2.Parameters.Add("@i", SqlDbType.BigInt).Value = iid;
                c2.Parameters.Add("@l", SqlDbType.TinyInt).Value = loc;
                c2.ExecuteNonQuery();

                SqlCommand c3 = new SqlCommand("UPDATE gm_item_archive SET restored=1 WHERE archive_id=@a", conn, tx);
                c3.Parameters.Add("@a", SqlDbType.BigInt).Value = aid;
                c3.ExecuteNonQuery();
                tx.Commit();

                LogOp(conn, "restoreitem", "archive#" + aid, 1, "itemID=" + iid + " class=" + cls);
                return "已恢复「" + LookupItemName(cls) + "」（实例 " + iid + "）到原格位；角色重新登录可见。";
            }
            catch (Exception ex) { try { tx.Rollback(); } catch (Exception) { } return "恢复失败已回滚：" + ex.Message; }
        }
        finally { try { conn.Close(); } catch (Exception) { } }
    }

    // ============ 删伙伴（女仆糯糯这类）：ref + pet + skill + 名字登记 一起清 ============
    // 事实：pet.name 存的是「名字+ID」拼接串，account_pet_ref.petname 才是显示名；gameid.id 与 pet.id 同值、flag=2
    string DoDeletePet(string acc, string petIdStr)
    {
        acc = (acc ?? "").Trim();
        long pid; if (!long.TryParse((petIdStr ?? "").Trim(), out pid) || pid <= 0) return "伙伴 ID 不对";
        SqlConnection conn = new SqlConnection(ConnString());
        try
        {
            conn.Open(); EnsureLogTable(conn);
            string shown = "";
            SqlCommand cq = new SqlCommand("SELECT TOP 1 petname FROM account_pet_ref WHERE id=@a AND petid=@p", conn);
            cq.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = acc;
            cq.Parameters.Add("@p", SqlDbType.BigInt).Value = pid;
            object o = cq.ExecuteScalar();
            if (o == null || o == DBNull.Value) return "账号 " + acc + " 名下没有这个伙伴";
            shown = Convert.ToString(o);

            int refs = Scalar(conn, "SELECT COUNT(*) FROM account_pet_ref WHERE petid=" + pid);
            if (refs > 1) return "这只伙伴被 " + refs + " 个账号引用，先人工确认再删（脚本不动）";

            SqlTransaction tx = conn.BeginTransaction(System.Data.IsolationLevel.Serializable);
            try
            {
                SqlCommand c1 = new SqlCommand("DELETE FROM pet_skill WHERE id=@p", conn, tx);
                c1.Parameters.Add("@p", SqlDbType.BigInt).Value = pid; c1.ExecuteNonQuery();

                SqlCommand c2 = new SqlCommand("DELETE FROM account_pet_ref WHERE id=@a AND petid=@p", conn, tx);
                c2.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = acc;
                c2.Parameters.Add("@p", SqlDbType.BigInt).Value = pid; c2.ExecuteNonQuery();

                SqlCommand c3 = new SqlCommand("DELETE FROM pet WHERE id=@p", conn, tx);
                c3.Parameters.Add("@p", SqlDbType.BigInt).Value = pid; c3.ExecuteNonQuery();

                SqlCommand c4 = new SqlCommand("DELETE FROM gameid WHERE id=@p AND flag=2", conn, tx);
                c4.Parameters.Add("@p", SqlDbType.BigInt).Value = pid; c4.ExecuteNonQuery();
                tx.Commit();

                LogOp(conn, "delpet", acc, 0, "petid=" + pid + " name=" + shown);
                return "已删除账号 " + acc + " 的伙伴「" + shown + "」（名字已从 gameid 释放，可以重新建同名伙伴）";
            }
            catch (Exception ex) { try { tx.Rollback(); } catch (Exception) { } return "删伙伴失败已回滚：" + ex.Message; }
        }
        finally { try { conn.Close(); } catch (Exception) { } }
    }

    // ============ 批量发物品：多个角色名一次发 ============
    string DoGiveItemMulti(string namesRaw, string clsStr, string qtyStr)
    {
        int cls; if (!int.TryParse(clsStr, out cls) || cls <= 0) return "物品编号不对";
        if (string.IsNullOrEmpty(namesRaw)) return "角色名单是空的";
        char[] sep = new char[] { ',', '，', '\n', '\r', ' ', '\t', ';', '；', '、' };
        string[] arr = namesRaw.Split(sep, StringSplitOptions.RemoveEmptyEntries);
        List<string> names = new List<string>();
        foreach (string s in arr)
        {
            string t = s.Trim();
            if (t.Length == 0) continue;
            if (!names.Contains(t)) names.Add(t);
        }
        if (names.Count == 0) return "没解析出角色名";
        if (names.Count > 50) return "一次最多 50 个角色（现在 " + names.Count + " 个），分几批发";

        int ok = 0; StringBuilder bad = new StringBuilder();
        foreach (string n in names)
        {
            string r = DoGiveItem(n, clsStr, qtyStr);
            if (r.StartsWith("已给角色")) ok++;
            else bad.Append("［" + n + "］" + r + "；");
        }
        string nm = LookupItemName(cls);
        string msg = "批量发放「" + nm + "」：成功 " + ok + " / " + names.Count;
        if (bad.Length > 0) msg += "。失败：" + bad.ToString();
        return msg;
    }

    // ============ 发角色卡 ============
    string DoIssueCard(string acc, string cardno)
    {
        if (string.IsNullOrEmpty(acc)) return "账号为空";
        cardno = (cardno ?? "").Trim();
        if (cardno.Length == 0) return "卡号为空，例如 3016";
        foreach (char ch in cardno) if (ch < '0' || ch > '9') return "卡号只能是数字，例如 3016";
        SqlConnection conn = new SqlConnection(ConnString());
        try
        {
            conn.Open(); EnsureLogTable(conn);
            SqlCommand ck = new SqlCommand("SELECT COUNT(*) FROM account WHERE id=@a", conn);
            ck.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
            if (Convert.ToInt32(ck.ExecuteScalar()) == 0) return "账号不存在：" + acc;
            string serial = "100_" + cardno;
            SqlConnection shop = new SqlConnection(ShopConnString());
            try
            {
                shop.Open();
                SqlCommand ins = new SqlCommand("INSERT INTO shop_charactercard(id, tid, type, status, created) VALUES(@a, @t, @ty, 0, GETDATE())", shop);
                ins.Parameters.Add("@a", SqlDbType.Char, 32).Value = acc;
                ins.Parameters.Add("@t", SqlDbType.Char, 36).Value = Guid.NewGuid().ToString().ToUpper();
                ins.Parameters.Add("@ty", SqlDbType.VarChar, 8).Value = serial;
                ins.ExecuteNonQuery();
            }
            finally { try { shop.Close(); } catch (Exception) { } }
            LogOp(conn, "issucard", acc, 1, serial);
            return "已给账号 " + acc + " 发卡 " + serial + "（回角色选择界面即可看到）";
        }
        finally { try { conn.Close(); } catch (Exception) { } }
    }

    // ============ 删商城角色卡（status=0 未使用的卡）============
    string DoDeleteCard(string acc, string cardidStr)
    {
        long cardid; if (!long.TryParse((cardidStr ?? "").Trim(), out cardid) || cardid <= 0) return "cardid 不对";
        SqlConnection shop = new SqlConnection(ShopConnString());
        try
        {
            shop.Open();
            SqlCommand ck = new SqlCommand("SELECT status FROM shop_charactercard WHERE cardid=@c", shop);
            ck.Parameters.Add("@c", SqlDbType.BigInt).Value = cardid;
            object o = ck.ExecuteScalar();
            if (o == null || o == DBNull.Value) { shop.Close(); return "没有 cardid=" + cardid + " 这张卡"; }
            int st = Convert.ToInt32(o);
            if (st != 0)
            {
                shop.Close();
                return "这张卡已经用过了（status=" + st + "，角色已创建），不能删，删了角色卡记录会跟角色对不上";
            }
            SqlCommand c = new SqlCommand("DELETE FROM shop_charactercard WHERE cardid=@c AND (@a='' OR RTRIM(id)=@a)", shop);
            c.Parameters.Add("@c", SqlDbType.BigInt).Value = cardid;
            c.Parameters.Add("@a", SqlDbType.VarChar, 40).Value = (acc ?? "").Trim();
            int n = c.ExecuteNonQuery();
            if (n == 0) return "没删掉：账号跟卡对不上（cardid " + cardid + " / " + (acc ?? "") + "）";
            SqlConnection conn = new SqlConnection(ConnString());
            try { conn.Open(); EnsureLogTable(conn); LogOp(conn, "delcard", (acc ?? "").Trim(), (int)cardid, "删未使用角色卡"); }
            finally { try { conn.Close(); } catch (Exception) { } }
            return "已删除未使用的角色卡 cardid=" + cardid + "（账号 " + acc + "）";
        }
        finally { try { shop.Close(); } catch (Exception) { } }
    }

    // ============ 删商城伙伴卡（status=0 未使用的卡）============
    string DoDeletePetCard(string acc, string cardidStr)
    {
        long cardid; if (!long.TryParse((cardidStr ?? "").Trim(), out cardid) || cardid <= 0) return "cardid 不对";
        SqlConnection shop = new SqlConnection(ShopConnString());
        try
        {
            shop.Open();
            SqlCommand ck = new SqlCommand("SELECT status FROM shop_petcard WHERE cardid=@c", shop);
            ck.Parameters.Add("@c", SqlDbType.BigInt).Value = cardid;
            object o = ck.ExecuteScalar();
            if (o == null || o == DBNull.Value) { shop.Close(); return "没有 cardid=" + cardid + " 这张伙伴卡"; }
            int st = Convert.ToInt32(o);
            if (st != 0)
            {
                shop.Close();
                return "这张伙伴卡已经用过了（status=" + st + "，伙伴已创建），不能删，删了卡记录会跟伙伴对不上";
            }
            SqlCommand c = new SqlCommand("DELETE FROM shop_petcard WHERE cardid=@c AND (@a='' OR RTRIM(id)=@a)", shop);
            c.Parameters.Add("@c", SqlDbType.BigInt).Value = cardid;
            c.Parameters.Add("@a", SqlDbType.VarChar, 40).Value = (acc ?? "").Trim();
            int n = c.ExecuteNonQuery();
            if (n == 0) return "没删掉：账号跟卡对不上（cardid " + cardid + " / " + (acc ?? "") + "）";
            SqlConnection conn = new SqlConnection(ConnString());
            try { conn.Open(); EnsureLogTable(conn); LogOp(conn, "delpetcard", (acc ?? "").Trim(), (int)cardid, "删未使用伙伴卡"); }
            finally { try { conn.Close(); } catch (Exception) { } }
            return "已删除未使用的伙伴卡 cardid=" + cardid + "（账号 " + acc + "）";
        }
        finally { try { shop.Close(); } catch (Exception) { } }
    }
    // ============ 删角色 / 删账号 / 名字卫生 ============
    static readonly string[] CHILD_BY_ID = new string[] { "CharacterQuest", "character_skill", "character_pvp", "CharacterAchievement", "character_deed", "character_divineknight", "character_shape", "character_subskill" };
    static readonly string[] CHILD_BY_CHARID = new string[] { "character_achievement", "character_keyword", "character_meta", "character_MyKnights", "character_MyKnightsMember", "FavoritePrivateFarm", "ScrapBook" };
    static readonly string[] ITEM_TABLES = new string[] { "CharItemSmall", "CharItemLarge", "CharItemQuest", "CharItemHuge", "CharItemEgo" };

    int TryExec(SqlConnection conn, SqlTransaction tx, List<string> notes, string sql, params SqlParameter[] ps)
    {
        try
        {
            SqlCommand c = new SqlCommand(sql, conn, tx);
            foreach (SqlParameter p in ps) c.Parameters.Add(p);
            return c.ExecuteNonQuery();
        }
        catch (Exception ex) { notes.Add(sql.Substring(0, Math.Min(50, sql.Length)) + " -> " + ex.Message); return 0; }
    }
    SqlParameter P(string n, SqlDbType t, object v) { SqlParameter p = new SqlParameter(n, t); p.Value = v; return p; }
    SqlParameter P(string n, SqlDbType t, int size, object v) { SqlParameter p = new SqlParameter(n, t, size); p.Value = v; return p; }

    string DoDeleteCharacter(string name)
    {
        name = (name ?? "").Trim();
        if (name.Length == 0) return "角色名为空";
        SqlConnection conn = new SqlConnection(ConnString());
        try
        {
            conn.Open(); EnsureLogTable(conn);
            long cid = 0; string acc = "";
            SqlCommand find = new SqlCommand("SELECT TOP 1 c.id, ISNULL(r.id,'') FROM Character c LEFT JOIN account_character_ref r ON r.characterid=c.id WHERE c.name=@n", conn);
            find.Parameters.Add("@n", SqlDbType.VarChar, 50).Value = name;
            using (SqlDataReader r = find.ExecuteReader())
            {
                if (!r.Read()) return "没找到角色：" + name;
                cid = Convert.ToInt64(r[0]); acc = Convert.ToString(r[1]);
            }
            List<string> notes = new List<string>(); int total = 0;
            SqlTransaction tx = conn.BeginTransaction();
            try
            {
                foreach (string t in CHILD_BY_ID) total += TryExec(conn, tx, notes, "DELETE FROM [" + t + "] WHERE id=@cid", P("@cid", SqlDbType.BigInt, cid));
                foreach (string t in CHILD_BY_CHARID) total += TryExec(conn, tx, notes, "DELETE FROM [" + t + "] WHERE charID=@cid", P("@cid", SqlDbType.BigInt, cid));
                foreach (string t in ITEM_TABLES) total += TryExec(conn, tx, notes, "DELETE FROM [" + t + "] WHERE id=@cid", P("@cid", SqlDbType.BigInt, cid));
                total += TryExec(conn, tx, notes, "DELETE FROM char_ref_synch WHERE characterid=@cid", P("@cid", SqlDbType.BigInt, cid));
                total += TryExec(conn, tx, notes, "DELETE FROM account_character_linked_ap WHERE charid=@cid", P("@cid", SqlDbType.BigInt, cid));
                total += TryExec(conn, tx, notes, "DELETE FROM account_character_ref WHERE characterid=@cid", P("@cid", SqlDbType.BigInt, cid));
                total += TryExec(conn, tx, notes, "DELETE FROM Character WHERE id=@cid", P("@cid", SqlDbType.BigInt, cid));
                int f1 = TryExec(conn, tx, notes, "DELETE FROM gameid WHERE id=@cid AND NOT EXISTS(SELECT 1 FROM Character c WHERE c.id=gameid.id) AND NOT EXISTS(SELECT 1 FROM pet p WHERE p.id=gameid.id)", P("@cid", SqlDbType.BigInt, cid));
                int f2 = TryExec(conn, tx, notes, "DELETE FROM bank_slot WHERE name=@n", P("@n", SqlDbType.NVarChar, name));
                tx.Commit();
                LogOp(conn, "delchar", name, total, "acc=" + acc + " cid=" + cid + " gameid=" + f1 + " bank_slot=" + f2);
                return "已删除角色 " + name + "（账号 " + acc + "），连带清理 " + total + " 行；释放名字 gameid " + f1 + " / bank_slot " + f2 + (notes.Count > 0 ? "；" + notes.Count + " 张表跳过" : "");
            }
            catch (Exception ex) { try { tx.Rollback(); } catch (Exception) { } return "删除失败已回滚：" + ex.Message; }
        }
        finally { try { conn.Close(); } catch (Exception) { } }
    }

    string DoDeleteAccount(string acc)
    {
        acc = (acc ?? "").Trim();
        if (acc.Length == 0) return "账号为空";
        SqlConnection conn = new SqlConnection(ConnString());
        try
        {
            conn.Open(); EnsureLogTable(conn);
            SqlCommand ck = new SqlCommand("SELECT COUNT(*) FROM account WHERE id=@a", conn);
            ck.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
            if (Convert.ToInt32(ck.ExecuteScalar()) == 0) return "账号不存在：" + acc;

            List<long> chars = new List<long>(); List<long> pets = new List<long>();
            SqlCommand cq = new SqlCommand("SELECT characterid FROM account_character_ref WHERE id=@a", conn);
            cq.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
            using (SqlDataReader r = cq.ExecuteReader()) { while (r.Read()) chars.Add(Convert.ToInt64(r[0])); }
            SqlCommand cp = new SqlCommand("SELECT petid FROM account_pet_ref WHERE id=@a", conn);
            cp.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
            using (SqlDataReader r = cp.ExecuteReader()) { while (r.Read()) pets.Add(Convert.ToInt64(r[0])); }

            List<string> notes = new List<string>(); int total = 0;
            SqlTransaction tx = conn.BeginTransaction();
            try
            {
                foreach (long pid in pets)
                {
                    total += TryExec(conn, tx, notes, "DELETE FROM pet_skill WHERE id=@p", P("@p", SqlDbType.BigInt, pid));
                    foreach (string t in ITEM_TABLES) total += TryExec(conn, tx, notes, "DELETE FROM [" + t + "] WHERE id=@p", P("@p", SqlDbType.BigInt, pid));
                }
                total += TryExec(conn, tx, notes, "DELETE FROM account_pet_ref WHERE id=@a", P("@a", SqlDbType.NVarChar, 50, acc));
                foreach (long pid in pets) total += TryExec(conn, tx, notes, "DELETE FROM pet WHERE id=@p", P("@p", SqlDbType.BigInt, pid));
                foreach (long cid in chars)
                {
                    foreach (string t in CHILD_BY_ID) total += TryExec(conn, tx, notes, "DELETE FROM [" + t + "] WHERE id=@cid", P("@cid", SqlDbType.BigInt, cid));
                    foreach (string t in CHILD_BY_CHARID) total += TryExec(conn, tx, notes, "DELETE FROM [" + t + "] WHERE charID=@cid", P("@cid", SqlDbType.BigInt, cid));
                    foreach (string t in ITEM_TABLES) total += TryExec(conn, tx, notes, "DELETE FROM [" + t + "] WHERE id=@cid", P("@cid", SqlDbType.BigInt, cid));
                    total += TryExec(conn, tx, notes, "DELETE FROM char_ref_synch WHERE characterid=@cid", P("@cid", SqlDbType.BigInt, cid));
                    total += TryExec(conn, tx, notes, "DELETE FROM account_character_linked_ap WHERE charid=@cid", P("@cid", SqlDbType.BigInt, cid));
                }
                total += TryExec(conn, tx, notes, "DELETE FROM account_character_ref WHERE id=@a", P("@a", SqlDbType.NVarChar, 50, acc));
                foreach (long cid in chars) total += TryExec(conn, tx, notes, "DELETE FROM Character WHERE id=@cid", P("@cid", SqlDbType.BigInt, cid));
                int freeG = 0;
                foreach (long cid in chars) freeG += TryExec(conn, tx, notes, "DELETE FROM gameid WHERE id=@cid AND NOT EXISTS(SELECT 1 FROM Character c WHERE c.id=gameid.id) AND NOT EXISTS(SELECT 1 FROM pet p WHERE p.id=gameid.id)", P("@cid", SqlDbType.BigInt, cid));
                foreach (long pid in pets) freeG += TryExec(conn, tx, notes, "DELETE FROM gameid WHERE id=@p AND NOT EXISTS(SELECT 1 FROM Character c WHERE c.id=gameid.id) AND NOT EXISTS(SELECT 1 FROM pet pp WHERE pp.id=gameid.id)", P("@p", SqlDbType.BigInt, pid));
                int freeS = TryExec(conn, tx, notes, "DELETE FROM bank_slot WHERE account=@a", P("@a", SqlDbType.NVarChar, 100, acc));
                total += TryExec(conn, tx, notes, "DELETE FROM account_pawncoin WHERE idAccount=@a", P("@a", SqlDbType.NVarChar, 50, acc));
                total += TryExec(conn, tx, notes, "DELETE FROM account_cache WHERE account=@a", P("@a", SqlDbType.NVarChar, 50, acc));
                total += TryExec(conn, tx, notes, "DELETE FROM account_session WHERE account=@a", P("@a", SqlDbType.NVarChar, 50, acc));
                total += TryExec(conn, tx, notes, "DELETE FROM account_meta WHERE id=@a", P("@a", SqlDbType.NVarChar, 50, acc));
                total += TryExec(conn, tx, notes, "DELETE FROM accountref WHERE id=@a", P("@a", SqlDbType.NVarChar, 50, acc));
                int accDel = TryExec(conn, tx, notes, "DELETE FROM account WHERE id=@a", P("@a", SqlDbType.NVarChar, 50, acc));
                tx.Commit();
                LogOp(conn, "delaccount", acc, total, "char=" + chars.Count + " pet=" + pets.Count + " gameid=" + freeG + " bank_slot=" + freeS);
                return "已删除账号 " + acc + "（" + chars.Count + " 角色 / " + pets.Count + " 伙伴），连带 " + total + " 行，账号本体 " + accDel + " 行；释放名字 gameid " + freeG + " / bank_slot " + freeS;
            }
            catch (Exception ex) { try { tx.Rollback(); } catch (Exception) { } return "删除失败已回滚：" + ex.Message; }
        }
        finally { try { conn.Close(); } catch (Exception) { } }
    }

    int Scalar(SqlConnection conn, string sql)
    {
        try
        {
            object o = new SqlCommand(sql, conn).ExecuteScalar();
            return (o == null || o == DBNull.Value) ? 0 : Convert.ToInt32(o);
        }
        catch (Exception) { return -1; }
    }

    string DoCleanOrphans()
    {
        SqlConnection conn = new SqlConnection(ConnString());
        try
        {
            conn.Open(); EnsureLogTable(conn);
            string bk = "_bak_gameid_orphan_gm";
            new SqlCommand("IF OBJECT_ID('dbo." + bk + "','U') IS NULL SELECT g.* INTO dbo." + bk + " FROM gameid g WHERE 1=0", conn).ExecuteNonQuery();
            int backed = new SqlCommand("INSERT INTO dbo." + bk + "(id,name,flag) SELECT g.id,g.name,g.flag FROM gameid g WHERE NOT EXISTS(SELECT 1 FROM dbo." + bk + " b WHERE b.id=g.id) AND NOT EXISTS(SELECT 1 FROM pet p WHERE p.id=g.id) AND NOT EXISTS(SELECT 1 FROM Character c WHERE c.id=g.id)", conn).ExecuteNonQuery();
            SqlTransaction tx = conn.BeginTransaction();
            int del = 0;
            try
            {
                // 先清掉挂在孤儿名字上的物品行（CharItem* 有 FK -> gameid.id），否则删 gameid 会撞 FK_CharItemLarge_gameid
                int itemDel = 0;
                foreach (string t in ITEM_TABLES) itemDel += TryExec(conn, tx, null, "DELETE i FROM [" + t + "] i WHERE NOT EXISTS(SELECT 1 FROM Character c WHERE c.id=i.id) AND NOT EXISTS(SELECT 1 FROM pet p WHERE p.id=i.id)");
                int petSkillDel = TryExec(conn, tx, null, "DELETE s FROM pet_skill s WHERE NOT EXISTS(SELECT 1 FROM pet p WHERE p.id=s.id)");
                del = new SqlCommand("DELETE g FROM gameid g WHERE NOT EXISTS(SELECT 1 FROM pet p WHERE p.id=g.id) AND NOT EXISTS(SELECT 1 FROM Character c WHERE c.id=g.id)", conn, tx).ExecuteNonQuery();
                tx.Commit();
            }
            catch (Exception) { try { tx.Rollback(); } catch (Exception) { } throw; }
            LogOp(conn, "cleanname", "gameid", del, "备份 " + backed + " 行到 " + bk);
            return "已释放 " + del + " 个孤儿名字（备份 " + backed + " 行到 " + bk + "）";
        }
        finally { try { conn.Close(); } catch (Exception) { } }
    }

    string OrphanCard(SqlConnection conn)
    {
        StringBuilder sb = new StringBuilder();
        try
        {
            int o1 = Scalar(conn, "SELECT COUNT(*) FROM gameid g WHERE g.flag=1 AND NOT EXISTS(SELECT 1 FROM Character c WHERE c.id=g.id) AND NOT EXISTS(SELECT 1 FROM pet p WHERE p.id=g.id)");
            int o2 = Scalar(conn, "SELECT COUNT(*) FROM gameid g WHERE g.flag=2 AND NOT EXISTS(SELECT 1 FROM Character c WHERE c.id=g.id) AND NOT EXISTS(SELECT 1 FROM pet p WHERE p.id=g.id)");
            int o3 = Scalar(conn, "SELECT COUNT(*) FROM bank_slot b WHERE NOT EXISTS(SELECT 1 FROM Character c WHERE c.name=b.name) AND NOT EXISTS(SELECT 1 FROM pet p WHERE p.name=b.name)");
            int all1 = Scalar(conn, "SELECT COUNT(*) FROM gameid WHERE flag=1");
            int all2 = Scalar(conn, "SELECT COUNT(*) FROM gameid WHERE flag=2");
            sb.Append("<div class='card'><div class='t'>名字卫生（删了东西没释放名字 → 建不了同名）</div>");
            sb.Append("<div class='kv'><span>角色名登记：<b>" + all1 + "</b>，孤儿 <b>" + o1 + "</b></span><span>宠物名登记：<b>" + all2 + "</b>，孤儿 <b>" + o2 + "</b></span><span>bank_slot 可疑占位：<b>" + o3 + "</b></span></div>");
            sb.Append("<form method='post' onsubmit=\"return confirm('释放全部孤儿名字？会先自动备份。')\"><input type='hidden' name='op' value='clean'/><input type='hidden' name='t' value='maint'/><button type='submit'>一键释放孤儿名字</button></form>");
            if (o3 > 0) sb.Append("<div class='hint'>bank_slot 有 " + o3 + " 条对不上现有角色/宠物（历史占位或乱码副本），这里不自动删。</div>");
            sb.Append("</div>");
        }
        catch (Exception ex) { sb.Append("<div class='msg bad'>名字检查失败：" + E(ex.Message) + "</div>"); }
        return sb.ToString();
    }

    string PathsCard()
    {
        return "<div class='card'><div class='t'>路径速查</div><table>" +
            "<tr><th>用途</th><th>路径</th></tr>" +
            "<tr><td>站点根（G22）</td><td class='memo'>D:\\g22\\_newshop\\server\\wwwroot\\web</td></tr>" +
            "<tr><td>服务端运行树</td><td class='memo'>D:\\g22\\server_yd\\server</td></tr>" +
            "<tr><td>项目记忆 / 台账</td><td class='memo'>D:\\G22_PROJECT_MEMORY</td></tr>" +
            "<tr><td>客户端母本</td><td class='memo'>D:\\MabinogiPotato</td></tr>" +
            "<tr><td>G20 站点</td><td class='memo'>D:\\g20s2\\web（junction → 上面的站点根，两边是同一份文件）</td></tr>" +
            "</table><div class='hint'>改配置前先备份；改完在台账里记一条。</div></div>";
    }
    // ============ 账号卡 ============
    string AccountCard(SqlConnection conn, string acc)
    {
        StringBuilder sb = new StringBuilder();
        SqlCommand ca = new SqlCommand(
            "SELECT a.id, a.name, a.flag, a.points, a.credits, a.authority, a.blocking_date, a.blocking_duration, " +
            "ISNULL((SELECT p.pawncoin FROM account_pawncoin p WHERE p.idAccount=a.id),0) AS pawncoin FROM account a WHERE a.id=@a", conn);
        ca.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;

        int points, credits, pawncoin, flag, authority, dur; string aname; string block = "无";
        using (SqlDataReader r = ca.ExecuteReader())
        {
            if (!r.Read()) return "<div class='msg bad'>账号不存在：" + E(acc) + "</div>";
            aname = Convert.ToString(r["name"]); flag = Convert.ToInt32(r["flag"]);
            points = Convert.ToInt32(r["points"]); credits = Convert.ToInt32(r["credits"]);
            authority = Convert.ToInt32(r["authority"]); pawncoin = Convert.ToInt32(r["pawncoin"]);
            dur = Convert.ToInt32(r["blocking_duration"]);
            if (r["blocking_date"] != DBNull.Value && dur > 0) block = Convert.ToDateTime(r["blocking_date"]).ToString("yyyy-MM-dd") + "（" + dur + " 分钟）";
        }

        sb.Append("<div class='card'><div class='t'>账号 " + E(acc) + "（" + E(aname) + "）</div>");
        sb.Append("<div class='kv'><span>点券：<b>" + points + "</b></span><span>积分：<b>" + credits + "</b></span><span>美容点：<b>" + pawncoin + "</b></span></div>");
        sb.Append("<div class='kv'><span>flag：" + flag + (flag == -1 ? "（正常）" : "（异常，正常应为 -1）") + "</span><span>authority：" + authority + "</span><span>封停：" + E(block) + "</span></div>");

        sb.Append("<div class='hr'></div><div class='t2'>充值（正数是加，负数是扣）</div>");
        string[][] kinds = new string[][] {
            new string[] { "points", "点券", "充点券" },
            new string[] { "credits", "积分", "充积分" },
            new string[] { "pawncoin", "美容点", "充美容点" }
        };
        foreach (string[] kd in kinds)
        {
            sb.Append("<form method='post' class='addf' style='margin-top:6px'><input type='hidden' name='op' value='add'/><input type='hidden' name='t' value='acc'/><input type='hidden' name='kind' value='" + kd[0] + "'/><input type='hidden' name='acc' value='" + E(acc) + "'/><input type='hidden' name='q' value='" + E(acc) + "'/>");
            sb.Append("<span class='lbl'>" + kd[1] + "</span><input name='amount' placeholder='数量，如 1000' style='width:150px'/> <button type='submit'>" + kd[2] + "</button></form>");
        }
        sb.Append("<div class='hint'>点券=account.points（商城页「点券」就是这个，点刷新即见）｜积分=account.credits（商城页「积分」/积分商城扣的就是它）｜美容点=account_pawncoin.pawncoin（改完玩家要重新登录角色或换线，美容室才读到新值）</div>");

        sb.Append("<div class='hr'></div><div class='t2'>发角色卡</div>");
        sb.Append("<form method='post' class='addf'><input type='hidden' name='op' value='card'/><input type='hidden' name='t' value='acc'/><input type='hidden' name='acc' value='" + E(acc) + "'/><input type='hidden' name='q' value='" + E(acc) + "'/>");
        sb.Append("<input name='cardno' placeholder='卡号，如 3016' style='width:150px' maxlength='8'/> <button type='submit'>发卡</button></form>");
        sb.Append(AccountCards(acc));

        sb.Append("<div class='hr'></div><div class='t2'>改密码 / 封停</div>");
        sb.Append("<form method='post' class='addf' onsubmit=\"return confirm('确认把密码改成填的内容？')\"><input type='hidden' name='op' value='passwd'/><input type='hidden' name='t' value='acc'/><input type='hidden' name='acc' value='" + E(acc) + "'/><input type='hidden' name='q' value='" + E(acc) + "'/>");
        sb.Append("<input name='newpw' placeholder='新密码' style='width:150px'/> <button type='submit'>改密码</button></form>");
        sb.Append("<form method='post' class='addf' style='margin-top:6px'><input type='hidden' name='op' value='block'/><input type='hidden' name='t' value='acc'/><input type='hidden' name='acc' value='" + E(acc) + "'/><input type='hidden' name='q' value='" + E(acc) + "'/>");
        sb.Append("<input name='days' value='0' style='width:70px'/> 天 <button type='submit' class='danger sm'>封停</button>");
        sb.Append("</form>");
        sb.Append("<form method='post' style='display:inline'><input type='hidden' name='op' value='unblock'/><input type='hidden' name='t' value='acc'/><input type='hidden' name='acc' value='" + E(acc) + "'/><input type='hidden' name='q' value='" + E(acc) + "'/><button type='submit' class='sm'>解封</button></form>");

        sb.Append("<div class='hr'></div><div class='t2'>危险操作</div>");
        sb.Append("<form method='post' onsubmit=\"return confirm('确认删除账号 " + E(acc) + " 及名下全部角色、伙伴？不可撤销。')\">");
        sb.Append("<input type='hidden' name='op' value='delacc'/><input type='hidden' name='t' value='acc'/><input type='hidden' name='acc2' value='" + E(acc) + "'/>");
        sb.Append("<button type='submit' class='danger'>删整个账号</button></form></div>");

        // 角色表
        sb.Append("<div class='card'><div class='t'>角色</div><table><tr><th>角色</th><th>等级</th><th>累积</th><th>金币</th><th>背包</th><th>操作</th></tr>");
        SqlCommand cc = new SqlCommand(
            "SELECT c.id, c.name, c.level, c.cumulatedlevel, ISNULL(c.wealth,0) AS wealth, " +
            "(SELECT COUNT(*) FROM CharItemSmall s WHERE s.id=c.id) AS bags " +
            "FROM account_character_ref r INNER JOIN Character c ON r.characterid=c.id WHERE r.id=@a ORDER BY c.cumulatedlevel DESC", conn);
        cc.Parameters.Add("@a", SqlDbType.NVarChar, 50).Value = acc;
        using (SqlDataReader r2 = cc.ExecuteReader())
        {
            bool any = false;
            while (r2.Read())
            {
                any = true;
                string cn = Convert.ToString(r2["name"]);
                sb.Append("<tr><td><a href='default.aspx?t=char&q=" + HttpUtility.UrlEncode(cn) + "'>" + E(cn) + "</a></td><td>" + E(r2["level"]) + "</td><td>" + E(r2["cumulatedlevel"]) + "</td><td>" + E(r2["wealth"]) + "</td><td>" + E(r2["bags"]) + "</td><td>");
                sb.Append("<details><summary>操作</summary>");
                sb.Append("<form method='post' style='margin:4px 0'><input type='hidden' name='op' value='gold'/><input type='hidden' name='t' value='acc'/><input type='hidden' name='q' value='" + E(acc) + "'/><input type='hidden' name='chargname' value='" + E(cn) + "'/>");
                sb.Append("金币 <input name='gold' style='width:90px' placeholder='±数量'/> <button type='submit' class='sm'>改</button></form>");
                sb.Append("<form method='post' style='margin:4px 0'><input type='hidden' name='op' value='giveitem'/><input type='hidden' name='t' value='acc'/><input type='hidden' name='q' value='" + E(acc) + "'/><input type='hidden' name='chargname' value='" + E(cn) + "'/>");
                sb.Append("物品 <input name='clsid' style='width:90px' placeholder='编号'/> x <input name='qty' value='1' style='width:46px'/> <button type='submit' class='sm'>发</button></form>");
                sb.Append("<form method='post' style='margin:4px 0' onsubmit=\"return confirm('确认删除角色 " + E(cn) + "？不可撤销。')\"><input type='hidden' name='op' value='delchar'/><input type='hidden' name='t' value='acc'/><input type='hidden' name='q' value='" + E(acc) + "'/><input type='hidden' name='chargname' value='" + E(cn) + "'/>");
                sb.Append("<button type='submit' class='danger sm'>删除角色</button></form>");
                sb.Append("</details></td></tr>");
            }
            if (!any) sb.Append("<tr><td colspan='6'>这个账号下没有角色</td></tr>");
        }
        sb.Append("</table><div class='hint'>改金币/发物品/删角色前，先让该角色下线。</div></div>");
        sb.Append(PetListCard(conn, acc));
        return sb.ToString();
    }

    // ============ 角色详情卡 ============
    string CharCard(SqlConnection conn, string name)
    {
        name = (name ?? "").Trim();
        StringBuilder sb = new StringBuilder();
        long cid = 0; string cname = ""; int lvl = 0, cum = 0, wealth = 0, age = 0, x = 0, y = 0;
        string acc = "";

        SqlCommand c1 = new SqlCommand(
            "SELECT c.id, c.name, ISNULL(c.level,0) level, ISNULL(c.cumulatedlevel,0) cum, ISNULL(c.wealth,0) wealth, " +
            "ISNULL(c.age,0) age, ISNULL(c.x,0) x, ISNULL(c.y,0) y, ISNULL(o.id,'') acc " +
            "FROM Character c OUTER APPLY (SELECT TOP 1 id FROM account_character_ref r WHERE r.characterid=c.id) o " +
            "WHERE c.name=@n AND c.delete_time IS NULL", conn);
        c1.Parameters.Add("@n", SqlDbType.VarChar, 50).Value = name;
        using (SqlDataReader r = c1.ExecuteReader())
        {
            if (!r.Read()) return "<div class='msg bad'>没找到角色：" + E(name) + "</div>";
            cid = Convert.ToInt64(r["id"]); cname = Convert.ToString(r["name"]);
            lvl = Convert.ToInt32(r["level"]); cum = Convert.ToInt32(r["cum"]); wealth = Convert.ToInt32(r["wealth"]);
            age = Convert.ToInt32(r["age"]); x = Convert.ToInt32(r["x"]); y = Convert.ToInt32(r["y"]); acc = Convert.ToString(r["acc"]);
        }

        int bags = Scalar(conn, "SELECT COUNT(*) FROM CharItemSmall WHERE id=" + cid);
        string guild = "";
        try
        {
            SqlCommand cg = new SqlCommand("SELECT TOP 1 g.name FROM mabi_guild.dbo.guild g INNER JOIN mabi_guild.dbo.guildmember m ON m.guildid=g.id WHERE m.id=@c", conn);
            cg.Parameters.Add("@c", SqlDbType.BigInt).Value = cid;
            object og = cg.ExecuteScalar();
            if (og != null && og != DBNull.Value) guild = Convert.ToString(og);
        }
        catch (Exception) { }

        sb.Append("<div class='card'><div class='t'>角色 " + E(cname) + "</div>");
        sb.Append("<div class='kv'><span>账号：<b>" + E(acc) + "</b></span><span>等级：<b>" + lvl + "</b></span><span>累积：<b>" + cum + "</b></span><span>金币：<b>" + wealth + "</b></span></div>");
        sb.Append("<div class='kv'><span>年龄：" + age + "</span><span>坐标：" + x + "," + y + "</span><span>背包：" + bags + " 件</span><span>公会：" + E(guild == "" ? "无" : guild) + "</span></div>");

        sb.Append("<div class='hr'></div><div class='t2'>操作</div>");
        sb.Append("<form method='post' class='addf'><input type='hidden' name='op' value='gold'/><input type='hidden' name='t' value='char'/><input type='hidden' name='q' value='" + E(name) + "'/><input type='hidden' name='chargname' value='" + E(name) + "'/>");
        sb.Append("金币 <input name='gold' placeholder='±数量' style='width:130px'/> <button type='submit'>改金币</button></form>");
        sb.Append("<form method='post' class='addf' style='margin-top:6px'><input type='hidden' name='op' value='giveitem'/><input type='hidden' name='t' value='char'/><input type='hidden' name='q' value='" + E(name) + "'/><input type='hidden' name='chargname' value='" + E(name) + "'/>");
        sb.Append("物品编号 <input name='clsid' style='width:120px'/> 数量 <input name='qty' value='1' style='width:56px'/> <button type='submit'>发物品</button></form>");
        sb.Append("<form method='post' style='margin-top:8px' onsubmit=\"return confirm('确认删除角色 " + E(name) + "？不可撤销。')\"><input type='hidden' name='op' value='delchar'/><input type='hidden' name='t' value='char'/><input type='hidden' name='chargname' value='" + E(name) + "'/>");
        sb.Append("<button type='submit' class='danger'>删除角色</button></form>");
        sb.Append("<div class='hint'><a href='default.aspx?t=give&q=" + HttpUtility.UrlEncode(name) + "'>不知道物品编号？去「发放」页看常用清单和分类 »</a></div></div>");

        // 背包：主背包分页 + 可单件移除（进回收站）
        int ipg = 1;
        string ipStr = F("ip"); if (string.IsNullOrEmpty(ipStr)) ipStr = Q("ip");
        int ipTmp; if (int.TryParse(ipStr, out ipTmp) && ipTmp > 0) ipg = ipTmp;
        int per = 30;
        int total = Scalar(conn, "SELECT COUNT(*) FROM CharItemSmall WHERE id=" + cid + " AND pocketid=2");
        if (total < 0) total = 0;
        int pages = (total + per - 1) / per; if (pages < 1) pages = 1; if (ipg > pages) ipg = pages;

        sb.Append("<div class='card'><div class='t'>主背包（共 " + total + " 件，第 " + ipg + "/" + pages + " 页）</div>");
        sb.Append("<table><tr><th>实例ID</th><th>编号</th><th>物品</th><th>格子</th><th>数量</th><th>耐久</th><th>移除</th></tr>");
        SqlCommand ci = new SqlCommand("SELECT itemID, class, pos_x, pos_y, bundle, ISNULL(durability,0) dur FROM CharItemSmall WHERE id=@c AND pocketid=2 ORDER BY pos_y, pos_x OFFSET @sk ROWS FETCH NEXT @tk ROWS ONLY", conn);
        ci.Parameters.Add("@c", SqlDbType.BigInt).Value = cid;
        ci.Parameters.Add("@sk", SqlDbType.Int).Value = (ipg - 1) * per;
        ci.Parameters.Add("@tk", SqlDbType.Int).Value = per;
        int n = 0;
        using (SqlDataReader r = ci.ExecuteReader())
        {
            while (r.Read())
            {
                n++;
                int cls = Convert.ToInt32(r["class"]);
                long iid = Convert.ToInt64(r["itemID"]);
                sb.Append("<tr><td>" + iid + "</td><td>" + cls + "</td><td>" + E(LookupItemName(cls)) + "</td><td>" + E(r["pos_x"]) + "," + E(r["pos_y"]) + "</td><td>" + E(r["bundle"]) + "</td><td>" + E(r["dur"]) + "</td><td>");
                sb.Append("<form method='post' style='display:inline' onsubmit=\"return confirm('把「" + E(LookupItemName(cls)) + "」从背包移除？会进回收站，能恢复。')\">");
                sb.Append("<input type='hidden' name='op' value='delitem'/><input type='hidden' name='t' value='char'/><input type='hidden' name='q' value='" + E(name) + "'/><input type='hidden' name='ip' value='" + ipg + "'/>");
                sb.Append("<input type='hidden' name='chargname' value='" + E(name) + "'/><input type='hidden' name='itemid' value='" + iid + "'/>");
                sb.Append("<button type='submit' class='danger sm'>删</button></form></td></tr>");
            }
        }
        if (n == 0) sb.Append("<tr><td colspan='7'>主背包是空的</td></tr>");
        sb.Append("</table>");
        if (pages > 1)
        {
            sb.Append("<div class='grid' style='margin-top:8px'>");
            for (int pi = 1; pi <= pages && pi <= 20; pi++)
            {
                string u = "default.aspx?t=char&q=" + HttpUtility.UrlEncode(name) + "&ip=" + pi;
                sb.Append("<a class='btn" + (pi == ipg ? " on" : "") + "' href='" + u + "'>" + pi + "</a>");
            }
            sb.Append("</div>");
        }
        sb.Append("<div class='hint'>删掉的物品进「维护页 → 最近移除的物品」，能一键恢复。其它背包（仓库/装备栏等）件数：");
        SqlCommand cp = new SqlCommand("SELECT TOP 6 pocketid, COUNT(*) cnt FROM CharItemSmall WHERE id=@c AND pocketid<>2 GROUP BY pocketid ORDER BY cnt DESC", conn);
        cp.Parameters.Add("@c", SqlDbType.BigInt).Value = cid;
        using (SqlDataReader r = cp.ExecuteReader())
        {
            while (r.Read()) sb.Append("pocket" + E(r["pocketid"]) + "=" + E(r["cnt"]) + " ");
        }
        sb.Append("</div></div>");
        return sb.ToString();
    }

    // ============ 榜单 ============
    string RankCard(SqlConnection conn)
    {
        StringBuilder sb = new StringBuilder();

        sb.Append("<div class='card'><div class='t'>等级榜 TOP 15（按累积等级）</div><table><tr><th>#</th><th>角色</th><th>等级</th><th>累积</th><th>账号</th></tr>");
        SqlCommand c1 = new SqlCommand(
            "SELECT TOP 15 c.name, ISNULL(c.level,0) level, ISNULL(c.cumulatedlevel,0) cum, ISNULL(o.id,'') acc FROM Character c " +
            "OUTER APPLY (SELECT TOP 1 id FROM account_character_ref r WHERE r.characterid=c.id) o " +
            "WHERE c.delete_time IS NULL ORDER BY ISNULL(c.cumulatedlevel,0) DESC", conn);
        int i = 1;
        using (SqlDataReader r = c1.ExecuteReader())
        {
            while (r.Read())
                sb.Append("<tr><td>" + (i++) + "</td><td>" + E(r["name"]) + "</td><td>" + E(r["level"]) + "</td><td>" + E(r["cum"]) + "</td><td>" + E(r["acc"]) + "</td></tr>");
        }
        if (i == 1) sb.Append("<tr><td colspan='5'>暂无角色</td></tr>");
        sb.Append("</table></div>");

        sb.Append("<div class='card'><div class='t'>金币榜 TOP 10</div><table><tr><th>#</th><th>角色</th><th>金币</th><th>累积</th></tr>");
        SqlCommand c2 = new SqlCommand("SELECT TOP 10 name, ISNULL(wealth,0) wealth, ISNULL(cumulatedlevel,0) cum FROM Character WHERE delete_time IS NULL ORDER BY ISNULL(wealth,0) DESC", conn);
        i = 1;
        using (SqlDataReader r = c2.ExecuteReader())
        {
            while (r.Read())
                sb.Append("<tr><td>" + (i++) + "</td><td>" + E(r["name"]) + "</td><td>" + E(r["wealth"]) + "</td><td>" + E(r["cum"]) + "</td></tr>");
        }
        if (i == 1) sb.Append("<tr><td colspan='4'>暂无数据</td></tr>");
        sb.Append("</table></div>");

        sb.Append("<div class='card'><div class='t'>点券榜 TOP 10</div><table><tr><th>#</th><th>账号</th><th>点券</th><th>积分</th></tr>");
        SqlCommand c3 = new SqlCommand("SELECT TOP 10 id, points, credits FROM account ORDER BY points DESC", conn);
        i = 1;
        using (SqlDataReader r = c3.ExecuteReader())
        {
            while (r.Read())
                sb.Append("<tr><td>" + (i++) + "</td><td>" + E(r["id"]) + "</td><td>" + E(r["points"]) + "</td><td>" + E(r["credits"]) + "</td></tr>");
        }
        if (i == 1) sb.Append("<tr><td colspan='4'>暂无数据</td></tr>");
        sb.Append("</table></div>");

        sb.Append("<div class='card'><div class='t'>公会人数榜 TOP 10（mabi_guild）</div><table><tr><th>#</th><th>公会</th><th>人数</th><th>公会点</th></tr>");
        try
        {
            SqlConnection g = new SqlConnection(GuildConnString());
            try
            {
                g.Open();
                SqlCommand c4 = new SqlCommand("SELECT TOP 10 name, ISNULL(membernum,0) membernum, ISNULL(guildpoint,0) gp FROM guild ORDER BY ISNULL(membernum,0) DESC", g);
                i = 1;
                using (SqlDataReader r = c4.ExecuteReader())
                {
                    while (r.Read())
                        sb.Append("<tr><td>" + (i++) + "</td><td>" + E(r["name"]) + "</td><td>" + E(r["membernum"]) + "</td><td>" + E(r["gp"]) + "</td></tr>");
                }
                if (i == 1) sb.Append("<tr><td colspan='4'>暂无公会</td></tr>");
            }
            finally { try { g.Close(); } catch (Exception) { } }
        }
        catch (Exception ex) { sb.Append("<tr><td colspan='4'>公会库读不了：" + E(ex.Message) + "</td></tr>"); }
        sb.Append("</table></div>");
        return sb.ToString();
    }

    // ============ 公会 ============
    string GuildCard(string key, string gid)
    {
        StringBuilder sb = new StringBuilder();
        if (!string.IsNullOrEmpty(gid))
        {
            sb.Append(GuildMembersCard(gid));
        }
        sb.Append("<div class='card'><div class='t'>公会列表（mabi_guild，最多 50 条）</div><table><tr><th>公会</th><th>人数</th><th>上限</th><th>公会点</th><th>公会金</th><th>建立时间</th><th>有效</th></tr>");
        try
        {
            SqlConnection g = new SqlConnection(GuildConnString());
            try
            {
                g.Open();
                SqlCommand c = new SqlCommand(
                    "SELECT TOP 50 id, name, ISNULL(membernum,0) membernum, ISNULL(maxmember,0) maxmember, ISNULL(guildpoint,0) gp, " +
                    "ISNULL(guildmoney,0) gm, createtime, ISNULL(enable,1) en FROM guild " +
                    "WHERE (@k='' OR name LIKE '%'+@k+'%') ORDER BY ISNULL(membernum,0) DESC, name", g);
                c.Parameters.Add("@k", SqlDbType.NVarChar, 50).Value = (key ?? "").Trim();
                int n = 0;
                using (SqlDataReader r = c.ExecuteReader())
                {
                    while (r.Read())
                    {
                        n++;
                        string gidv = Convert.ToString(r["id"]);
                        sb.Append("<tr><td><a href='default.aspx?t=guild&gid=" + HttpUtility.UrlEncode(gidv) + "'>" + E(r["name"]) + "</a></td><td>" + E(r["membernum"]) + "</td><td>" + E(r["maxmember"]) + "</td><td>" + E(r["gp"]) + "</td><td>" + E(r["gm"]) + "</td><td>" + E(r["createtime"]) + "</td><td>" + E(r["en"]) + "</td></tr>");
                    }
                }
                if (n == 0) sb.Append("<tr><td colspan='7'>没有匹配的公会</td></tr>");
            }
            finally { try { g.Close(); } catch (Exception) { } }
        }
        catch (Exception ex) { sb.Append("<tr><td colspan='7'>公会库读不了：" + E(ex.Message) + "</td></tr>"); }
        sb.Append("</table><div class='hint'>点公会名看成员；这里只读，不改公会数据（改公会要走游戏内或专门的脚本）。</div></div>");
        return sb.ToString();
    }

    // ============ 公会成员（只读）============
    string GuildMembersCard(string gid)
    {
        StringBuilder sb = new StringBuilder();
        sb.Append("<div class='card'><div class='t'>公会成员</div>");
        try
        {
            SqlConnection g = new SqlConnection(GuildConnString());
            try
            {
                g.Open();
                long gidv = 0;
                if (!long.TryParse(gid, out gidv)) { sb.Append("<div class='msg bad'>公会 ID 不对</div></div>"); return sb.ToString(); }
                SqlCommand cg = new SqlCommand("SELECT name, ISNULL(membernum,0) membernum FROM guild WHERE id=@g", g);
                cg.Parameters.Add("@g", SqlDbType.BigInt).Value = gidv;
                string gname = "?"; int gm = 0;
                using (SqlDataReader r = cg.ExecuteReader())
                {
                    if (r.Read()) { gname = Convert.ToString(r["name"]); gm = Convert.ToInt32(r["membernum"]); }
                }
                sb.Append("<div class='kv'><span>公会：<b>" + E(gname) + "</b></span><span>人数：<b>" + gm + "</b></span><span>ID：" + gidv + "</span></div>");
                sb.Append("<table style='margin-top:8px'><tr><th>角色</th><th>账号</th><th>职位</th><th>贡献</th><th>加入时间</th></tr>");
                SqlCommand cm = new SqlCommand("SELECT TOP 200 name, account, class, point, jointime FROM guildmember WHERE guildid=@g ORDER BY point DESC", g);
                cm.Parameters.Add("@g", SqlDbType.BigInt).Value = gidv;
                int n = 0;
                using (SqlDataReader r = cm.ExecuteReader())
                {
                    while (r.Read())
                    {
                        n++;
                        sb.Append("<tr><td>" + E(r["name"]) + "</td><td>" + E(r["account"]) + "</td><td>" + E(r["class"]) + "</td><td>" + E(r["point"]) + "</td><td>" + E(r["jointime"]) + "</td></tr>");
                    }
                }
                if (n == 0) sb.Append("<tr><td colspan='5'>这个公会在成员表里没有记录</td></tr>");
                sb.Append("</table>");
            }
            finally { try { g.Close(); } catch (Exception) { } }
        }
        catch (Exception ex) { sb.Append("<div class='msg bad'>成员读取失败：" + E(ex.Message) + "</div>"); }
        sb.Append("</div>");
        return sb.ToString();
    }

    // ============ 操作日志 ============
    string LogCard(SqlConnection conn, int top, string keyword)
    {
        StringBuilder sb = new StringBuilder();
        string kw = (keyword ?? "").Trim();
        sb.Append("<div class='card'><div class='t'>操作日志（最近 " + top + " 条）</div>");
        sb.Append("<form method='get' action='default.aspx' style='margin-bottom:8px'><input type='hidden' name='t' value='maint'/>");
        sb.Append("<input name='logq' value='" + E(kw) + "' placeholder='按目标/备注过滤，如 药剂 / gmtest01' style='width:64%'/> <button type='submit'>过滤</button></form>");
        sb.Append("<table><tr><th>时间</th><th>动作</th><th>目标</th><th>数量</th><th>备注</th></tr>");
        try
        {
            string sql = "SELECT TOP " + top + " optime, action, target, amount, memo FROM gm_ops_log " +
                (kw == "" ? "" : "WHERE target LIKE '%'+@k+'%' OR memo LIKE '%'+@k+'%' OR action LIKE '%'+@k+'%' ") +
                "ORDER BY id DESC";
            SqlCommand c = new SqlCommand(sql, conn);
            if (kw != "") c.Parameters.Add("@k", SqlDbType.NVarChar, 100).Value = kw;
            using (SqlDataReader r = c.ExecuteReader())
            {
                bool any = false;
                while (r.Read())
                {
                    any = true;
                    string t = "";
                    if (r["optime"] != DBNull.Value) t = Convert.ToDateTime(r["optime"]).ToString("MM-dd HH:mm");
                    sb.Append("<tr><td>" + E(t) + "</td><td>" + E(r["action"]) + "</td><td>" + E(r["target"]) + "</td><td>" + E(r["amount"]) + "</td><td class='memo'>" + E(r["memo"]) + "</td></tr>");
                }
                if (!any) sb.Append("<tr><td colspan='5'>暂无记录</td></tr>");
            }
        }
        catch (Exception ex) { sb.Append("<tr><td colspan='5'>日志读取失败：" + E(ex.Message) + "</td></tr>"); }
        sb.Append("</table></div>");
        return sb.ToString();
    }

    // 卡型 -> 商品名（卡表 type 末段就是 webshop.Product.classid）
    const string CardNameExpr = "ISNULL((SELECT TOP 1 p.name FROM webshop.dbo.Product p WHERE p.classid = TRY_CAST(RIGHT(RTRIM(t.type), CHARINDEX('_', REVERSE(RTRIM(t.type)))-1) AS INT) ORDER BY p.salecode DESC), CONCAT('未登记卡型 ', RIGHT(RTRIM(t.type), CHARINDEX('_', REVERSE(RTRIM(t.type)))-1)))";

    // ============ 某账号的商城角色卡 ============
    string AccountCards(string acc)
    {
        StringBuilder sb = new StringBuilder();
        try
        {
            SqlConnection shop = new SqlConnection(ShopConnString());
            try
            {
                shop.Open();
                SqlCommand c = new SqlCommand("SELECT t.cardid, t.type, t.status, ISNULL(t.game_charactername,'') cn, t.created, " + CardNameExpr + " pname FROM shop_charactercard t WHERE RTRIM(t.id)=@a ORDER BY t.cardid DESC", shop);
                c.Parameters.Add("@a", SqlDbType.VarChar, 40).Value = acc;
                List<string> rows = new List<string>();
                using (SqlDataReader r = c.ExecuteReader())
                {
                    while (r.Read())
                    {
                        long cid = Convert.ToInt64(r["cardid"]);
                        int st = Convert.ToInt32(r["status"]);
                        string stt = (st == 0) ? "未使用" : (st == 2 ? "已创建角色" : "status " + st);
                        string created = "";
                        if (r["created"] != DBNull.Value) created = Convert.ToDateTime(r["created"]).ToString("MM-dd HH:mm");
                        string row = "<tr><td>" + cid + "</td><td>" + E(r["type"]) + "</td><td><b>" + E(r["pname"]) + "</b></td><td>" + E(stt) + "</td><td>" + E(r["cn"]) + "</td><td>" + E(created) + "</td><td>";
                        if (st == 0)
                        {
                            row += "<form method='post' onsubmit=\"return confirm('删掉这张还没用的卡？')\"><input type='hidden' name='op' value='delcard'/><input type='hidden' name='t' value='acc'/><input type='hidden' name='q' value='" + E(acc) + "'/><input type='hidden' name='acc' value='" + E(acc) + "'/><input type='hidden' name='cardid' value='" + cid + "'/><button type='submit' class='danger sm'>删卡</button></form>";
                        }
                        row += "</td></tr>";
                        rows.Add(row);
                    }
                }
                if (rows.Count > 0)
                {
                    sb.Append("<div class='hr'></div><div class='t2'>已购角色卡（" + rows.Count + " 张）</div><table><tr><th>cardid</th><th>卡型</th><th>卡名</th><th>状态</th><th>角色</th><th>购买</th><th>操作</th></tr>");
                    foreach (string s in rows) sb.Append(s);
                    sb.Append("</table>");
                }
                else sb.Append("<div class='hr'></div><div class='t2'>已购角色卡</div><div class='hint'>这个账号没有商城角色卡记录。</div>");
            }
            finally { try { shop.Close(); } catch (Exception) { } }
            sb.Append(AccountPetCards(acc));
        }
        catch (Exception ex) { sb.Append("<div class='hint'>卡记录读取失败：" + E(ex.Message) + "</div>"); }
        return sb.ToString();
    }

    // ============ 全站角色卡总览 ============
    string CardListCard()
    {
        StringBuilder sb = new StringBuilder();
        sb.Append("<div class='card'><div class='t'>商城角色卡总览（最新 100 张，未使用的可删）</div><table><tr><th>cardid</th><th>账号</th><th>卡型</th><th>卡名</th><th>状态</th><th>角色</th><th>购买</th><th>删</th></tr>");
        try
        {
            SqlConnection shop = new SqlConnection(ShopConnString());
            try
            {
                shop.Open();
                SqlCommand c = new SqlCommand("SELECT TOP 100 t.cardid, RTRIM(t.id) acc, t.type, t.status, ISNULL(t.game_charactername,'') cn, t.created, " + CardNameExpr + " pname FROM shop_charactercard t ORDER BY t.cardid DESC", shop);
                int n = 0;
                using (SqlDataReader r = c.ExecuteReader())
                {
                    while (r.Read())
                    {
                        n++;
                        long cid = Convert.ToInt64(r["cardid"]);
                        int st = Convert.ToInt32(r["status"]);
                        string stt = (st == 0) ? "未使用" : (st == 2 ? "已建角色" : "status " + st);
                        string created = "";
                        if (r["created"] != DBNull.Value) created = Convert.ToDateTime(r["created"]).ToString("MM-dd HH:mm");
                        string acc = Convert.ToString(r["acc"]);
                        sb.Append("<tr><td>" + cid + "</td><td>" + E(acc) + "</td><td>" + E(r["type"]) + "</td><td><b>" + E(r["pname"]) + "</b></td><td>" + E(stt) + "</td><td>" + E(r["cn"]) + "</td><td>" + E(created) + "</td><td>");
                        if (st == 0)
                            sb.Append("<form method='post' onsubmit=\"return confirm('删掉这张还没用的卡？')\"><input type='hidden' name='op' value='delcard'/><input type='hidden' name='t' value='maint'/><input type='hidden' name='acc' value='" + E(acc) + "'/><input type='hidden' name='cardid' value='" + cid + "'/><button type='submit' class='danger sm'>删</button></form>");
                        sb.Append("</td></tr>");
                    }
                }
                if (n == 0) sb.Append("<tr><td colspan='8'>没有任何角色卡记录</td></tr>");
            }
            finally { try { shop.Close(); } catch (Exception) { } }
        }
        catch (Exception ex) { sb.Append("<tr><td colspan='8'>卡表读不了：" + E(ex.Message) + "</td></tr>"); }
        sb.Append("</table><div class='hint'>status=0 是买了但还没建角的卡；已建角色的卡不给删（删了记录跟角色会对不上）。</div>");
        sb.Append(PetCardPool());
        sb.Append("</div>");
        return sb.ToString();
    }

    // ============ 全站伙伴卡（shop_petcard）============
    string PetCardPool()
    {
        StringBuilder sb = new StringBuilder();
        sb.Append("<div class='hr'></div><div class='t2'>商城伙伴卡总览（宠物 / 女仆这类，最新 100 张）</div><table><tr><th>cardid</th><th>账号</th><th>卡型</th><th>卡名</th><th>状态</th><th>伙伴</th><th>购买</th><th>删</th></tr>");
        try
        {
            SqlConnection shop = new SqlConnection(ShopConnString());
            try
            {
                shop.Open();
                SqlCommand c = new SqlCommand("SELECT TOP 100 t.cardid, RTRIM(t.id) acc, t.type, t.status, ISNULL(t.game_petname,'') pn, t.created, " + CardNameExpr + " pname FROM shop_petcard t ORDER BY t.cardid DESC", shop);
                int n = 0;
                using (SqlDataReader r = c.ExecuteReader())
                {
                    while (r.Read())
                    {
                        n++;
                        long cid = Convert.ToInt64(r["cardid"]);
                        int st = Convert.ToInt32(r["status"]);
                        string stt = (st == 0) ? "未使用" : (st == 2 ? "已建伙伴" : "status " + st);
                        string created = "";
                        if (r["created"] != DBNull.Value) created = Convert.ToDateTime(r["created"]).ToString("MM-dd HH:mm");
                        string acc = Convert.ToString(r["acc"]);
                        sb.Append("<tr><td>" + cid + "</td><td>" + E(acc) + "</td><td>" + E(r["type"]) + "</td><td><b>" + E(r["pname"]) + "</b></td><td>" + E(stt) + "</td><td>" + E(r["pn"]) + "</td><td>" + E(created) + "</td><td>");
                        if (st == 0)
                            sb.Append("<form method='post' onsubmit=\"return confirm('删掉这张还没用的伙伴卡？')\"><input type='hidden' name='op' value='delpetcard'/><input type='hidden' name='t' value='maint'/><input type='hidden' name='acc' value='" + E(acc) + "'/><input type='hidden' name='cardid' value='" + cid + "'/><button type='submit' class='danger sm'>删</button></form>");
                        sb.Append("</td></tr>");
                    }
                }
                if (n == 0) sb.Append("<tr><td colspan='8'>没有任何伙伴卡记录</td></tr>");
            }
            finally { try { shop.Close(); } catch (Exception) { } }
        }
        catch (Exception ex) { sb.Append("<tr><td colspan='8'>伙伴卡表读不了：" + E(ex.Message) + "</td></tr>"); }
        sb.Append("</table><div class='hint'>伙伴卡买了但还没建伙伴时 status=0，可删；已建伙伴的卡不给删（删了卡跟伙伴会对不上）。</div>");
        return sb.ToString();
    }

    // ============ 某账号的商城伙伴卡 ============
    string AccountPetCards(string acc)
    {
        StringBuilder sb = new StringBuilder();
        try
        {
            SqlConnection shop = new SqlConnection(ShopConnString());
            try
            {
                shop.Open();
                SqlCommand c = new SqlCommand("SELECT t.cardid, t.type, t.status, ISNULL(t.game_petname,'') pn, t.created, " + CardNameExpr + " pname FROM shop_petcard t WHERE RTRIM(t.id)=@a ORDER BY t.cardid DESC", shop);
                c.Parameters.Add("@a", SqlDbType.VarChar, 40).Value = acc;
                List<string> rows = new List<string>();
                using (SqlDataReader r = c.ExecuteReader())
                {
                    while (r.Read())
                    {
                        long cid = Convert.ToInt64(r["cardid"]);
                        int st = Convert.ToInt32(r["status"]);
                        string stt = (st == 0) ? "未使用" : (st == 2 ? "已建伙伴" : "status " + st);
                        string created = "";
                        if (r["created"] != DBNull.Value) created = Convert.ToDateTime(r["created"]).ToString("MM-dd HH:mm");
                        string row = "<tr><td>" + cid + "</td><td>" + E(r["type"]) + "</td><td><b>" + E(r["pname"]) + "</b></td><td>" + E(stt) + "</td><td>" + E(r["pn"]) + "</td><td>" + E(created) + "</td><td>";
                        if (st == 0)
                            row += "<form method='post' onsubmit=\"return confirm('删掉这张还没用的伙伴卡？')\"><input type='hidden' name='op' value='delpetcard'/><input type='hidden' name='t' value='acc'/><input type='hidden' name='q' value='" + E(acc) + "'/><input type='hidden' name='acc' value='" + E(acc) + "'/><input type='hidden' name='cardid' value='" + cid + "'/><button type='submit' class='danger sm'>删卡</button></form>";
                        row += "</td></tr>";
                        rows.Add(row);
                    }
                }
                if (rows.Count > 0)
                {
                    sb.Append("<div class='hr'></div><div class='t2'>已购伙伴卡（" + rows.Count + " 张）</div><table><tr><th>cardid</th><th>卡型</th><th>卡名</th><th>状态</th><th>伙伴</th><th>购买</th><th>操作</th></tr>");
                    foreach (string s in rows) sb.Append(s);
                    sb.Append("</table>");
                }
                else sb.Append("<div class='hr'></div><div class='t2'>已购伙伴卡</div><div class='hint'>这个账号没有商城伙伴卡记录。</div>");
            }
            finally { try { shop.Close(); } catch (Exception) { } }
        }
        catch (Exception ex) { sb.Append("<div class='hint'>伙伴卡记录读取失败：" + E(ex.Message) + "</div>"); }
        return sb.ToString();
    }

    // ============ 账号下的伙伴（宠物 / 女仆这类）============
    string PetListCard(SqlConnection conn, string acc)
    {
        StringBuilder sb = new StringBuilder();
        sb.Append("<div class='card'><div class='t'>伙伴 / 宠物</div>");
        if (Scalar(conn, "SELECT COUNT(*) FROM account_pet_ref WHERE id='" + acc.Replace("'", "''") + "'") == 0)
        {
            sb.Append("<div class='hint'>这个账号下没有伙伴。</div></div>");
            return sb.ToString();
        }
        sb.Append("<table><tr><th>显示名</th><th>ID</th><th>类型</th><th>等级</th><th>页签</th><th>引用数</th><th>删</th></tr>");
        int n = 0;
        try
        {
            SqlCommand c = new SqlCommand(
                "SELECT r.petname, r.petid, r.tab, ISNULL(p.type,0) ptype, ISNULL(p.level,0) lvl, " +
                "(SELECT COUNT(*) FROM account_pet_ref r2 WHERE r2.petid=r.petid) refs " +
                "FROM account_pet_ref r LEFT JOIN pet p ON p.id=r.petid WHERE r.id=@a ORDER BY r.petname", conn);
            c.Parameters.Add("@a", SqlDbType.VarChar, 50).Value = acc;
            using (SqlDataReader r = c.ExecuteReader())
            {
                while (r.Read())
                {
                    n++;
                    long pid = Convert.ToInt64(r["petid"]);
                    int refs = Convert.ToInt32(r["refs"]);
                    sb.Append("<tr><td>" + E(r["petname"]) + "</td><td>" + pid + "</td><td>" + E(r["ptype"]) + "</td><td>" + E(r["lvl"]) + "</td><td>" + E(r["tab"]) + "</td><td>" + refs + "</td><td>");
                    if (refs <= 1)
                        sb.Append("<form method='post' onsubmit=\"return confirm('确认删除伙伴「" + E(r["petname"]) + "」？技能和名字登记会一起清掉。')\"><input type='hidden' name='op' value='delpet'/><input type='hidden' name='t' value='acc'/><input type='hidden' name='acc' value='" + E(acc) + "'/><input type='hidden' name='q' value='" + E(acc) + "'/><input type='hidden' name='petid' value='" + pid + "'/><button type='submit' class='danger sm'>删</button></form>");
                    else
                        sb.Append("共用，不给删");
                    sb.Append("</td></tr>");
                }
            }
        }
        catch (Exception ex) { sb.Append("<tr><td colspan='7'>读不了：" + E(ex.Message) + "</td></tr>"); }
        if (n == 0) sb.Append("<tr><td colspan='7'>这个账号下没有伙伴</td></tr>");
        sb.Append("</table><div class='hint'>删伙伴会一并清掉 pet / account_pet_ref / pet_skill / 名字登记（gameid），删完可以重新建同名伙伴。</div></div>");
        return sb.ToString();
    }

    // ============ 最近移除的物品（回收站）============
    string ArchiveCard(SqlConnection conn)
    {
        StringBuilder sb = new StringBuilder();
        sb.Append("<div class='card'><div class='t'>最近移除的物品（回收站，可恢复）</div><table><tr><th>#</th><th>角色</th><th>物品</th><th>数量</th><th>实例</th><th>时间</th><th>恢复</th></tr>");
        int n = 0;
        try
        {
            SqlCommand c = new SqlCommand("SELECT TOP 20 archive_id, char_name, class, bundle, itemID, deleted_at, restored FROM gm_item_archive ORDER BY archive_id DESC", conn);
            using (SqlDataReader r = c.ExecuteReader())
            {
                while (r.Read())
                {
                    n++;
                    long aid = Convert.ToInt64(r["archive_id"]);
                    bool done = Convert.ToInt32(r["restored"]) == 1;
                    string t = r["deleted_at"] == DBNull.Value ? "" : Convert.ToDateTime(r["deleted_at"]).ToString("MM-dd HH:mm");
                    sb.Append("<tr><td>" + aid + "</td><td>" + E(r["char_name"]) + "</td><td>" + E(LookupItemName(Convert.ToInt32(r["class"]))) + "</td><td>" + E(r["bundle"]) + "</td><td>" + E(r["itemID"]) + "</td><td>" + E(t) + "</td><td>");
                    if (done) sb.Append("已恢复");
                    else sb.Append("<form method='post'><input type='hidden' name='op' value='restoreitem'/><input type='hidden' name='t' value='maint'/><input type='hidden' name='aid' value='" + aid + "'/><button type='submit' class='sm'>恢复</button></form>");
                    sb.Append("</td></tr>");
                }
            }
        }
        catch (Exception ex) { sb.Append("<tr><td colspan='7'>读不了：" + E(ex.Message) + "</td></tr>"); }
        if (n == 0) sb.Append("<tr><td colspan='7'>还没有移除过物品</td></tr>");
        sb.Append("</table><div class='hint'>恢复要求原实例 ID 和原格位都空着；被占用时会拒绝，不会覆盖别人的东西。</div></div>");
        return sb.ToString();
    }

    // ============ 封停 / flag 异常账号 ============
    string BlockedCard(SqlConnection conn)
    {
        StringBuilder sb = new StringBuilder();
        sb.Append("<div class='card'><div class='t'>封停 / flag 异常账号</div><div class='hint'>正常账号的 flag 应该是 -1（位掩码全开）。这里列出封停时长>0 或 flag 不等于 -1 的号。</div>");
        sb.Append("<table><tr><th>账号</th><th>flag</th><th>封停开始</th><th>时长(分)</th><th>操作</th></tr>");
        try
        {
            SqlCommand c = new SqlCommand("SELECT TOP 30 id, flag, blocking_date, blocking_duration FROM account WHERE blocking_duration>0 OR flag<>-1 ORDER BY blocking_duration DESC, id", conn);
            int n = 0;
            using (SqlDataReader r = c.ExecuteReader())
            {
                while (r.Read())
                {
                    n++;
                    string id = Convert.ToString(r["id"]);
                    int fl = Convert.ToInt32(r["flag"]);
                    int dur = Convert.ToInt32(r["blocking_duration"]);
                    string bd = "";
                    if (r["blocking_date"] != DBNull.Value) bd = Convert.ToDateTime(r["blocking_date"]).ToString("yyyy-MM-dd HH:mm");
                    sb.Append("<tr><td>" + E(id) + "</td><td>" + fl + "</td><td>" + E(bd) + "</td><td>" + dur + "</td><td>");
                    sb.Append("<form method='post' style='display:inline'><input type='hidden' name='op' value='unblock'/><input type='hidden' name='t' value='maint'/><input type='hidden' name='acc' value='" + E(id) + "'/><button type='submit' class='sm'>解封</button></form> ");
                    if (fl != -1)
                        sb.Append("<form method='post' style='display:inline' onsubmit=\"return confirm('把 flag 改成 -1？只有在确认这个号被旧版封停写坏时才点。')\"><input type='hidden' name='op' value='fixflag'/><input type='hidden' name='t' value='maint'/><input type='hidden' name='acc' value='" + E(id) + "'/><button type='submit' class='sm danger'>修 flag</button></form>");
                    sb.Append("</td></tr>");
                }
            }
            if (n == 0) sb.Append("<tr><td colspan='5'>没有封停或 flag 异常的账号</td></tr>");
        }
        catch (Exception ex) { sb.Append("<tr><td colspan='5'>读取失败：" + E(ex.Message) + "</td></tr>"); }
        sb.Append("</table></div>");
        return sb.ToString();
    }

    // ============ 活动管理（只读 MVP，不写白名单/数据库/服务端） ============
    class EventMeta
    {
        public string Status;
        public string Risk;
        public string Value;
        public string Deps;
        public string Conflicts;
        public string Note;
        public int Hits;
        public string Evidence;
    }

    class ChannelSnapshot
    {
        public string Id;
        public string Path;
        public string Hash;
        public long Size;
        public string Bom;
        public List<string> Names;
        public string Error;
        public ChannelSnapshot() { Names = new List<string>(); Hash = ""; Bom = ""; Error = ""; }
    }

    Dictionary<string, EventMeta> BuildEventMetaMap()
    {
        Dictionary<string, EventMeta> m = new Dictionary<string, EventMeta>();
        EventMeta v;

        v = new EventMeta(); v.Status = "常驻精品"; v.Risk = "低"; v.Value = "双人咖啡配送/日常"; v.Deps = "任务 30981、30982/30983；NPC Liam/Gwen/Delivery；ACMTD_2019_SWEETCOFFEE；Deed 539/540/542"; v.Conflicts = "未发现当前活动共享 Condition/Deed/Meta"; v.Note = "前序 G22-069 已复核；实机体验待 E0/E3。"; v.Hits = 14; v.Evidence = "E1"; m["2019_sweet_coffee"] = v;
        v = new EventMeta(); v.Status = "常驻精品"; v.Risk = "低"; v.Value = "清扫日常，双人友好"; v.Deps = "任务 30776、30775；Street Cleaner NPC；ACMTD_CLEANING_EVENT_2018；Deed 446/513"; v.Conflicts = "未发现当前活动共享 Condition/Deed/Meta"; v.Note = "独立清洁材料与 Deed；实机日常重置待 E0 观察。"; v.Hits = 2; v.Evidence = "E1"; m["2018_Cleaning_Event"] = v;
        v = new EventMeta(); v.Status = "常驻精品"; v.Risk = "低"; v.Value = "钓鱼长链"; v.Deps = "任务 30948、30949；Antonius NPC；ACMTD_2018FISHING_CHAR/COUNT；Deed 316/317"; v.Conflicts = "未发现当前活动共享 Condition/Deed/Meta"; v.Note = "前序 G22-071 已复核；钓鱼材料为独立活动链。"; v.Hits = 2; v.Evidence = "E1"; m["2018_tirchonaill_fishing_event"] = v;
        v = new EventMeta(); v.Status = "常驻精品"; v.Risk = "低"; v.Value = "成长/周常补给"; v.Deps = "任务 30924、30925；Freeseason NPC；ACMTD_2018_FREESEASON；账号周 Deed 8"; v.Conflicts = "未发现当前活动共享 Condition/Deed/Meta"; v.Note = "前序 G22-072 已复核；周任务重置待 E0 观察。"; v.Hits = 3; v.Evidence = "E1"; m["2018_freeseason"] = v;
        v = new EventMeta(); v.Status = "常驻精品"; v.Risk = "低-中"; v.Value = "浪漫岛对话、材料交换与日常"; v.Deps = "任务 30326、30328、30330–30334、30850；island_admin/fire/caravanjoe/matemanager"; v.Conflicts = "与 eventromanticcampfire 同一浪漫岛体系，互补而非独立完整入口"; v.Note = "建议与篝火子任务成对保留；双开重复推送待 E0 观察。"; v.Hits = 7; v.Evidence = "E1"; m["romanticisland_korea"] = v;
        v = new EventMeta(); v.Status = "常驻精品"; v.Risk = "低-中"; v.Value = "浪漫岛篝火子玩法"; v.Deps = "pc_event.mint 5354 行门控；gfRomanticIsland；任务 30326 篝火链"; v.Conflicts = "依赖 romanticisland_korea 主体体系"; v.Note = "不是独立完整岛屿入口；建议成对保留。"; v.Hits = 1; v.Evidence = "E1"; m["eventromanticcampfire"] = v;

        v = new EventMeta(); v.Status = "常驻观察"; v.Risk = "中"; v.Value = "捕虫收集与日常"; v.Deps = "任务 201373、201374–201380；Caravan Joe；ACMTD_BUGHUNTING_EVENT/COUNT；Deed 198/210/212/213/428"; v.Conflicts = "Condition 243/244/245；禁止与未启用的 deadly_rps_event 同开"; v.Note = "1 小时 Condition 覆盖逻辑需 E0 观察；当前白名单内未发现第二个使用方。"; v.Hits = 3; v.Evidence = "E1"; m["bughunting2016"] = v;

        v = new EventMeta(); v.Status = "轮换"; v.Risk = "低-中"; v.Value = "钓鱼/NPC 兑换型轻活动"; v.Deps = "任务 30427、30428；mainnpc_fishing_mafia_event；Deed 171；钓鱼券 92889、奖励 92887/5000 金"; v.Conflicts = "未发现当前活动共享 Condition/Deed"; v.Note = "玩法相对轻，适合短期轮换。"; v.Hits = 3; v.Evidence = "E1"; m["Fishing_mafia_event"] = v;
        v = new EventMeta(); v.Status = "轮换"; v.Risk = "中"; v.Value = "生活技能/海滩主题"; v.Deps = "任务 30876、30877/30878；2018_beach_vacation.mint；ACMTD_VACATION_EVENT_2018；Deed 526"; v.Conflicts = "未发现当前活动共享 Condition"; v.Note = "今日任务机制需 E0 确认重置。"; v.Hits = 9; v.Evidence = "E1"; m["2018_beach_vacation"] = v;
        v = new EventMeta(); v.Status = "轮换"; v.Risk = "中"; v.Value = "复活节收集/找彩蛋"; v.Deps = "任务 30837、30838/30839、30840；Mr. Cuite Bunny；ACMTD_EASTEREGG_EVENT_2018；Deed 285/286/276"; v.Conflicts = "赛车/Race 脚本命中关键词需 E0 确认"; v.Note = "季节性更强，复活节前后优先。"; v.Hits = 5; v.Evidence = "E1"; m["easterevent_2018"] = v;
        v = new EventMeta(); v.Status = "轮换"; v.Risk = "中"; v.Value = "竞速挑战，长期常驻价值一般"; v.Deps = "任务 30311–30319、30321、30547；racing_competition_helper；ACMTD_IRIASKYRACING_CHAR；Deed 195/197/189"; v.Conflicts = "与 pillow_fight_2015 属公共互动/赛道类耦合，待 E0"; v.Note = "可能依赖公共赛道/排行榜；适合短期轮换。"; v.Hits = 3; v.Evidence = "E1"; m["IriaSkyRacingEvent"] = v;
        v = new EventMeta(); v.Status = "轮换"; v.Risk = "中"; v.Value = "收集/黄昏主题"; v.Deps = "任务 30746、30747–30749、30750；Twilight Admirer；ACMTD_TWILIGHT_EVENT；Deed 223/224/242"; v.Conflicts = "与 china_boxdrop 共用影子任务宝箱开启回调"; v.Note = "宝箱奖励槽位、重复领取需 E0 观察。"; v.Hits = 3; v.Evidence = "E1"; m["2017_twilight_event"] = v;
        v = new EventMeta(); v.Status = "轮换"; v.Risk = "中-UNKNOWN"; v.Value = "静态商店 NPC，实际玩法未核实"; v.Deps = "NPC Easter1.mint；商店商品 91174；未在 event_quest 中检出对应任务"; v.Conflicts = "任务链/可玩性证据不足"; v.Note = "轮换前先补 E0；不建议长期常驻。"; v.Hits = 1; v.Evidence = "E1/UNKNOWN"; m["Easter_2010_usa"] = v;
        v = new EventMeta(); v.Status = "轮换"; v.Risk = "中"; v.Value = "派对/PvP 色彩，不适合两人长期常驻"; v.Deps = "任务 30490；Pillow Master/Pillow Gift；枕头道具 40721、收集 75512"; v.Conflicts = "与 IriaSkyRacingEvent 属公共互动/赛道类耦合，待 E0"; v.Note = "公共互动目标/掉落需 E0；错峰体验。"; v.Hits = 3; v.Evidence = "E1"; m["pillow_fight_2015"] = v;
        v = new EventMeta(); v.Status = "轮换"; v.Risk = "中"; v.Value = "轻量在线奖励，玩法价值有限"; v.Deps = "2018_aprilfools_event.mint；180 分钟在线一次；道具 50100040"; v.Conflicts = "未检出独立 NPC/任务；重复领取规则需 E0"; v.Note = "先核对 50100040 实际内容与上限。"; v.Hits = 1; v.Evidence = "E1"; m["april_foolsday_2018"] = v;

        v = new EventMeta(); v.Status = "错峰"; v.Risk = "中"; v.Value = "影子任务额外奖励，偏附属收益"; v.Deps = "china_boxdrop_event.mint；RegisterPuzzleChest2OpenFunction；影子任务宝箱开启时追加 76302"; v.Conflicts = "与 2017_twilight_event 共用影子任务宝箱回调"; v.Note = "若宝箱掉落异常，先关本项；奖励叠加待 E0。"; v.Hits = 2; v.Evidence = "E1"; m["china_boxdrop"] = v;

        v = new EventMeta(); v.Status = "暂停待证"; v.Risk = "高-UNKNOWN"; v.Value = "玩法价值未知"; v.Deps = "脚本、DB、NPC、任务、关键词、元数据中均未检出该事件名"; v.Conflicts = "无法判断副作用"; v.Note = "暂停待证；找到引擎入口或脚本证据后再评估。"; v.Hits = 0; v.Evidence = "E1/UNKNOWN"; m["shenwu"] = v;
        v = new EventMeta(); v.Status = "暂停待证"; v.Risk = "高-UNKNOWN"; v.Value = "玩法价值未知"; v.Deps = "未检出独立事件链；仅有相似 worldcup_32_3_event_2010_korea 名称"; v.Conflicts = "无法判断是否为旧赛事别名或遗留 Flag"; v.Note = "脚本粗扫 12 处同名片段，需解析 IsCurrentEvent 调用后再判定。"; v.Hits = 12; v.Evidence = "E1/UNKNOWN"; m["3_event"] = v;
        v = new EventMeta(); v.Status = "暂停待证"; v.Risk = "高-UNKNOWN"; v.Value = "若误开，可能改变全局成长/经济倍率"; v.Deps = "CompensationTable.xml；脚本树中未检出对应事件门控"; v.Conflicts = "无法确认该 Flag 选择哪条补偿倍率表"; v.Note = "查清 Flag 与 CompensationTable ID 映射并做 E0 倍率对照前，不建议纳入常驻。"; v.Hits = 3; v.Evidence = "E1/UNKNOWN"; m["compensation"] = v;
        v = new EventMeta(); v.Status = "暂停待证"; v.Risk = "高-UNKNOWN"; v.Value = "签到福利，价值取决于内置实现"; v.Deps = "NewAttendance2017Desc.xml 与签到 UI；脚本树未检出 IsCurrentEvent；当前 UI 按钮已注释"; v.Conflicts = "无法确认内置签到系统如何读取该 Flag；状态/重置规则 UNKNOWN"; v.Note = "确认引擎签到表、每日重置、奖励上限后再评估。"; v.Hits = 0; v.Evidence = "E1/UNKNOWN"; m["new_attendance_2017_event"] = v;
        v = new EventMeta(); v.Status = "暂停待证"; v.Risk = "中-高"; v.Value = "经济补给型活动，长期常开可能造成通胀"; v.Deps = "limited_edition_multicoin_event.mint；10 分钟在线；怪物掉落 40011020；硬币链 40110001/40110012"; v.Conflicts = "怪物掉落池按强度分组追加；在线奖励周期短"; v.Note = "核对产出、堆叠、兑换上限及经济冲突；UI 入口已注释。"; v.Hits = 1; v.Evidence = "E1"; m["limited_edition_multicoin_event"] = v;

        return m;
    }

    ChannelSnapshot ReadChannelSnapshot(string id, string path)
    {
        ChannelSnapshot c = new ChannelSnapshot();
        c.Id = id; c.Path = path;
        if (!File.Exists(path)) { c.Error = "文件不存在"; return c; }
        byte[] bytes = File.ReadAllBytes(path);
        c.Size = bytes.Length;
        Encoding enc = Encoding.UTF8;
        if (bytes.Length >= 2 && bytes[0] == 0xFE && bytes[1] == 0xFF) { enc = Encoding.BigEndianUnicode; c.Bom = "UTF-16BE BOM FE FF"; }
        else if (bytes.Length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xFE) { enc = Encoding.Unicode; c.Bom = "UTF-16LE BOM FF FE"; }
        else c.Bom = "BOM 未知";
        using (SHA256 sha = SHA256.Create())
        {
            byte[] h = sha.ComputeHash(bytes);
            StringBuilder sb = new StringBuilder();
            foreach (byte b in h) sb.Append(b.ToString("X2"));
            c.Hash = sb.ToString();
        }
        string text = enc.GetString(bytes);
        Match m = Regex.Match(text, @"<event>(.*?)</event>");
        if (m.Success)
        {
            foreach (Match em in Regex.Matches(m.Groups[1].Value, @"<([^/>]+)/>")) c.Names.Add(em.Groups[1].Value);
        }
        else { c.Error = "未解析到 <event> 段"; }
        return c;
    }

    string EventPill(string status)
    {
        string cls = "pill";
        if (status == "常驻精品" || status == "常驻观察") cls += " up";
        else if (status == "暂停待证") cls += " down";
        return "<span class='" + cls + "'>" + E(status) + "</span>";
    }

    string EventCard()
    {
        StringBuilder sb = new StringBuilder();
        ChannelSnapshot ch1 = ReadChannelSnapshot("ch1", @"D:\g22\_newshop\server\GameServer64_ch1\Maintain\LocalData.xml");
        ChannelSnapshot house = ReadChannelSnapshot("house", @"D:\g22\_newshop\server\GameServer64_house\Maintain\LocalData.xml");
        Dictionary<string, EventMeta> meta = BuildEventMetaMap();

        List<string> all = new List<string>();
        foreach (string n in ch1.Names) if (!all.Contains(n)) all.Add(n);
        foreach (string n in house.Names) if (!all.Contains(n)) all.Add(n);

        string ech = Q("ech") ?? "";
        string eg = Q("eg") ?? "";
        string kw = (Q("q") ?? "").Trim().ToLower();

        sb.Append("<div class='card'><div class='t'>活动白名单基线（只读，E1 静态证据）</div>");
        sb.Append("<table><tr><th>频道</th><th>文件</th><th>大小/BOM</th><th>SHA256</th><th>活动数</th><th>运行期状态</th></tr>");
        foreach (ChannelSnapshot c in new ChannelSnapshot[] { ch1, house })
        {
            sb.Append("<tr><td>" + E(c.Id) + "</td><td class='memo'>" + E(c.Path) + "</td><td>" + c.Size + " B<br/>" + E(c.Bom) + "</td><td class='memo'>" + E(c.Hash) + "</td><td>" + c.Names.Count + "</td><td>白名单已列；E0 实机状态未验证</td></tr>");
        }
        sb.Append("</table>");
        sb.Append("<div class='hint'>来源：G22-075 并发安全审计与两两冲突矩阵；本页不调用服务端命令、不写入白名单、不改数据库。FieldEvent/日程/脚本 reload 不等于白名单热更新。</div></div>");

        sb.Append("<div class='card'><form method='get' action='default.aspx'>");
        sb.Append("<input type='hidden' name='t' value='events'/>");
        sb.Append("<div class='batch'>");
        sb.Append("<span class='batchlbl'>筛选</span>");
        sb.Append("<select name='ech'><option value=''>全部频道</option><option value='ch1'" + (ech == "ch1" ? " selected" : "") + ">ch1 主服</option><option value='house'" + (ech == "house" ? " selected" : "") + ">house 房屋</option></select>");
        sb.Append("<select name='eg'><option value=''>全部分组</option><option value='常驻精品'" + (eg == "常驻精品" ? " selected" : "") + ">常驻精品</option><option value='常驻观察'" + (eg == "常驻观察" ? " selected" : "") + ">常驻观察</option><option value='轮换'" + (eg == "轮换" ? " selected" : "") + ">轮换</option><option value='错峰'" + (eg == "错峰" ? " selected" : "") + ">错峰</option><option value='暂停待证'" + (eg == "暂停待证" ? " selected" : "") + ">暂停待证</option></select>");
        sb.Append("<input name='q' value='" + E(kw) + "' placeholder='按活动名/风险/备注搜索'/>");
        sb.Append("<button type='submit'>过滤</button>");
        sb.Append("</div></form></div>");

        int permanent = 0, watch = 0, rotate = 0, stagger = 0, paused = 0, unknown = 0;
        foreach (string n in all)
        {
            EventMeta mm = meta.ContainsKey(n) ? meta[n] : null;
            string st = mm == null ? "暂停待证" : mm.Status;
            if (st == "常驻精品") permanent++; else if (st == "常驻观察") watch++; else if (st == "轮换") rotate++; else if (st == "错峰") stagger++; else if (st == "暂停待证") paused++; else unknown++;
        }
        sb.Append("<div class='card'><div class='t'>分组概览</div><div class='kv'>");
        sb.Append("<span>常驻精品：<b>" + permanent + "</b></span><span>常驻观察：<b>" + watch + "</b></span><span>轮换：<b>" + rotate + "</b></span><span>错峰：<b>" + stagger + "</b></span><span>暂停待证：<b>" + paused + "</b></span><span>未知：<b>" + unknown + "</b></span>");
        sb.Append("</div></div>");

        sb.Append("<div class='card'><div class='t'>活动清单与风险（只读）</div>");
        sb.Append("<table><tr><th>活动</th><th>频道</th><th>建议分组</th><th>风险</th><th>玩法价值</th><th>依赖/资源链</th><th>冲突/耦合</th><th>脚本粗扫</th><th>备注与证据</th></tr>");
        int rows = 0;
        foreach (string n in all)
        {
            List<string> channels = new List<string>();
            if (ch1.Names.Contains(n)) channels.Add("ch1");
            if (house.Names.Contains(n)) channels.Add("house");
            if (ech == "ch1" && !ch1.Names.Contains(n)) continue;
            if (ech == "house" && !house.Names.Contains(n)) continue;
            EventMeta mm = meta.ContainsKey(n) ? meta[n] : null;
            string st = mm == null ? "暂停待证" : mm.Status;
            string risk = mm == null ? "未知" : mm.Risk;
            string value = mm == null ? "未登记，待补证据" : mm.Value;
            string deps = mm == null ? "未登记" : mm.Deps;
            string conflicts = mm == null ? "未登记" : mm.Conflicts;
            string note = mm == null ? "未登记到 075 结论，需补静态核验。" : mm.Note;
            string evidence = mm == null ? "E1 白名单" : mm.Evidence;
            int hits = mm == null ? 0 : mm.Hits;
            if (eg != "" && st != eg) continue;
            if (kw != "" && (n.ToLower().IndexOf(kw) < 0 && risk.ToLower().IndexOf(kw) < 0 && note.ToLower().IndexOf(kw) < 0 && conflicts.ToLower().IndexOf(kw) < 0)) continue;
            rows++;
            sb.Append("<tr><td><b>" + E(n) + "</b></td><td>" + E(string.Join(" / ", channels.ToArray())) + "</td><td>" + EventPill(st) + "</td><td>" + E(risk) + "</td><td>" + E(value) + "</td><td class='memo'>" + E(deps) + "</td><td class='memo'>" + E(conflicts) + "</td><td>" + hits + " 文件</td><td class='memo'>" + E(note) + "<br/>证据：" + E(evidence) + "</td></tr>");
        }
        if (rows == 0) sb.Append("<tr><td colspan='9'>没有匹配的活动。</td></tr>");
        sb.Append("</table>");
        sb.Append("<div class='hint'>“脚本粗扫”为活动名在 .mint 中的简单命中数，不等同于 IsCurrentEvent 调用次数；结论以 G22-075 报告为准。当前页面不提供启动、停止、删除或重载按钮。</div></div>");

        sb.Append("<div class='card'><div class='t'>后续接口预留（MVP 未启用）</div>");
        sb.Append("<div class='kv'>");
        sb.Append("<span>list_events：读取频道白名单</span><span>get_event：查看活动详情</span><span>validate_change：校验开放/关闭草案</span><span>build_backup_manifest：生成备份与回滚清单</span>");
        sb.Append("</div><div class='hint'>运行期适配器、免重启开关、服务端命令执行均属于后续隔离环境验证项；在 E0 证据补齐前，正式环境不得接入动态控制。</div></div>");
        return sb.ToString();
    }

    // ============ 骨架 ============
// ===== 20261225 G22-370：CSRF 双提交（页面内 token <-> HttpOnly Cookie，常量时间比对）=====
    const string CSRF_CK = "gm_csrf";
    string Csrf()
    {
        HttpCookie c = Request.Cookies[CSRF_CK];
        if (c != null && c.Value != null && c.Value.Length == 32) return c.Value;
        byte[] b = new byte[16];
        using (RNGCryptoServiceProvider rng = new RNGCryptoServiceProvider()) rng.GetBytes(b);
        StringBuilder sb = new StringBuilder();
        foreach (byte x in b) sb.Append(x.ToString("x2"));
        string t = sb.ToString();
        HttpCookie n = new HttpCookie(CSRF_CK, t);
        n.Path = "/gm"; n.HttpOnly = true; n.SameSite = System.Web.SameSiteMode.Lax;
        Response.Cookies.Add(n);
        return t;
    }
    bool CsrfOk()
    {
        HttpCookie c = Request.Cookies[CSRF_CK];
        if (c == null || c.Value == null) return false;
        string f = Request.Form["csrf"];
        if (f == null || f.Length == 0) f = Request["csrf"];
        if (f == null) f = "";
        string y = c.Value;
        if (f.Length != y.Length) return false;
        int d = 0;
        for (int i = 0; i < f.Length; i++) d |= (f[i] ^ y[i]);
        return d == 0;
    }
    string Head()
    {
        return "<!DOCTYPE html><html><head><meta charset='utf-8'/><script>var GM_CSRF='" + Csrf() + "';(function(){document.addEventListener('submit',function(e){var f=e.target;if(!f||f.tagName!=='FORM')return;var m=(f.getAttribute('method')||'get').toLowerCase();if(m!=='post')return;if(!f.querySelector('input[name=csrf]')){var i=document.createElement('input');i.type='hidden';i.name='csrf';i.value=GM_CSRF;f.appendChild(i);}},true);})();" + "</scr" + "ipt>" + "<meta name='viewport' content='width=device-width,initial-scale=1,viewport-fit=cover'/><title>幽幽服 GM 后台</title><style>" +
            "body{margin:0;background:#0b0f14;color:#dfe6ee;font:14px/1.65 -apple-system,'Segoe UI','Microsoft YaHei',sans-serif;-webkit-text-size-adjust:100%}" +
            ".wrap{max-width:1080px;margin:0 auto;padding:16px 16px 44px}" +
            ".bar{position:sticky;top:0;z-index:20;display:flex;align-items:center;gap:12px;padding:12px 16px;margin:0 -16px 14px;background:rgba(18,24,33,.94);border-bottom:1px solid #222f3e;backdrop-filter:blur(10px)}" +
            ".bar b{font-size:17px;color:#fff;letter-spacing:.5px}.sp{flex:1}" +
            ".bar a,.lk{color:#9dc0ff;text-decoration:none;background:none;border:0;font:inherit;cursor:pointer;padding:0} .bar a:hover{color:#cbe0ff}" +
            ".nav{display:flex;gap:8px;overflow-x:auto;margin:0 0 16px;padding-bottom:2px;scrollbar-width:none} .nav::-webkit-scrollbar{display:none}" +
            ".nav a{flex:0 0 auto;padding:9px 16px;background:#141b25;border:1px solid #22303f;border-radius:999px;color:#93a6bd;text-decoration:none;font-size:13px;white-space:nowrap}" +
            ".nav a.on{background:linear-gradient(135deg,#c8862a,#e6ac51);border-color:#e6ac51;color:#20160a;font-weight:700;box-shadow:0 2px 10px rgba(200,134,42,.25)}" +
            ".card{background:#131a24;border:1px solid #1f2b3a;border-radius:14px;padding:16px;margin-bottom:14px;overflow-x:auto}" +
            ".t{font-weight:700;font-size:15px;margin:0 0 10px;padding-left:10px;border-left:3px solid #c8862a;line-height:1.25}" +
            ".t2{font-size:12.5px;color:#8ea2b8;margin:2px 0 8px}" +
            ".kv{display:flex;flex-wrap:wrap;gap:10px 22px;color:#b9c8db;font-size:13px}.kv b{color:#ffce7a;font-size:16px;font-weight:700}" +
            ".grid{display:flex;flex-wrap:wrap;gap:8px}" +
            ".pill{font-size:12.5px;padding:6px 11px;border-radius:10px;background:#19222e;border:1px solid #22303f;color:#93a6bd}" +
            ".pill b{color:#dfe6ee}.pill.up{background:#122a1c;border-color:#205c3b;color:#8fe0a4}.pill.up b{color:#8fe0a4}.pill.down{background:#1f1820;border-color:#3a2a35;color:#a08e9a}" +
            ".btn{display:inline-block;padding:8px 14px;background:#1c2634;border:1px solid #2a3a4c;border-radius:9px;color:#9dc0ff;text-decoration:none;font-size:13px}.btn:hover{background:#22303f}" +
            ".hr{height:1px;background:#1f2b3a;margin:12px 0;border:0}" +
            "input,select,button,textarea{background:#0e141c;color:#dfe6ee;border:1px solid #2a3a4c;border-radius:9px;padding:9px 11px;font:inherit;outline:none}" +
            "input:focus,select:focus,textarea:focus{border-color:#3f6aa0;box-shadow:0 0 0 3px rgba(63,106,160,.15)}" +
            "button{background:#2f6ea8;border-color:#2f6ea8;color:#fff;cursor:pointer;font-weight:600}button:hover{background:#3b82c4}" +
            "button.danger{background:#8b2b2b;border-color:#8b2b2b}button.sm{padding:5px 10px;font-size:12px;border-radius:7px}" +
            "table{width:100%;border-collapse:collapse}th,td{text-align:left;padding:9px 8px;border-bottom:1px solid #1e2836;font-size:13px;vertical-align:top}" +
            "th{color:#8ea2b8;font-weight:600;font-size:12.5px}th,td{border-bottom:1px solid #1e2836}" +
            "td.memo{color:#8fa2ba;max-width:280px;word-break:break-all}td a{color:#9dc0ff;text-decoration:none}td a:hover{text-decoration:underline}" +
            ".pager{display:flex;align-items:center;gap:10px;margin-top:12px;flex-wrap:wrap}" +
            ".lbl{display:inline-block;width:70px;color:#9db0c8;font-size:13px}" +
            "summary{cursor:pointer;color:#9dc0ff;font-size:12.5px}" +
            ".msg{padding:11px 14px;border-radius:10px;margin-bottom:14px;font-size:13px}" +
            ".msg.good{background:#122a1c;border:1px solid #205c3b;color:#8fe0a4}.msg.bad{background:#2c1618;border:1px solid #6b2b2b;color:#ffb3b3}" +
            ".bad{color:#ffb3b3}.hint{color:#7d8fa6;font-size:12px;margin-top:8px;line-height:1.6}" +
            ".addf{display:flex;flex-wrap:wrap;gap:8px;align-items:center}" +
            "@media (max-width:760px){body{font-size:15.5px}.wrap{padding:12px 10px 36px}.bar{margin:0 -10px 12px;padding:10px 12px;flex-wrap:wrap;gap:8px}.bar b{font-size:16px}" +
            ".nav{gap:6px;margin-bottom:12px}.nav a{padding:8px 13px;font-size:13px}.card{padding:13px;border-radius:12px}" +
            "table{width:auto;min-width:100%;font-size:14px}th,td{padding:9px 10px;white-space:nowrap}" +
            "input,select,button,textarea{font-size:16px}input,select,textarea{width:100%;box-sizing:border-box}" +
            ".lbl{width:100%}.kv{gap:8px 16px}.addf input,.addf select,.addf button{width:100%}.batch label{width:100%}body{overflow-x:hidden}}" +
            ".login-bg{min-height:100vh;display:flex;align-items:center;justify-content:center;padding:24px 16px;background:radial-gradient(1200px 600px at 50% -10%,#1b2635 0%,#0b0f14 60%)}" +
            ".login-box{width:100%;max-width:360px;background:#131a24;border:1px solid #26333f;border-radius:18px;padding:26px 22px 20px;box-shadow:0 20px 60px rgba(0,0,0,.45)}" +
            ".login-logo{width:56px;height:56px;line-height:56px;text-align:center;margin:0 auto 12px;border-radius:16px;font-size:26px;font-weight:700;color:#20160a;background:linear-gradient(135deg,#c8862a,#e6ac51)}" +
            ".login-title{text-align:center;font-size:19px;font-weight:700;color:#fff;letter-spacing:1px}" +
            ".login-sub{text-align:center;font-size:12.5px;color:#8095ab;margin:6px 0 18px}" +
            ".login-form{display:flex;flex-direction:column;gap:10px}" +
            ".login-form input{width:100%;box-sizing:border-box;text-align:center}" +
            ".login-form button{padding:11px 0;font-size:15px}" +
            "tr:nth-child(even) td{background:#151d28}tr:hover td{background:#1a2431}" +
            ".batch{display:flex;flex-wrap:wrap;gap:10px;align-items:center;margin:0 0 14px;padding:12px;background:#0f1620;border:1px dashed #2a3a4c;border-radius:10px}" +
            ".batch .batchlbl{font-weight:700;color:#ffce7a;font-size:13px}" +
            ".batch label{display:flex;align-items:center;gap:6px;font-size:13px;color:#93a6bd}" +
            ".batch input[name=clsid]{width:110px}.batch input[name=qty]{width:64px}" +
            ".batch .grow{flex:1 1 240px}.batch .grow input{flex:1;min-width:0}" +
            "</style></head><body>";
    }

    string LoginHtml(string msg)
    {
        StringBuilder sb = new StringBuilder();
        sb.Append(Head());
        sb.Append("<div class='login-bg'><div class='login-box'>");
        sb.Append("<div class='login-logo'>幽</div>");
        sb.Append("<div class='login-title'>幽幽服 GM 后台</div>");
        sb.Append("<div class='login-sub'>服务器管理 · 玩家数据 · 发放与充值</div>");
        if (!string.IsNullOrEmpty(msg)) sb.Append("<div class='msg bad'>" + E(msg) + "</div>");
        sb.Append("<form method='post' class='login-form'><input type='hidden' name='op' value='login'/>");
        sb.Append("<input type='password' name='pw' placeholder='管理密码' autofocus />");
        sb.Append("<button type='submit'>登 录</button></form>");
        sb.Append("<div class='hint' style='text-align:center'>仅限服主使用 · 连错 5 次锁 IP 5 分钟</div>");
        sb.Append("</div></div></body></html>");
        return sb.ToString();
    }
</script>
