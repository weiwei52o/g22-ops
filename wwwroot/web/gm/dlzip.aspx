<%@ Page Language="C#" ValidateRequest="false" %>
<%@ Import Namespace="System" %>
<%@ Import Namespace="System.IO" %>
<%@ Import Namespace="System.Collections.Generic" %>
<%@ Import Namespace="System.Security.Cryptography" %>
<%@ Import Namespace="System.Text" %>
<%@ Import Namespace="System.Web" %>
<script runat="server">
    // 20261225 G22-369：口令不再硬编码，改为逐次读服务器本地文件（改文件即生效，不必回收应用池）
    static string GMPASS { get { return GmSecret("gm.pass"); } }
    static readonly string SECRET = System.Configuration.ConfigurationManager.AppSettings["DlToken"];
    const string EXE = @"D:\g22\_newshop\server\_master\updates\root\G22Launcher.exe";
    const string COOKIE = "g22dl";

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
        if (allow.Length == 0) { GmAuthLog("deny-noallow", "dlzip"); return false; }   // 20261225 G22-372：fail-closed，白名单缺失/为空/读取失败一律拒绝（原为 fail-open）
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
    }    string Token()
    {
        using (SHA256 sha = SHA256.Create())
        {
            byte[] h = sha.ComputeHash(Encoding.UTF8.GetBytes(SECRET + "|" + GMPASS));
            StringBuilder sb = new StringBuilder();
            foreach (byte b in h) sb.Append(b.ToString("x2"));
            return sb.ToString();
        }
    }
    bool Authed()
    {
        HttpCookie c = Request.Cookies[COOKIE];
        return GMPASS.Length > 0 && c != null && c.Value == Token();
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
    static uint[] crcTable;
    static uint Crc(byte[] data, int len)
    {
        if (crcTable == null)
        {
            crcTable = new uint[256];
            for (uint i = 0; i < 256; i++)
            {
                uint c = i;
                for (int k = 0; k < 8; k++) c = ((c & 1) != 0) ? (0xEDB88320u ^ (c >> 1)) : (c >> 1);
                crcTable[i] = c;
            }
        }
        uint crc = 0xFFFFFFFFu;
        for (int i = 0; i < len; i++) crc = crcTable[(crc ^ data[i]) & 0xFF] ^ (crc >> 8);
        return crc ^ 0xFFFFFFFFu;
    }

    class ZipOut
    {
        public MemoryStream Ms = new MemoryStream();
        List<string> names = new List<string>();
        List<long> offs = new List<long>();
        List<uint> crcs = new List<uint>();
        List<long> sizes = new List<long>();

        public void Add(string name, byte[] data)
        {
            byte[] nb = Encoding.UTF8.GetBytes(name);
            uint crc = Crc(data, data.Length);
            long off = Ms.Position;
            WriteU32(0x04034b50); WriteU16(20); WriteU16(0x0800); WriteU16(0);
            WriteU16(0x6000); WriteU16(0x5200);
            WriteU32(crc); WriteU32((uint)data.Length); WriteU32((uint)data.Length);
            WriteU16((ushort)nb.Length); WriteU16(0);
            Ms.Write(nb, 0, nb.Length);
            Ms.Write(data, 0, data.Length);
            names.Add(name); offs.Add(off); crcs.Add(crc); sizes.Add(data.Length);
        }

        void WriteU16(ushort v) { Ms.WriteByte((byte)(v & 0xFF)); Ms.WriteByte((byte)(v >> 8)); }
        void WriteU32(uint v) { WriteU16((ushort)(v & 0xFFFF)); WriteU16((ushort)(v >> 16)); }

        public byte[] Finish()
        {
            long cdStart = Ms.Position;
            for (int i = 0; i < names.Count; i++)
            {
                byte[] nb = Encoding.UTF8.GetBytes(names[i]);
                WriteU32(0x02014b50); WriteU16(20); WriteU16(20); WriteU16(0x0800); WriteU16(0);
                WriteU16(0x6000); WriteU16(0x5200); WriteU32(crcs[i]);
                WriteU32((uint)sizes[i]); WriteU32((uint)sizes[i]);
                WriteU16((ushort)nb.Length); WriteU16(0); WriteU16(0);
                WriteU16(0); WriteU16(0); WriteU32(0);
                WriteU32((uint)offs[i]);
                Ms.Write(nb, 0, nb.Length);
            }
            long cdEnd = Ms.Position;
            WriteU32(0x06054b50); WriteU16(0); WriteU16(0);
            WriteU16((ushort)names.Count); WriteU16((ushort)names.Count);
            WriteU32((uint)(cdEnd - cdStart)); WriteU32((uint)cdStart); WriteU16(0);
            return Ms.ToArray();
        }
    }
</script>
<%
    if (!IpAllowed()) { GmAuthLog("deny-ip", "dlzip"); Response.StatusCode = 404; Response.Write("Not Found"); return; }
    string zipip = GmIpNorm(Convert.ToString(Request.UserHostAddress));
    int zipRemain = 0; string zipWhy = "";
    if (GmFailLocked(zipip, out zipRemain, out zipWhy))   // 20261225 G22-379：与 default/dl 同源锁定
    {
        GmAuthLog("login-locked:" + zipWhy, "dlzip");
        Response.StatusCode = 403; Response.Write(zipWhy.StartsWith("fail-corrupt") ? "state-file-bad" : "locked"); return;
    }
    if (!Authed())
    {
        HttpCookie zc = Request.Cookies[COOKIE];
        if (zc != null && zc.Value != null && zc.Value.Length > 0)
        {
            int zLock = 0; string zErr = "";
            GmFailRegister(zipip, out zLock, out zErr);   // 20261225 G22-379：带了错 Cookie 才算无效凭据尝试；无 Cookie 属未登录，不计数
            GmAuthLog("bad-cookie" + (zLock > 0 ? ":locked" : "") + (zErr.Length > 0 ? ":" + zErr : ""), "dlzip");
        }
        else GmAuthLog("no-cookie", "dlzip");
        Response.StatusCode = 403; Response.Write("no auth"); return;
    }
    GmFailClear(zipip);   // 20261225 G22-379：有效 Cookie 通过即清零
    string code = (Request["c"] ?? "").Trim();
    if (code.Length < 8 || code.Length > 32) { Response.StatusCode = 400; Response.Write("bad code"); return; }
    bool ok = false;
    string sql = "SELECT enabled FROM dbo.g22_dl WHERE code=@c";
    using (System.Data.SqlClient.SqlConnection c = new System.Data.SqlClient.SqlConnection(System.Configuration.ConfigurationManager.ConnectionStrings["MabiDB"].ConnectionString))
    {
        c.Open();
        System.Data.SqlClient.SqlCommand cmd = new System.Data.SqlClient.SqlCommand(sql, c);
        cmd.Parameters.AddWithValue("@c", code);
        object o = cmd.ExecuteScalar();
        ok = o != null;
    }
    if (!ok) { Response.StatusCode = 404; Response.Write("code not found"); return; }

    string serverTxt =
        "; G22 启动器（专用）\r\n" +
        "logip=rd.343499.xyz\r\nlogport=21000\r\nchatport=8002\r\n" +
        "sublocale=ServerGroup01\r\nfeatures=Regular, China\r\nver=243\r\n" +
        "logip_fallback=rd.343499.xyz\r\n" +
        "base_url=http://rd.343499.xyz:18085/dl.ashx/" + code + "\r\n" +
        "base_url_fallback=http://rd.343499.xyz:18085/dl.ashx/" + code + "\r\n" +
        "code=" + code + "\r\n";
    string readme =
        "G22 登录器（专用版）使用说明\r\n\r\n" +
        "1. 把 G22Launcher.exe 和 server.txt 一起放到 G22 客户端根目录（有 Client.exe 的那层）。\r\n" +
        "2. 双击 G22Launcher.exe。\r\n" +
        "3. 不要改 server.txt，改了会连不上更新。\r\n\r\n" +
        "如果提示更新失败，说明这台机器的授权被停用了，联系服主。\r\n";

    byte[] exe = File.ReadAllBytes(EXE);
    ZipOut z = new ZipOut();
    z.Add("G22Launcher.exe", exe);
    z.Add("server.txt", Encoding.UTF8.GetBytes(serverTxt));
    z.Add("使用说明.txt", Encoding.UTF8.GetBytes(readme));
    byte[] zip = z.Finish();

    Response.Clear();
    Response.ContentType = "application/zip";
    Response.AddHeader("Content-Disposition", "attachment; filename=G22Launcher_" + code + ".zip; filename*=UTF-8''" +
        HttpUtility.UrlEncode("G22登录器_" + code + ".zip", Encoding.UTF8));
    Response.AddHeader("Content-Length", zip.Length.ToString());
    Response.BinaryWrite(zip);
    Response.End();
%>
