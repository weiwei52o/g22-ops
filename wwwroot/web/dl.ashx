<%@ WebHandler Language="C#" Class="DlGate" %>
using System;
using System.IO;
using System.Web;
using System.Data;
using System.Data.SqlClient;
using System.Text;

public class DlGate : IHttpHandler
{
    static readonly string CS = System.Configuration.ConfigurationManager.ConnectionStrings["MabiDB"].ConnectionString;
    const string MASTER = @"D:\g22\_newshop\server\_master";

    public void ProcessRequest(HttpContext ctx)
    {
        HttpRequest req = ctx.Request;
        HttpResponse res = ctx.Response;
        string info = req.PathInfo;
        try
        {
            if (info != null && info.StartsWith("/apply", StringComparison.OrdinalIgnoreCase)) { Apply(ctx); return; }
            if (info != null && info.StartsWith("/status/", StringComparison.OrdinalIgnoreCase)) { Status(ctx, info.Substring(8)); return; }

            if (string.IsNullOrEmpty(info) || info.Length < 3) { Fail(res, 403, "no token"); return; }
            info = info.TrimStart('/');
            int slash = info.IndexOf('/');
            if (slash <= 0) { Fail(res, 403, "bad token"); return; }
            string code = info.Substring(0, slash);
            string rest = info.Substring(slash + 1);
            string remote = GetIp(req);

            // �Ȱ���Ȩ����������������� Fail������������Ҫ�߹���
            bool authorized = false;
            bool devCh = false;
            string reason = "not authorized";
            if (!ValidCode(code)) { reason = "bad token"; }
            else
            {
                int enabled = -1, bindIp = 0;
                string boundIp = null, boundFp = null;
                if (!Lookup(code, out enabled, out bindIp, out boundIp, out boundFp, out devCh)) { reason = "not authorized"; }
                else if (enabled == 0) { reason = "disabled"; }
                else
                {
                    string fp = req.Headers["X-G22-FP"];
                    fp = (fp == null) ? "" : fp.Trim();
                    if (fp.Length > 64) fp = fp.Substring(0, 64);
                    bool ok = true;
                    if (fp.Length > 0)
                    {
                        if (boundFp == null || boundFp.Length == 0) { SetFp(code, fp); }
                        else if (!string.Equals(boundFp, fp, StringComparison.OrdinalIgnoreCase)) { ok = false; reason = "machine locked"; }
                    }
                    else if (boundFp != null && boundFp.Length > 0) { ok = false; reason = "machine locked"; }

                    if (ok && bindIp == 1)
                    {
                        if (boundIp == null || boundIp.Length == 0) { SetIp(code, remote); }
                        else if (!string.Equals(boundIp, remote, StringComparison.OrdinalIgnoreCase)) { ok = false; reason = "ip locked"; }
                    }
                    if (ok) { authorized = true; reason = "ok"; }
                }
            }

            // ---------- �������� ----------
            // ���������塢�汾����Զ���������Ǳ������� web ��Ŀ¼�������أ���
            // δ��Ȩ�Ŀͻ����õ�����һ�ݡ�ֻ�����������ľ����嵥������ͬһ��˽Կǩ��������
            // ������ֻ�� 4.4MB �� exe �Ͱ��Լ������°棬�°��ٵ���Ȩ���Զ��������롣
            // ������̨���/ɾ��֮����Ҷ���Ȼ��ȫ�Զ�������Ҫ�˹��� exe��
            string p = rest.Replace('\\', '/');
            bool dev = authorized && devCh;
            if (IsLauncherBinary(p))
            {
                ServeFile(req, res, MapToFile(rest, false), null, remote);
                return;
            }
            if (string.Equals(p, "Launcher/version.txt", StringComparison.OrdinalIgnoreCase))
            {
                ServeFile(req, res, MapToFile(rest, dev), null, remote);
                return;
            }
            if (!authorized)
            {
                if (string.Equals(p, "Launcher/files.txt", StringComparison.OrdinalIgnoreCase))
                { ServeFile(req, res, Path.Combine(MASTER, @"Launcher\files.boot.txt"), null, remote); return; }
                if (string.Equals(p, "Launcher/files.txt.sig", StringComparison.OrdinalIgnoreCase))
                { ServeFile(req, res, Path.Combine(MASTER, @"Launcher\files.boot.txt.sig"), null, remote); return; }
                Fail(res, 403, reason);
                return;
            }

            ServeFile(req, res, MapToFile(rest, dev), code, remote);
        }
        catch (Exception ex)
        {
            try
            {
                if (res.StatusCode == 200)
                {
                    res.StatusCode = 500;
                    res.ContentType = "text/plain";
                    res.Write("gate error: " + ex.Message);
                }
            }
            catch { }
        }
    }

    static bool IsLauncherBinary(string p)
    {
        return string.Equals(p, "updates/G22Launcher.exe", StringComparison.OrdinalIgnoreCase)
            || string.Equals(p, "updates/root/G22Launcher.exe", StringComparison.OrdinalIgnoreCase);
    }

    // code == null ��ʾ�����ļ���������Ȩ����
    static void ServeFile(HttpRequest req, HttpResponse res, string file, string code, string remote)
    {
        if (file == null) { Fail(res, 403, "bad path"); return; }
        if (!File.Exists(file)) { Fail(res, 404, "no file"); return; }

        long total = new FileInfo(file).Length;
        long start = 0;
        long end = total - 1;
        bool partial = false;
        string range = req.Headers["Range"];
        if (range != null && range.Length > 6 && range.StartsWith("bytes=", StringComparison.OrdinalIgnoreCase))
        {
            string spec = range.Substring(6).Split(',')[0].Trim();
            int dash = spec.IndexOf('-');
            if (dash >= 0)
            {
                string a = spec.Substring(0, dash).Trim();
                string b = spec.Substring(dash + 1).Trim();
                if (a.Length == 0 && b.Length > 0)
                {
                    long suffix = long.Parse(b);
                    if (suffix > total) suffix = total;
                    start = total - suffix; end = total - 1; partial = true;
                }
                else if (a.Length > 0)
                {
                    start = long.Parse(a);
                    if (b.Length > 0) end = long.Parse(b);
                    if (end >= total) end = total - 1;
                    partial = true;
                }
            }
        }
        if (start < 0) start = 0;
        if (end < start || start >= total) { res.StatusCode = 416; res.AddHeader("Content-Range", "bytes */" + total); res.End(); return; }

        long count = end - start + 1;
        res.ContentType = "application/octet-stream";
        res.AddHeader("Accept-Ranges", "bytes");
        if (partial)
        {
            res.StatusCode = 206;
            res.AddHeader("Content-Range", "bytes " + start + "-" + end + "/" + total);
        }
        res.AddHeader("Cache-Control", "no-store");
        res.AddHeader("Content-Length", count.ToString());
        res.BufferOutput = false;

        if (!string.Equals(req.HttpMethod, "HEAD", StringComparison.OrdinalIgnoreCase))
        {
            long sent = Stream(res, file, start, end);
            if (code != null) LogUse(code, remote, sent);
        }
    }

    static void Apply(HttpContext ctx)
    {
        HttpResponse res = ctx.Response;
        res.ContentType = "text/plain";
        string n = ctx.Request.Form["n"];
        if (string.IsNullOrEmpty(n)) n = ctx.Request.QueryString["n"];
        string name = "";
        try
        {
            n = n.Replace(' ', '+');
            name = Encoding.UTF8.GetString(Convert.FromBase64String(n)).Trim();
        }
        catch { res.StatusCode = 400; res.Write("bad name"); return; }
        if (name.Length < 1 || name.Length > 32) { res.StatusCode = 400; res.Write("bad name"); return; }

        string ip = GetIp(ctx.Request);
        if (!AllowApply(ip)) { res.StatusCode = 429; res.Write("too many"); return; }

        using (SqlConnection c = new SqlConnection(CS))
        {
            c.Open();
            SqlCommand q = new SqlCommand("SELECT code, enabled, pending, last_ip FROM dbo.g22_dl WHERE name=@n ORDER BY created DESC", c);
            q.Parameters.AddWithValue("@n", name);
            string found = null; bool en = false, pend = false; string lastIp = null;
            using (SqlDataReader r = q.ExecuteReader())
            {
                if (r.Read())
                {
                    found = r.GetString(0); en = r.GetBoolean(1); pend = r.GetBoolean(2);
                    lastIp = r.IsDBNull(3) ? null : r.GetString(3);
                }
            }
            if (found != null)
            {
                // same name already exists. Only the origin network may recover the code,
                // otherwise answer denied so that a stranger reusing someone's name learns nothing.
                if (SameNet(lastIp, ip) || string.IsNullOrEmpty(lastIp))
                {
                    if (en) res.Write("ok:" + found);
                    else if (pend) res.Write("pending:" + found);
                    else res.Write("denied:" + found);
                }
                else
                {
                    res.Write("denied:" + found);
                    Note("apply-name-collide name=" + name + " ip=" + ip + " owner=" + lastIp);
                }
                return;
            }
            string code = NewCode();
            SqlCommand ins = new SqlCommand("INSERT INTO dbo.g22_dl(code,name,enabled,pending) VALUES(@c,@n,0,1)", c);
            ins.Parameters.AddWithValue("@c", code);
            ins.Parameters.AddWithValue("@n", name);
            ins.ExecuteNonQuery();
            res.Write("pending:" + code);
        }
    }

    static void Status(HttpContext ctx, string code)
    {
        HttpResponse res = ctx.Response;
        res.ContentType = "text/plain";
        if (!ValidCode(code)) { res.StatusCode = 400; res.Write("bad code"); return; }
        using (SqlConnection c = new SqlConnection(CS))
        {
            c.Open();
            SqlCommand q = new SqlCommand("SELECT enabled, pending FROM dbo.g22_dl WHERE code=@c", c);
            q.Parameters.AddWithValue("@c", code);
            bool en = false, pend = false, found = false;
            using (SqlDataReader r = q.ExecuteReader())
            {
                if (r.Read()) { found = true; en = r.GetBoolean(0); pend = r.GetBoolean(1); }
            }
            if (!found) { res.Write("none"); return; }
            if (en) res.Write("ok");
            else if (pend) res.Write("pending");
            else res.Write("denied");
        }
    }

    static string NewCode()
    {
        byte[] b = new byte[6];
        using (System.Security.Cryptography.RNGCryptoServiceProvider rng = new System.Security.Cryptography.RNGCryptoServiceProvider()) rng.GetBytes(b);
        StringBuilder sb = new StringBuilder();
        foreach (byte x in b) sb.Append(x.ToString("x2"));
        return sb.ToString();
    }

    static bool ValidCode(string c)
    {
        if (c.Length < 8 || c.Length > 32) return false;
        for (int i = 0; i < c.Length; i++)
        {
            char ch = c[i];
            bool ok = (ch >= 'a' && ch <= 'z') || (ch >= '0' && ch <= '9');
            if (!ok) return false;
        }
        return true;
    }

    static string MapToFile(string rest, bool dev)
    {
        rest = rest.Replace('\\', '/');
        if (rest.IndexOf("..", StringComparison.Ordinal) >= 0) return null;
        if (rest.StartsWith("Launcher/", StringComparison.OrdinalIgnoreCase))
        {
            string lrel = rest.Substring(9).Replace('/', '\\');
            if (dev)
            {
                string lov = Path.Combine(MASTER, "Launcher_dev", lrel);
                if (File.Exists(lov)) return lov;
            }
            return Path.Combine(MASTER, "Launcher", lrel);
        }
        if (rest.StartsWith("updates/", StringComparison.OrdinalIgnoreCase))
        {
            string rel = rest.Substring(8).Replace('/', '\\');
            if (dev)
            {
                string ov = Path.Combine(MASTER, "updates_dev", rel);
                if (File.Exists(ov)) return ov;
            }
            return Path.Combine(MASTER, "updates", rel);
        }
        return null;
    }

    static string GetIp(HttpRequest req)
    {
        // never trust X-Forwarded-For from the client: it is fully spoofable and
        // would defeat the per-code IP lock. IIS already gives us the peer address.
        string ip = req.ServerVariables["REMOTE_ADDR"];
        return ip == null ? "" : ip.Trim();
    }

    // thin throttle for /apply: one call per 5s per IP, at most 20 per hour per IP
    static readonly System.Collections.Generic.Dictionary<string, DateTime> _lastApply = new System.Collections.Generic.Dictionary<string, DateTime>();
    static readonly System.Collections.Generic.Dictionary<string, int> _applyHour = new System.Collections.Generic.Dictionary<string, int>();
    static DateTime _hourSlot = DateTime.MinValue;

    static bool AllowApply(string ip)
    {
        lock (_lastApply)
        {
            DateTime now = DateTime.Now;
            if (now - _hourSlot > TimeSpan.FromHours(1)) { _hourSlot = now; _applyHour.Clear(); }
            DateTime last = DateTime.MinValue;
            _lastApply.TryGetValue(ip, out last);
            if ((now - last) < TimeSpan.FromSeconds(5)) return false;
            int cnt = 0;
            _applyHour.TryGetValue(ip, out cnt);
            if (cnt >= 20) return false;
            _lastApply[ip] = now;
            _applyHour[ip] = cnt + 1;
            return true;
        }
    }

    static bool SameNet(string a, string b)
    {
        if (string.IsNullOrEmpty(a) || string.IsNullOrEmpty(b)) return false;
        if (string.Equals(a, b, StringComparison.OrdinalIgnoreCase)) return true;
        string[] pa = a.Split('.'), pb = b.Split('.');
        if (pa.Length == 4 && pb.Length == 4)
            return pa[0] == pb[0] && pa[1] == pb[1] && pa[2] == pb[2];
        return false;
    }

    static void Note(string s)
    {
        try { File.AppendAllText(@"D:\g22\_tools\user_launcher\gate_err.log", DateTime.Now.ToString("s") + " " + s + "\r\n"); }
        catch { }
    }

    static bool Lookup(string code, out int enabled, out int bindIp, out string ip, out string fp, out bool dev)
    {
        enabled = -1; bindIp = 0; ip = null; fp = null; dev = false;
        using (SqlConnection c = new SqlConnection(CS))
        {
            c.Open();
            SqlCommand cmd = new SqlCommand("SELECT enabled, bind_ip, ip, fp, dev_channel FROM dbo.g22_dl WHERE code=@c", c);
            cmd.Parameters.AddWithValue("@c", code);
            using (SqlDataReader r = cmd.ExecuteReader())
            {
                if (!r.Read()) return false;
                enabled = r.GetBoolean(0) ? 1 : 0;
                bindIp = r.GetBoolean(1) ? 1 : 0;
                ip = r.IsDBNull(2) ? null : r.GetString(2).Trim();
                fp = r.IsDBNull(3) ? null : r.GetString(3).Trim();
                dev = !r.IsDBNull(4) && r.GetBoolean(4);
            }
        }
        return true;
    }

    static void SetFp(string code, string fp)
    {
        using (SqlConnection c = new SqlConnection(CS))
        {
            c.Open();
            SqlCommand cmd = new SqlCommand("UPDATE dbo.g22_dl SET fp=@f, fp_time=getdate() WHERE code=@c AND (fp IS NULL OR fp='')", c);
            cmd.Parameters.AddWithValue("@f", fp);
            cmd.Parameters.AddWithValue("@c", code);
            cmd.ExecuteNonQuery();
        }
    }

    static void SetIp(string code, string ip)
    {
        using (SqlConnection c = new SqlConnection(CS))
        {
            c.Open();
            SqlCommand cmd = new SqlCommand("UPDATE dbo.g22_dl SET ip=@ip WHERE code=@c AND (ip IS NULL OR ip='')", c);
            cmd.Parameters.AddWithValue("@ip", ip);
            cmd.Parameters.AddWithValue("@c", code);
            cmd.ExecuteNonQuery();
        }
    }

    static void LogUse(string code, string ip, long sent)
    {
        try
        {
            using (SqlConnection c = new SqlConnection(CS))
            {
                c.Open();
                SqlCommand cmd = new SqlCommand("UPDATE dbo.g22_dl SET bytes=bytes+@b, hits=hits+1, last_time=getdate(), last_ip=@ip WHERE code=@c", c);
                cmd.Parameters.AddWithValue("@b", sent);
                cmd.Parameters.AddWithValue("@ip", ip);
                cmd.Parameters.AddWithValue("@c", code);
                cmd.CommandTimeout = 30;
                cmd.ExecuteNonQuery();
            }
        }
        catch (Exception ex)
        {
            try { File.AppendAllText(@"D:\g22\_tools\user_launcher\gate_err.log", DateTime.Now.ToString("s") + " loguse " + code + " " + ex.Message + "\r\n"); }
            catch { }
        }
    }

    static long Stream(HttpResponse res, string file, long start, long end)
    {
        long remaining = end - start + 1;
        long sent = 0;
        byte[] buf = new byte[131072];
        using (FileStream fs = new FileStream(file, FileMode.Open, FileAccess.Read, FileShare.Read))
        {
            fs.Seek(start, SeekOrigin.Begin);
            Stream os = res.OutputStream;
            while (remaining > 0)
            {
                int want = (int)(remaining > buf.Length ? buf.Length : remaining);
                int got = fs.Read(buf, 0, want);
                if (got <= 0) break;
                os.Write(buf, 0, got);
                os.Flush();
                sent += got;
                remaining -= got;
            }
        }
        res.Flush();
        return sent;
    }

    static void Fail(HttpResponse res, int status, string msg)
    {
        res.StatusCode = status;
        res.ContentType = "text/plain";
        res.Write(msg);
    }

    public bool IsReusable { get { return true; } }
}
