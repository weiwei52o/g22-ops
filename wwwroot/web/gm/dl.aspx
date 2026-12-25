<%@ Page Language="C#" ValidateRequest="false" %>
<%@ Import Namespace="System" %>
<%@ Import Namespace="System.Data" %>
<%@ Import Namespace="System.Data.SqlClient" %>
<%@ Import Namespace="System.Security.Cryptography" %>
<%@ Import Namespace="System.Text" %>
<%@ Import Namespace="System.IO" %>
<%@ Import Namespace="System.Web" %>
<script runat="server">
    // 20261225 G22-369：口令不再硬编码，改为逐次读服务器本地文件（改文件即生效，不必回收应用池）
    static string GMPASS { get { return GmSecret("gm.pass"); } }
    static readonly string SECRET = System.Configuration.ConfigurationManager.AppSettings["DlToken"];
    static readonly string CS = System.Configuration.ConfigurationManager.ConnectionStrings["MabiDB"].ConnectionString;
    const string COOKIE = "g22dl";
    const string MROOT = @"D:\g22\_newshop\server\_master";

    string Hash(string s)
    {
        using (SHA256 sha = SHA256.Create())
        {
            byte[] h = sha.ComputeHash(Encoding.UTF8.GetBytes(s));
            StringBuilder sb = new StringBuilder();
            foreach (byte b in h) sb.Append(b.ToString("x2"));
            return sb.ToString();
        }
    }
    string Token() { return Hash(SECRET + "|" + GMPASS); }
    bool Authed()
    {
        HttpCookie c = Request.Cookies[COOKIE];
        return c != null && c.Value == Token();
    }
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
        if (allow.Length == 0) { GmAuthLog("deny-noallow", "dl"); return false; }   // 20261225 G22-372：fail-closed，白名单缺失/为空/读取失败一律拒绝（原为 fail-open）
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
    static void GmAuthLog(string result, string tag)
    {
        string line = DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + " | " + tag + " | " + result + " | ip=" + Convert.ToString(System.Web.HttpContext.Current.Request.UserHostAddress) + "\r\n";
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
    }// ===== 20261225 G22-370：CSRF 双提交（页面内 token <-> HttpOnly Cookie，常量时间比对）=====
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
// ===== 20261225 G22-370：动作用 POST 表单提交（GET 不再能改数据），带 CSRF token =====
    string Act(string code, string act, string label, string confirmText, string color)
    {
        string col = (color == null || color.Length == 0) ? "#8fc4ff" : color;
        string onclick = (confirmText == null || confirmText.Length == 0) ? "" : " onclick=\"return confirm('" + confirmText + "')\"";
        return "<form method=\"post\" style=\"display:inline;margin:0\">"
             + "<input type=\"hidden\" name=\"csrf\" value=\"" + Csrf() + "\" />"
             + "<input type=\"hidden\" name=\"a\" value=\"" + act + "\" />"
             + "<input type=\"hidden\" name=\"c\" value=\"" + E(code) + "\" />"
             + "<button type=\"submit\" style=\"background:none;border:0;padding:0;margin-right:10px;cursor:pointer;font:inherit;color:" + col + "\"" + onclick + ">" + label + "</button></form>";
    }    string NewCode()
    {
        byte[] b = new byte[6];
        using (RNGCryptoServiceProvider rng = new RNGCryptoServiceProvider()) rng.GetBytes(b);
        StringBuilder sb = new StringBuilder();
        foreach (byte x in b) sb.Append(x.ToString("x2"));
        return sb.ToString();
    }
    int Run(string sql, params SqlParameter[] ps)
    {
        using (SqlConnection c = new SqlConnection(CS))
        {
            c.Open();
            SqlCommand cmd = new SqlCommand(sql, c);
            if (ps != null) cmd.Parameters.AddRange(ps);
            return cmd.ExecuteNonQuery();
        }
    }
    DataTable Query(string sql)
    {
        DataTable t = new DataTable();
        using (SqlConnection c = new SqlConnection(CS))
        {
            c.Open();
            SqlCommand cmd = new SqlCommand(sql, c);
            SqlDataAdapter da = new SqlDataAdapter(cmd);
            da.Fill(t);
        }
        return t;
    }
    string E(object o) { return Server.HtmlEncode(Convert.ToString(o)); }

    // ---- 推送开关（清单三件套快照）----
    string[] TRIO = new string[] { "files.txt", "files.txt.sig", "version.txt" };
    string ManDir(string name) { return Path.Combine(MROOT, name); }
    string VerOf(string dir)
    {
        string p = Path.Combine(dir, "version.txt");
        if (!File.Exists(p)) return "—";
        return File.ReadAllText(p, Encoding.ASCII).Trim();
    }
    string ShaOf(string dir)
    {
        string p = Path.Combine(dir, "files.txt");
        if (!File.Exists(p)) return "—";
        using (SHA256 sha = SHA256.Create())
        using (FileStream fs = File.OpenRead(p))
        {
            byte[] h = sha.ComputeHash(fs);
            StringBuilder sb = new StringBuilder();
            for (int i = 0; i < 8; i++) sb.Append(h[i].ToString("x2"));
            return sb.ToString();
        }
    }
    bool PushLive()
    {
        return ShaOf(ManDir("Launcher")) == ShaOf(ManDir("Launcher_dev"))
            && VerOf(ManDir("Launcher")) == VerOf(ManDir("Launcher_dev"));
    }
    void CopyTrio(string from, string to)
    {
        foreach (string n in TRIO)
        {
            string s = Path.Combine(from, n);
            if (!File.Exists(s)) throw new Exception("缺少快照文件：" + s);
            File.Copy(s, Path.Combine(to, n), true);
        }
    }
    // 记录最近一次推送开关动作，页面刷新后也能看到，避免「点了没反应、刷新不知道状态」
    string PushStateFile() { return Path.Combine(MROOT, "_push_state.txt"); }
    void SavePushState(string act)
    {
        try
        {
            string note = act == "pause" ? "暂停推送" : (act == "resume" ? "开启推送" : "同步最后发布快照");
            File.WriteAllText(PushStateFile(), act + "|" + DateTime.Now.ToString("yyyy-MM-dd HH:mm") + "|" + VerOf(ManDir("Launcher")) + "|" + note, Encoding.UTF8);
        }
        catch (Exception) { }
    }
    string PushStateText()
    {
        try
        {
            string p = PushStateFile();
            if (!File.Exists(p)) return "无记录（还没点过开关）";
            string[] s = File.ReadAllText(p, Encoding.UTF8).Split('|');
            if (s.Length < 4) return "无记录（还没点过开关）";
            return s[3] + " · " + s[1] + " · 当时对外版本 " + s[2];
        }
        catch (Exception) { return "读取失败"; }
    }
    // 最近一次动作是不是「暂停」。不能只看版本是否相等：没有新版时暂停/开启版本号是一样的
    bool PushPaused()
    {
        if (PausedLocked()) return true;   // 锁文件优先：只有点「开启推送」才会删它
        try
        {
            string p = PushStateFile();
            if (!File.Exists(p)) return false;
            string[] s = File.ReadAllText(p, Encoding.UTF8).Split('|');
            return s.Length > 0 && s[0] == "pause";
        }
        catch (Exception) { return false; }
    }

    // ---- 暂停锁：粘性开关，只有「暂停推送」写入、「开启推送」清除；发版只调 publish，不会自动解开 ----
    string PushLockFile() { return Path.Combine(MROOT, "_push_lock.txt"); }
    bool PausedLocked() { return File.Exists(PushLockFile()); }
    void SetPausedLock(bool on)
    {
        try
        {
            if (on) File.WriteAllText(PushLockFile(), "pause|" + DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss"), Encoding.UTF8);
            else if (File.Exists(PushLockFile())) File.Delete(PushLockFile());
        }
        catch (Exception) { }
    }
    string PushLogFile() { return Path.Combine(MROOT, "_push_log.txt"); }
    void PushLog(string act, string detail)
    {
        try
        {
            File.AppendAllText(PushLogFile(), DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + " | " + act + " | " + detail + "\r\n", Encoding.UTF8);
        }
        catch (Exception) { }
    }
    string PushLogTail(int n)
    {
        try
        {
            string p = PushLogFile();
            if (!File.Exists(p)) return "还没有记录";
            string[] all = File.ReadAllLines(p, Encoding.UTF8);
            int from = Math.Max(0, all.Length - n);
            StringBuilder sb = new StringBuilder();
            for (int i = all.Length - 1; i >= from; i--) sb.Append(all[i]).Append("<br/>");
            return sb.ToString();
        }
        catch (Exception) { return "读取失败"; }
    }
    System.Collections.Generic.Dictionary<string, string> ReadManifest(string dir)
    {
        System.Collections.Generic.Dictionary<string, string> d =
            new System.Collections.Generic.Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
        string p = Path.Combine(dir, "files.txt");
        if (!File.Exists(p)) return d;
        foreach (string line in File.ReadAllLines(p, Encoding.UTF8))
        {
            if (line.Length == 0 || line[0] == '#') continue;
            string[] s = line.Split('|');
            if (s.Length >= 3) d[s[0]] = s[2];
        }
        return d;
    }
    // 把内网版本真正推给玩家：先补齐 sha 变了的文件（优先取内网增量目录 updates_dev），再换清单三件套
    string PublishPublic()
    {
        System.Collections.Generic.Dictionary<string, string> dev = ReadManifest(ManDir("Launcher_dev"));
        System.Collections.Generic.Dictionary<string, string> pub = ReadManifest(ManDir("Launcher"));
        int copied = 0;
        foreach (System.Collections.Generic.KeyValuePair<string, string> kv in dev)
        {
            string got;
            if (pub.TryGetValue(kv.Key, out got) && string.Equals(got, kv.Value, StringComparison.OrdinalIgnoreCase)) continue;
            string rel = kv.Key.Replace('/', '\\');
            string src = Path.Combine(MROOT, @"updates_dev", rel);
            if (!File.Exists(src)) src = Path.Combine(MROOT, "updates", rel);
            if (!File.Exists(src)) throw new Exception("内网目录里找不到文件：" + kv.Key);
            string dst = Path.Combine(MROOT, "updates", rel);
            string dir = Path.GetDirectoryName(dst);
            if (!Directory.Exists(dir)) Directory.CreateDirectory(dir);
            File.Copy(src, dst, true);
            copied++;
        }
        CopyTrio(ManDir("Launcher_dev"), ManDir("Launcher_pub"));
        CopyTrio(ManDir("Launcher_dev"), ManDir("Launcher"));
        return copied.ToString();
    }
</script>
<% 
    if (!IpAllowed())
    {
        GmAuthLog("deny-ip", "dl");
        Response.StatusCode = 404;
        Response.Write("Not Found");
        Response.End();
        return;
    }
    if (Request.Form["pw"] != null)
    {
        string dlip = GmIpNorm(Convert.ToString(Request.UserHostAddress));
        int dlRemain = 0; string dlWhy = "";
        if (GmFailLocked(dlip, out dlRemain, out dlWhy))   // 20261225 G22-379：与 default 同源锁定
        {
            GmAuthLog("login-locked:" + dlWhy, "dl");
            Response.StatusCode = 403;
            Response.Write(dlWhy.StartsWith("fail-corrupt") ? "登录状态文件异常，已临时拒绝（请用本机 127.0.0.1 进入并清理 _gm_fail）" : ("已锁定，约 " + (dlRemain / 60 + 1) + " 分钟后再试"));
            return;
        }
        if (GMPASS.Length > 0 && Same(Request.Form["pw"], GMPASS))
        {
            HttpCookie ck = new HttpCookie(COOKIE, Token());
            ck.Expires = DateTime.Now.AddDays(7);
            ck.Path = "/gm";
            ck.HttpOnly = true;
            ck.SameSite = System.Web.SameSiteMode.Lax;
            Response.Cookies.Add(ck);
            GmFailClear(dlip);   // 20261225 G22-379：成功清零
            GmAuthLog("login-ok", "dl");
            Response.Redirect("/gm/dl.aspx");
            return;
        }
        int dlLock = 0; string dlErr = "";
        GmFailRegister(dlip, out dlLock, out dlErr);   // 20261225 G22-379：失败计数落盘
        GmAuthLog("login-fail" + (dlLock > 0 ? ":locked" + (dlLock / 60) + "min" : "") + (dlErr.Length > 0 ? ":" + dlErr : ""), "dl");
    }
    string msg = Request["m"] ?? "";
    string a = Request["a"] ?? "";
    // G22-370：任何动作都必须 POST + CSRF token（旧 GET 链接一律失效）
    if (a.Length > 0 && !CsrfOk())
    {
        GmAuthLog("deny-csrf", "dl");
        Response.StatusCode = 403;
        Response.Write("CSRF 校验失败：请刷新页面后重试");
        Response.End();
        return;
    }
    string okAct = Request["ok"] ?? "";   // 仅用于显示"刚做了什么"，不参与执行
    if (Authed() && AUTHLOG_ERR.Length > 0) Response.Write("<div style='background:#fdecec;border:1px solid #f3c2c2;color:#a12f2f;padding:9px 13px;margin:10px;border-radius:6px'>审计日志异常：" + Server.HtmlEncode(AUTHLOG_ERR) + "</div>");
    if (Authed())
    {
        try
        {
            if (a == "add")
            {
                string name = (Request["n"] ?? "").Trim();
                if (name.Length > 0)
                {
                    Run("INSERT INTO dbo.g22_dl(code,name) VALUES(@c,@n)", new SqlParameter[] {
                        new SqlParameter("@c", NewCode()), new SqlParameter("@n", name) });
                    msg = "已新增：" + name;
                }
            }
            else if (a == "approve")
            {
                Run("UPDATE dbo.g22_dl SET enabled=1, pending=0 WHERE code=@c",
                    new SqlParameter[] { new SqlParameter("@c", Request["c"]) });
                msg = "已放行";
            }
            else if (a == "toggle")
            {
                Run("UPDATE dbo.g22_dl SET enabled = CASE WHEN enabled=1 THEN 0 ELSE 1 END WHERE code=@c",
                    new SqlParameter[] { new SqlParameter("@c", Request["c"]) });
                msg = "已切换状态";
            }
            else if (a == "bind")
            {
                Run("UPDATE dbo.g22_dl SET bind_ip = CASE WHEN bind_ip=1 THEN 0 ELSE 1 END, ip = NULL WHERE code=@c",
                    new SqlParameter[] { new SqlParameter("@c", Request["c"]) });
                msg = "已切换机器绑定（切换时清空已绑定地址）";
            }
            else if (a == "unbind")
            {
                Run("UPDATE dbo.g22_dl SET ip = NULL WHERE code=@c",
                    new SqlParameter[] { new SqlParameter("@c", Request["c"]) });
                msg = "已解绑地址";
            }
            else if (a == "unfp")
            {
                Run("UPDATE dbo.g22_dl SET fp = NULL, fp_time = NULL WHERE code=@c",
                    new SqlParameter[] { new SqlParameter("@c", Request["c"]) });
                msg = "已解绑机器：他那边下次启动会自动绑到新机器";
            }
            else if (a == "reset")
            {
                Run("UPDATE dbo.g22_dl SET bytes=0, hits=0 WHERE code=@c",
                    new SqlParameter[] { new SqlParameter("@c", Request["c"]) });
                msg = "已清零流量统计";
            }
            else if (a == "del")
            {
                Run("DELETE FROM dbo.g22_dl WHERE code=@c",
                    new SqlParameter[] { new SqlParameter("@c", Request["c"]) });
                msg = "已删除授权";
            }
            else if (a == "push_pause")
            {
                if (PushPaused())
                {
                    msg = "现在已经是内网测试模式（已锁住），没有改动。";
                }
                else
                {
                    CopyTrio(ManDir("Launcher_pub"), ManDir("Launcher"));
                    SetPausedLock(true);
                    SavePushState("pause");
                    PushLog("pause", "对外=" + VerOf(ManDir("Launcher")) + " 内网=" + VerOf(ManDir("Launcher_dev")));
                    msg = "已进入内网测试模式：对外退回到 " + VerOf(ManDir("Launcher")) + "。以后发版只进内网，不会再自动推给玩家，直到你亲手点「开启推送」。";
                }
            }
            else if (a == "push_resume")
            {
                string n = PublishPublic();
                SetPausedLock(false);
                SavePushState("resume");
                PushLog("resume", "对外=" + VerOf(ManDir("Launcher")) + " 补传文件=" + n);
                msg = "已开启推送：对外切到 " + VerOf(ManDir("Launcher")) + "（补传 " + n + " 个文件），玩家下次启动就会更新。";
            }
            else if (a == "publish")   // 发版唯一入口：暂停时只登记快照、不对外
            {
                if (PushPaused())
                {
                    CopyTrio(ManDir("Launcher_dev"), ManDir("Launcher_pub"));
                    SavePushState("sync");
                    PushLog("publish-paused", "内网=" + VerOf(ManDir("Launcher_dev")) + " 对外仍=" + VerOf(ManDir("Launcher")));
                    msg = "内网版本 " + VerOf(ManDir("Launcher_dev")) + " 已登记好。现在是内网测试模式，对外仍是 " + VerOf(ManDir("Launcher")) + "，玩家收不到。";
                }
                else
                {
                    string n = PublishPublic();
                    SavePushState("publish");
                    PushLog("publish", "对外=" + VerOf(ManDir("Launcher")) + " 补传文件=" + n);
                    msg = "已把 " + VerOf(ManDir("Launcher")) + " 推给玩家（补传 " + n + " 个文件）。";
                }
            }
            else if (a == "push_sync")   // 只把内网版本登记为「最后发布快照」，不改对外
            {
                CopyTrio(ManDir("Launcher_dev"), ManDir("Launcher_pub"));
                SavePushState("sync");
                PushLog("sync", "快照=" + VerOf(ManDir("Launcher_pub")) + " 对外仍=" + VerOf(ManDir("Launcher")));
                msg = "已把内网版本 " + VerOf(ManDir("Launcher_dev")) + " 记为最后发布快照，对外版本不变。";
            }
            else if (a == "devon" || a == "devoff")
            {
                Run("UPDATE dbo.g22_dl SET dev_channel=@v WHERE code=@c", new SqlParameter[] {
                    new SqlParameter("@v", a == "devon" ? 1 : 0),
                    new SqlParameter("@c", Request["c"]) });
                msg = a == "devon" ? "已切成内测通道：这台机器拿内网最新版，其他玩家不受影响" : "已切回正式通道";
            }
        }
        catch (Exception ex) { msg = "操作失败：" + ex.Message; }
    }
    // 做完动作立刻跳回干净的 GET 地址（PRG）：刷新页面不会再弹「重新提交表单」，也不会重复执行
    if (msg.Length > 0 && a.Length > 0)
    {
        Response.Redirect("/gm/dl.aspx?ok=" + System.Web.HttpUtility.UrlEncode(a) + "&m=" + System.Web.HttpUtility.UrlEncode(msg), false);
        return;
    }
%>
<!DOCTYPE html>
<html><head><meta charset="utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<title>G22 下载授权后台</title>
<style>
 body{margin:0;background:#0f1720;color:#dfe8f2;font:14px/1.6 "Microsoft YaHei",sans-serif;-webkit-text-size-adjust:100%}
 .wrap{max-width:1180px;margin:30px auto;padding:0 18px}
 h1{font-size:20px;margin:0 0 4px}
 .sub{color:#7f93a8;font-size:12px;margin-bottom:18px}
 .card{background:#16202b;border:1px solid #22303f;border-radius:10px;padding:16px;margin-bottom:16px}
 .tablebox{overflow-x:auto;-webkit-overflow-scrolling:touch}
 table{width:100%;border-collapse:collapse;font-size:13px}
 th,td{padding:8px 6px;border-bottom:1px solid #202c39;text-align:left;white-space:nowrap}
 th{color:#8fa6bd;font-weight:400;font-size:12px}
 .on{color:#5ad18a}.off{color:#e06b6b}.wait{color:#f0b465}
 a{color:#8fc4ff;text-decoration:none;margin-right:10px}
 a:hover{text-decoration:underline}
 .row{display:flex;gap:8px;align-items:center;flex-wrap:wrap}
 input[type=text],input[type=password]{background:#0d151d;border:1px solid #2b3c4e;color:#dfe8f2;border-radius:6px;padding:6px 10px;width:180px}
 button{background:#2b7ad6;border:0;color:#fff;border-radius:6px;padding:6px 14px;cursor:pointer}
 button.pause{background:#a4551c}
 button.resume{background:#1f7a45}
 .msg{background:#1d3a2b;border:1px solid #2f6a4c;color:#a8e6c1;padding:8px 12px;border-radius:8px;margin-bottom:14px}
 code{background:#0d151d;padding:2px 6px;border-radius:4px;color:#9fd0ff}
 .hint{color:#7f93a8;font-size:12px;margin-top:10px}
 .topbar{display:flex;justify-content:space-between;align-items:center;gap:10px;margin-bottom:14px}
 .back{background:#1c2836;border:1px solid #2b3c4e;border-radius:8px;padding:8px 14px;color:#cfe2f7;font-size:14px;display:inline-block}
 .pushrow{margin:6px 0;font-size:14px}
 .pushkey{color:#8fa6bd;display:inline-block;min-width:112px}
 @media (max-width:720px){
   body{font-size:16px}
   .wrap{margin:12px auto;padding:0 10px}
   h1{font-size:20px}
   .sub{font-size:13px}
   table{font-size:14px}
   th,td{padding:9px 8px}
   input[type=text],input[type=password]{width:100%;padding:10px}
   button{padding:10px 16px;font-size:15px}
   .row{gap:10px}
   .row button,.row input[type=submit]{width:100%}
   .pushkey{min-width:0;display:block}
   .actions a{display:inline-block;padding:4px 0;margin-right:14px}
 }
</style></head><body><div class="wrap">
<div class="topbar">
  <div><b style="color:#8fc4ff">幽幽服</b> <span class="sub" style="margin:0">G22 下载授权后台</span></div>
  <a class="back" href="/gm/default.aspx">← 返回主页</a>
</div>
<% if (!Authed()) { %>
  <h1>登录</h1>
  <div class="sub">只有这里登记过的授权码才能下载 · 默认拒绝其他人</div>
  <div class="card">
    <form method="post"><input type="hidden" name="csrf" value="<%= Csrf() %>" /><div class="row"><input type="password" name="pw" placeholder="管理密码" /><button type="submit">进入</button></div></form>
  </div>
<% return; } %>
  <div class="sub">白名单模式：只有下表里的授权码能下载 · 停用=立刻断开</div>
<% if (msg.Length > 0 && !(okAct == "push_pause" || okAct == "push_resume" || okAct == "push_sync" || okAct == "publish")) { %><div class="msg"><%= E(msg) %></div><% } %>
  <div class="card">
   <form method="post" class="row">
     <input type="hidden" name="csrf" value="<%= Csrf() %>" />
     <input type="hidden" name="a" value="add" />
     <input type="text" name="n" placeholder="新增：备注名字，例如 张三" />
     <button type="submit">新增授权并生成启动器包</button>
   </form>
   <div class="hint">新增后点下表的「下载包」，把那个 zip 发给他就行；他解压到客户端根目录双击。</div>
  </div>
  <div class="card">
    <div style="font-size:16px;font-weight:700;margin-bottom:4px">推送开关（内网测试模式）</div>
    <div class="hint" style="margin:0 0 10px">暂停是<b style="color:#f0c070">粘性</b>的：点一次「暂停推送」，以后发版都只进内网，<b>只有你亲手点「开启推送」才会对外</b>。你的机器走内测通道，能拿内网最新版，玩家那边不动。</div>
<%
       bool paused = PushPaused();
       string vOut = VerOf(ManDir("Launcher"));
       string vPub = VerOf(ManDir("Launcher_pub"));
       string vDev = VerOf(ManDir("Launcher_dev"));
       bool pushActOnPage = (okAct == "push_pause" || okAct == "push_resume" || okAct == "push_sync" || okAct == "publish");
%>
    <div class="pushrow"><span class="pushkey">当前状态</span>
<% if (paused) { %><b class="on">● 内网测试模式（已锁住，不会自动推）</b><% } else { %><b class="wait">● 对外推送中</b><% } %>
    </div>
<% if (pushActOnPage && msg.Length > 0) { %><div class="msg" style="margin:8px 0 0">✔ <%= E(msg) %></div><% } %>
    <div class="hint" style="margin:8px 0 0">上次操作：<b style="color:#9cc7ff"><%= E(PushStateText()) %></b></div>
    <div class="pushrow"><span class="pushkey">对外（玩家实际拿到）</span><b><%= E(vOut) %></b> · 清单 <%= ShaOf(ManDir("Launcher")) %></div>
    <div class="pushrow"><span class="pushkey">最后发布快照</span><b><%= E(vPub) %></b> · 清单 <%= ShaOf(ManDir("Launcher_pub")) %></div>
    <div class="pushrow"><span class="pushkey">内网版本</span><b><%= E(vDev) %></b> · 清单 <%= ShaOf(ManDir("Launcher_dev")) %></div>
<% if (vDev == vPub) { %>
    <div class="hint" style="color:#8fa8c0">内网版和最后发布快照都是 <b><%= E(vDev) %></b>，暂时没有待发的新版本。</div>
<% } else if (paused) { %>
    <div class="hint" style="color:#f0c070">内网有新版 <b><%= E(vDev) %></b> 等着，玩家现在是 <b><%= E(vOut) %></b>。你那边走内测通道可以直接测，验完再点「开启推送」。</div>
<% } else { %>
    <div class="hint" style="color:#8fe0a4">内网新版 <b><%= E(vDev) %></b> 已在推，玩家下次启动就会更新。</div>
<% } %>
    <form method="post" class="row" style="margin-top:12px">
      <button class="pause" name="a" value="push_pause" onclick="return confirm('进入内网测试模式：对外退回最后发布快照，之后发版都不会自动推给玩家。')">暂停推送（内网测试）</button>
      <button class="resume" name="a" value="push_resume" onclick="return confirm('开启推送：把内网版本推给所有玩家？')">开启推送（对外发布）</button>
    </form>
    <form method="post" style="margin-top:8px">
      <button name="a" value="publish" style="background:#1c2836;border-color:#2c4055;color:#9cc7ff" onclick="return confirm('发版：暂停时只登记内网、不对外。')">发版（暂停时只进内网）</button>
      <button name="a" value="push_sync" style="background:#1c2836;border-color:#2c4055;color:#9cc7ff;margin-left:8px" onclick="return confirm('把内网版本记为最后发布快照？对外版本不变。')">只记快照不动对外</button>
    </form>
    <div class="hint" style="margin-top:10px">我这边发版只用这一条（不会再碰 push_resume）：<br/>
      <code>$t=$s.Cookies.GetCookies('http://127.0.0.1:18085')['gm_csrf'].Value<br/>Invoke-WebRequest http://127.0.0.1:18085/gm/dl.aspx -Method POST -Body @{a='publish';csrf=$t} -WebSession $s</code></div>
    <div class="hint" style="margin-top:6px">最近动作（新→旧）：<br/><span style="color:#9fb3c6;font-size:12px"><%= PushLogTail(6) %></span></div>
  </div>
  <div class="card">
<% int pendN = Convert.ToInt32(Query("SELECT COUNT(*) AS c FROM dbo.g22_dl WHERE pending=1").Rows[0]["c"]); if (pendN > 0) { %>
  <div class="msg" style="background:#3a2c14;border-color:#7a5a20;color:#f0c070">现在有 <b><%= pendN %></b> 个人在等放行，点表格里的「放行」即可。</div>
<% } %>
  <div class="tablebox">
  <table>
    <tr><th>名字</th><th>授权码</th><th>状态</th><th>通道</th><th>已下载</th><th>次数</th><th>最近使用</th><th>来源IP</th><th>机器指纹</th><th>IP绑定</th><th>操作</th></tr>
<%
    DataTable dt = Query("SELECT code,name,enabled,pending,bind_ip,ip,bytes,hits,last_time,last_ip,created,fp,fp_time,dev_channel FROM dbo.g22_dl ORDER BY created DESC");
    long tot = 0;
    foreach (DataRow r in dt.Rows)
    {
        string code = Convert.ToString(r["code"]);
        bool en = Convert.ToBoolean(r["enabled"]);
        bool pend = Convert.ToBoolean(r["pending"]);
        bool bi = Convert.ToBoolean(r["bind_ip"]);
        long by = Convert.ToInt64(r["bytes"]);
        tot += by;
        string last = r["last_time"] == DBNull.Value ? "—" : Convert.ToDateTime(r["last_time"]).ToString("MM-dd HH:mm");
        string ip = r["last_ip"] == DBNull.Value ? "—" : Convert.ToString(r["last_ip"]);
        string bip = r["ip"] == DBNull.Value ? "未绑定" : Convert.ToString(r["ip"]);
        string fp = r["fp"] == DBNull.Value ? "" : Convert.ToString(r["fp"]).Trim();
        string fpt = r["fp_time"] == DBNull.Value ? "" : Convert.ToDateTime(r["fp_time"]).ToString("MM-dd HH:mm");
        bool dch = Convert.ToBoolean(r["dev_channel"]);
%>
    <tr>
      <td><%= E(r["name"]) %></td>
      <td><code><%= E(code) %></code></td>
      <td class="<%= en ? "on" : (pend ? "wait" : "off") %>"><%= en ? "启用" : (pend ? "待放行" : "已锁定") %></td>
      <td><%= Act(code, dch ? "devoff" : "devon", dch ? "内测" : "正式", "", dch ? "#f0b465" : "#8fc4ff") %></td>
      <td><%= (by / 1048576.0).ToString("0.0") %> MB</td>
      <td><%= E(r["hits"]) %></td>
      <td><%= E(last) %></td>
      <td><%= E(ip) %></td>
      <td><%= fp.Length == 0 ? "未绑定" : (E(fp.Substring(0, Math.Min(8, fp.Length)) + "…") + "<br/><span style=\"color:#7d8c9e\">" + E(fpt) + "</span>") %></td>
      <td><%= bi ? ("开·" + E(bip)) : "关" %></td>
      <td class="actions">
        <a href="/gm/dlzip.aspx?c=<%= E(code) %>">下载包</a>
        <% if (!en) { %><%= Act(code, "approve", "放行", "", "#5ad18a") %><% } %>
        <%= Act(code, "toggle", en ? "锁定" : "解锁", "", "") %>
        <%= Act(code, "unfp", "解绑机器", "确认给他换机/重装？解绑后下一台用这个码的电脑会自动占住。", "") %>
        <%= Act(code, "unbind", "解绑IP", "", "") %>
        <%= Act(code, "reset", "清零", "", "") %>
        <%= Act(code, "del", "删除", "删除后他立刻下不了，确定？", "") %>
      </td>
    </tr>
<% } %>
  </table>
  </div>
  <div class="hint">合计已下发 <%= (tot / 1073741824.0).ToString("0.00") %> GB · 共 <%= dt.Rows.Count %> 个授权 · 机器指纹为首次启动自动绑定，玩家换机或重装系统点「解绑机器」即可</div>
  </div>
</div></body></html>
