using System;
using System.IO;
using System.Text;

// G22-374 离线白名单语义测试：AllowClean + IpAllowed 的匹配段与 v3 候选包 default.aspx 逐字等价
// （AllowClean 原样拷贝；IpAllowed 只把“取文件内容/取客户端 IP”换成传参，其余逻辑不变）
class AllowTest
{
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

    static string IpMatch(string allowRaw, string ip)
    {
        string allow = AllowClean(allowRaw);
        if (allow.Length == 0) return "REJECT(deny-noallow, fail-closed)";
        ip = (ip ?? "").Trim();
        if (ip == "::1") ip = "127.0.0.1";
        if (ip.StartsWith("::ffff:", StringComparison.OrdinalIgnoreCase)) ip = ip.Substring(7);
        foreach (string s in allow.Split(','))
        {
            string t = s.Trim();
            if (t.Length == 0) continue;
            if (t.EndsWith("*")) { if (ip.StartsWith(t.Substring(0, t.Length - 1), StringComparison.OrdinalIgnoreCase)) return "ALLOW(wildcard " + t + ")"; }
            else if (string.Equals(ip, t, StringComparison.OrdinalIgnoreCase)) return "ALLOW(exact " + t + ")";
        }
        return "REJECT(no-match)";
    }

    static void Case(string name, string content, string ip)
    {
        string clean = AllowClean(content);
        Console.WriteLine("[{0}] ip={1}  clean=[{2}]  => {3}", name, ip, clean, IpMatch(content, ip));
    }

    static void Main(string[] args)
    {
        string mode = args.Length > 0 ? args[0] : "real";
        string real = "";
        if (args.Length > 1) { try { real = File.ReadAllText(args[1], Encoding.UTF8).Trim(); } catch (Exception e) { Console.WriteLine("read real allow failed: " + e.Message); } }

        Console.WriteLine("=== G22-374 离线白名单语义矩阵（AllowClean 与 v3 逐字一致）===");
        Console.WriteLine();
        if (mode == "real" || mode == "all")
        {
            Console.WriteLine("-- 场景 A：真实 gm.allow.txt（{0} 字符）--", real.Length);
            foreach (string ip in new[] { "127.0.0.1", "::1", "::ffff:127.0.0.1", "192.168.1.50", "<LAN-HOST>", "8.8.8.8", "10.0.0.1" })
                Case("real", real, ip);
            Console.WriteLine();
        }
        if (mode == "edge" || mode == "all")
        {
            Console.WriteLine("-- 场景 B：白名单文件缺失/读取失败（GmSecret 返回空串）--");
            foreach (string ip in new[] { "127.0.0.1", "::1", "192.168.1.50", "8.8.8.8" }) Case("missing", "", ip);
            Console.WriteLine();
            Console.WriteLine("-- 场景 C：空文件 / 只有空白 --");
            foreach (string ip in new[] { "127.0.0.1", "192.168.1.50" }) { Case("empty", "", ip); Case("blank", "  \r\n\t\r\n", ip); }
            Console.WriteLine();
            Console.WriteLine("-- 场景 D：全部是注释行 --");
            string allc = "# 只允许内网\r\n# 127.0.0.1,::1,192.168.1.*\r\n#\r\n";
            foreach (string ip in new[] { "127.0.0.1", "192.168.1.50", "8.8.8.8" }) Case("allcomment", allc, ip);
            Console.WriteLine();
            Console.WriteLine("-- 场景 E：只有 8.8.8.8（必须拒绝内网）--");
            foreach (string ip in new[] { "8.8.8.8", "127.0.0.1", "192.168.1.50" }) Case("only-public", "8.8.8.8\r\n", ip);
            Console.WriteLine();
        }
        if (mode == "match-old" || mode == "all")
        {
            Console.WriteLine("-- 场景 F：对照 G22-373 的旧解析（整串按逗号切，无 AllowClean）--");
            string old = real;
            string clean = null;
            foreach (string ip in new[] { "127.0.0.1" })
            {
                bool hit = false; string first = null;
                foreach (string s in old.Split(',')) { string t = s.Trim(); if (t.Length == 0) continue; if (first == null) first = t; if (string.Equals(ip, t, StringComparison.OrdinalIgnoreCase)) hit = true; }
                Console.WriteLine("  [old] ip={0} 首个token长度={1} 命中={2}", ip, first == null ? 0 : first.Length, hit);
            }
        }
    }
}
