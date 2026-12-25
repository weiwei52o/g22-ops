using System;
using System.IO;
using System.Text;
using System.Threading;
using System.Reflection;
using System.Collections.Generic;

// G22-383 测试主程序：T1–T11 为 379 原 18 项回归；T12–T20 为 D1/D2 新增边界测试。
// 同一份测试代码分别链接 v1(379 现役核心) 与 v2(383 补丁核心) 编译，用于"打补丁前失败 / 打补丁后通过"对照。
public static class TestMain
{
    static int pass = 0, fail = 0;
    static void Ok(bool c, string name) { if (c) { pass++; Console.WriteLine("PASS  " + name); } else { fail++; Console.WriteLine("FAIL  " + name); } }
    static string DirGn() { return Path.Combine(GuardHost.GmDir(), "_gmfail"); }
    static string StatePath() { return Path.Combine(DirGn(), "state.tsv"); }
    static void Reset()
    {
        ResetGate();
        if (File.Exists(StatePath())) { File.SetAttributes(StatePath(), FileAttributes.Normal); File.Delete(StatePath()); }
        if (!Directory.Exists(DirGn())) Directory.CreateDirectory(DirGn());
        foreach (string t in Directory.GetFiles(DirGn(), "*.tmp")) { try { File.Delete(t); } catch (Exception) { } }
        foreach (string t in Directory.GetFiles(DirGn(), ".g22wtest.*")) { try { File.Delete(t); } catch (Exception) { } }
    }
    static string[] Lines() { return File.Exists(StatePath()) ? File.ReadAllText(StatePath(), new UTF8Encoding(false)).Replace("\r", "").Split(new char[] { '\n' }, StringSplitOptions.RemoveEmptyEntries) : new string[0]; }
    static long Until(string ip) { foreach (string l in Lines()) { string[] f = l.Split('\t'); if (f[0] == ip) return long.Parse(f[3]); } return 0; }
    static int Fails(string ip) { foreach (string l in Lines()) { string[] f = l.Split('\t'); if (f[0] == ip) return int.Parse(f[1]); } return -1; }
    static int Locks(string ip) { foreach (string l in Lines()) { string[] f = l.Split('\t'); if (f[0] == ip) return int.Parse(f[2]); } return -1; }
    static bool Has(string ip) { return Fails(ip) >= 0; }
    static void Expire(string ip)
    {
        string[] ls = Lines(); List<string> outp = new List<string>();
        foreach (string l in ls) { string[] f = l.Split('\t'); if (f[0] == ip) { f[3] = "0"; } outp.Add(string.Join("\t", f)); }
        File.WriteAllText(StatePath(), string.Join("\n", outp.ToArray()) + (outp.Count > 0 ? "\n" : ""), new UTF8Encoding(false));
        ResetGate();
    }
    // 直接落盘种子，避免 200 次读改写拖慢
    static void Seed(int count, string prefix)
    {
        StringBuilder b = new StringBuilder();
        for (int i = 0; i < count; i++) b.Append(prefix).Append(i).Append('\t').Append(1).Append('\t').Append(0).Append('\t').Append(0).Append('\n');
        File.WriteAllText(StatePath(), b.ToString(), new UTF8Encoding(false));
        ResetGate();
    }
    // 清掉进程内 fail-closed 窗口与探测缓存（两个版本字段不同，缺失则跳过）
    static void ResetGate()
    {
        Type t = typeof(GuardHost);
        string[] longs = new string[] { "gmFailPersistBadUntil", "gmFailProbeUntil" };
        foreach (string n in longs) { FieldInfo fi = t.GetField(n, BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Static); if (fi != null) fi.SetValue(null, 0L); }
        FieldInfo fp = t.GetField("gmFailProbeOk", BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Static);
        if (fp != null) fp.SetValue(null, true);
        FieldInfo fw = t.GetField("gmFailPersistBadWhy", BindingFlags.Public | BindingFlags.NonPublic | BindingFlags.Static);
        if (fw != null) fw.SetValue(null, "");
    }

    public static int Main(string[] args)
    {
        bool aclMode = (args.Length > 0 && args[0] == "d2acl");
        if (aclMode) return AclProbe();

        string ip = "203.0.113.7";
        int sec; string err; bool lk; int rem; string why;

        Console.WriteLine("==== T1–T11：G22-379 原 18 项回归 ====");
        Reset();
        for (int i = 0; i < 4; i++) { GuardHost.GmFailRegister(ip, out sec, out err); }
        lk = GuardHost.GmFailLocked(ip, out rem, out why);
        Ok(!lk && Fails(ip) == 4, "T1 连错 4 次不锁定（计数=4）");
        GuardHost.GmFailRegister(ip, out sec, out err);
        lk = GuardHost.GmFailLocked(ip, out rem, out why);
        Ok(lk && rem > 0 && rem <= 300, "T1 第 5 次触发锁定，剩余 " + rem + " 秒");
        Ok(Fails(ip) == 0 && Locks(ip) == 1, "T1 触发后计数归零、锁定级别=1");

        int[] want = new int[] { 300, 600, 1200, 1800, 1800 };
        bool esc = true; string trace = "";
        for (int k = 0; k < want.Length; k++)
        {
            if (k > 0) { Expire(ip); for (int i = 0; i < 5; i++) { GuardHost.GmFailRegister(ip, out sec, out err); } }
            GuardHost.GmFailLocked(ip, out rem, out why);
            trace += rem + "/";
            if (Math.Abs(rem - want[k]) > 1) esc = false;
        }
        Ok(esc, "T2 退避序列 5/10/20/30/30 分钟（实测 " + trace.TrimEnd('/') + " 秒）");

        GuardHost.GmFailClear(ip);
        Ok(Fails(ip) == -1 && !GuardHost.GmFailLocked(ip, out rem, out why), "T3 认证成功清空该 IP 记录与锁定");

        Reset();
        File.WriteAllText(StatePath(), "garbage-line-without-tabs\n", new UTF8Encoding(false));
        ResetGate();
        lk = GuardHost.GmFailLocked("198.51.100.9", out rem, out why);
        Ok(lk && why.StartsWith("fail-corrupt"), "T4 状态文件损坏 => fail-closed（" + why + "）");
        Ok(!GuardHost.GmFailLocked("<LOOPBACK>", out rem, out why), "T4 损坏时本机回环仍放行（管理员恢复通道）");
        Reset();

        Reset();
        string cip = "198.51.100.77";
        int n = 12;
        Thread[] th = new Thread[n];
        for (int i = 0; i < n; i++) { th[i] = new Thread(delegate() { int s2; string e2; GuardHost.GmFailRegister(cip, out s2, out e2); }); }
        for (int i = 0; i < n; i++) th[i].Start();
        for (int i = 0; i < n; i++) th[i].Join();
        Ok(Locks(cip) == 2 && Fails(cip) == 2, "T5 12 线程并发失败无丢失（锁定级别=" + Locks(cip) + " 余数=" + Fails(cip) + "，期望 2/2）");
        string[] tmps = Directory.GetFiles(DirGn(), "*.tmp");
        Ok(tmps.Length == 0, "T5 并发后无临时文件残留（" + tmps.Length + " 个）");

        Ok(GuardHost.GmIpNorm("::ffff:<LOOPBACK>") == "<LOOPBACK>", "T6 IPv4-mapped 归一");
        Ok(GuardHost.GmIpNorm("<LOOPBACK-V6>") == "<LOOPBACK>", "T6 <LOOPBACK-V6> 归一为 <LOOPBACK>");
        Ok(GuardHost.GmIpNorm("2001:DB8<LOOPBACK-V6>%eth0") == "2001:db8<LOOPBACK-V6>", "T6 IPv6 zone-id 剥离并小写");
        Ok(GuardHost.GmIpExempt("<LOOPBACK>") && !GuardHost.GmIpExempt("<LAN-HOST-B>"), "T6 仅回环豁免");

        Reset();
        for (int i = 0; i < 10; i++) { GuardHost.GmFailRegister("<LOOPBACK>", out sec, out err); }
        Ok(!GuardHost.GmFailLocked("<LOOPBACK>", out rem, out why) && Lines().Length == 0, "T7 回环 10 次失败不计数、不落盘");

        Reset();
        for (int i = 0; i < 250; i++) { GuardHost.GmFailRegister("10.1.0." + i, out sec, out err); }
        Ok(Lines().Length <= 200, "T8 条目上限生效（实际 " + Lines().Length + " 行 ≤ 200）");

        Reset();
        GuardHost.GmFailRegister("203.0.113.200", out sec, out err);
        File.WriteAllText(StatePath(), "203.0.113.202\t0\t1\t" + (DateTime.UtcNow.AddHours(-48).Ticks) + "\n203.0.113.203\t2\t0\t0\n", new UTF8Encoding(false));
        ResetGate();
        GuardHost.GmFailRegister("203.0.113.204", out sec, out err);
        string all = File.ReadAllText(StatePath(), new UTF8Encoding(false));
        Ok(all.IndexOf("203.0.113.202") < 0 && all.IndexOf("203.0.113.203") >= 0, "T9 过期锁定记录被回收、正常计数保留");

        Reset();
        File.WriteAllText(StatePath(), "", new UTF8Encoding(false));
        ResetGate();
        Ok(!GuardHost.GmFailLocked("203.0.113.10", out rem, out why), "T10 空文件视为空状态，不误判损坏");

        Reset();
        Directory.Delete(DirGn(), true);
        Ok(GuardHost.GmFailLocked("203.0.113.11", out rem, out why) && why.StartsWith("fail-corrupt"), "T11 状态目录缺失 => fail-closed（" + why + "）");
        Directory.CreateDirectory(DirGn());
        Reset();

        Console.WriteLine("==== T12–T15：D1 条目上限 200 / 201 / 淘汰优先级 / 并发混合 ====");
        // T12：满额 200 后新增 IP 必须落盘（379 版按字典插入序 break，新 IP 会被丢）
        Reset(); Seed(200, "10.20.0.");
        Ok(Lines().Length == 200, "T12 前置：种子 200 条已落盘（" + Lines().Length + "）");
        GuardHost.GmFailRegister("198.18.0.1", out sec, out err);
        Ok(Has("198.18.0.1") && Fails("198.18.0.1") == 1, "T12 满额 200 后新增第 201 个 IP 仍被持久化（在库=" + Has("198.18.0.1") + "）");
        Ok(Lines().Length <= 200, "T12 写入后行数仍 ≤ 200（" + Lines().Length + "）");

        // T13：满额窗口内新 IP 仍能累计到锁定
        Reset(); Seed(200, "10.21.0.");
        for (int i = 0; i < 5; i++) { GuardHost.GmFailRegister("198.18.0.2", out sec, out err); }
        Ok(Locks("198.18.0.2") >= 1, "T13 满额下新 IP 连错 5 次仍触发锁定（级别=" + Locks("198.18.0.2") + " 余数=" + Fails("198.18.0.2") + "）");

        // T14：淘汰优先级——空闲记录先被淘汰，有效计数/锁定记录保留
        Reset();
        {
            StringBuilder b = new StringBuilder();
            b.Append("10.22.0.0\t0\t0\t0\n");                       // 空闲（无计数无锁定）应首先被淘汰
            for (int i = 1; i < 200; i++) b.Append("10.22.0.").Append(i).Append("\t1\t0\t0\n");
            File.WriteAllText(StatePath(), b.ToString(), new UTF8Encoding(false));
            ResetGate();
        }
        GuardHost.GmFailRegister("198.18.0.3", out sec, out err);
        Ok(!Has("10.22.0.0") && Has("198.18.0.3") && Lines().Length == 200, "T14 淘汰先丢空闲记录、保留有效计数（空闲在库=" + Has("10.22.0.0") + " 新增在库=" + Has("198.18.0.3") + " 行数=" + Lines().Length + "）");

        // T15：并发 + IPv4/IPv6 混合新增
        Reset(); Seed(190, "10.23.0.");
        string[] mix = new string[] { "192.0.2.11", "192.0.2.12", "192.0.2.13", "192.0.2.14", "192.0.2.15",
                                      "2001:db8<LOOPBACK-V6>1", "2001:db8<LOOPBACK-V6>2", "2001:db8<LOOPBACK-V6>3", "2001:db8<LOOPBACK-V6>4", "2001:db8<LOOPBACK-V6>5" };
        Thread[] t2 = new Thread[mix.Length];
        for (int i = 0; i < mix.Length; i++) { string mi = mix[i]; t2[i] = new Thread(delegate() { int s3; string e3; GuardHost.GmFailRegister(GuardHost.GmIpNorm(mi), out s3, out e3); }); }
        for (int i = 0; i < mix.Length; i++) t2[i].Start();
        for (int i = 0; i < mix.Length; i++) t2[i].Join();
        int missing = 0; foreach (string mi in mix) if (!Has(GuardHost.GmIpNorm(mi))) missing++;
        Ok(missing == 0 && Lines().Length <= 200, "T15 IPv4/IPv6 混合 10 线程并发新增无丢失（缺失=" + missing + " 行数=" + Lines().Length + "）");
        string[] tmps2 = Directory.GetFiles(DirGn(), "*.tmp");
        Ok(tmps2.Length == 0, "T15 并发后无临时文件残留（" + tmps2.Length + " 个）");

        Console.WriteLine("==== T16–T20：D2 写失败 fail-closed / 权限拒绝 / 损坏恢复 / 审计区分 ====");
        // T16：文件被他人以拒绝写方式占用 => 写盘失败必须 fail-closed
        Reset();
        GuardHost.GmFailRegister("203.0.113.30", out sec, out err);
        int s16 = 0; string e16 = "";
        using (FileStream hold = new FileStream(StatePath(), FileMode.Open, FileAccess.Read, FileShare.Read))
        {
            GuardHost.GmFailRegister("203.0.113.30", out s16, out e16);
        }
        Ok(e16.StartsWith("persist-"), "T16 文件被占用时写盘失败有审计标记（" + e16 + "）");
        Ok(s16 > 0, "T16 写失败即按锁定处理（lockSec=" + s16 + " 秒）");
        lk = GuardHost.GmFailLocked("203.0.113.30", out rem, out why);
        Ok(lk && (why.StartsWith("fail-persist") || why.StartsWith("fail-state-ro")), "T16 写失败后该来源被拒（why=" + why + " 剩 " + rem + " 秒）");
        Ok(!GuardHost.GmFailLocked("<LOOPBACK>", out rem, out why), "T16 写失败时回环仍可进（管理员恢复通道）");

        // T17：状态文件只读（权限拒绝等价场景）=> fail-closed
        Reset();
        GuardHost.GmFailRegister("203.0.113.31", out sec, out err);
        File.SetAttributes(StatePath(), FileAttributes.ReadOnly);
        int s17 = 0; string e17 = "";
        GuardHost.GmFailRegister("203.0.113.31", out s17, out e17);
        bool lk17 = GuardHost.GmFailLocked("203.0.113.32", out rem, out why);
        Ok(e17.StartsWith("persist-") && s17 > 0, "T17 只读状态文件写失败按锁定处理（" + e17 + " / " + s17 + "s）");
        Ok(lk17, "T17 只读状态文件导致其他来源同样 fail-closed（why=" + why + "）");
        File.SetAttributes(StatePath(), FileAttributes.Normal);
        Reset();

        // T18：目录权限拒绝（独立提权脚本运行；此处仅校验命令存在性，实际由 run_d2_acl.ps1 产出证据）
        Console.WriteLine("NOTE  T18 目录不可写场景由 run_d2_acl.ps1（提权 deny ACL）单独执行");

        // T19：损坏恢复 —— 修好状态文件后必须能恢复放行，不被 fail-closed 卡死
        Reset();
        File.WriteAllText(StatePath(), "broken\n", new UTF8Encoding(false));
        ResetGate();
        bool lk19 = GuardHost.GmFailLocked("203.0.113.41", out rem, out why);
        File.WriteAllText(StatePath(), "", new UTF8Encoding(false));
        ResetGate();
        bool lk19b = GuardHost.GmFailLocked("203.0.113.41", out rem, out why);
        Ok(lk19 && lk19b == false, "T19 损坏 => fail-closed，修复为空状态后立即恢复（前=" + lk19 + " 后=" + lk19b + "）");
        GuardHost.GmFailRegister("203.0.113.41", out sec, out err);
        Ok(Fails("203.0.113.41") == 1, "T19 修复后计数恢复正常（fails=" + Fails("203.0.113.41") + "）");

        // T20：审计口径区分 "corrupt:"（状态损坏）与 "persist-"（落盘失败）
        Reset();
        File.WriteAllText(StatePath(), "broken\n", new UTF8Encoding(false));
        ResetGate();
        int s20 = 0; string e20 = "";
        GuardHost.GmFailRegister("203.0.113.42", out s20, out e20);
        Ok(e20.StartsWith("corrupt:") && s20 > 0, "T20 状态损坏走 corrupt: 前缀且按锁定处理（" + e20 + " / " + s20 + "s）");
        Ok(e16.StartsWith("persist-") && e20.StartsWith("corrupt:"), "T20 两类失败在审计中可区分（persist- vs corrupt:）");
        Reset();

        Console.WriteLine("SUMMARY pass=" + pass + " fail=" + fail);
        return fail == 0 ? 0 : 1;
    }

    // 提权 ACL 场景：目录拒绝写入 => 所有非回环来源 fail-closed
    static int AclProbe()
    {
        Console.WriteLine("==== T18 目录权限拒绝（deny W）====");
        int sec; string err; int rem; string why;
        // 目录存在、state.tsv 存在但当前用户无写权限
        // 种子状态文件由提权脚本预写（本进程此刻对目录无写权限，不能自己建）
        Console.WriteLine("  种子 state.tsv 存在=" + File.Exists(StatePath()) + "  长度=" + (File.Exists(StatePath()) ? new FileInfo(StatePath()).Length.ToString() : "-"));
        ResetGate();
        int s = 0; string e = "";
        GuardHost.GmFailRegister("203.0.113.50", out s, out e);
        Ok(e.StartsWith("persist-"), "T18 目录不可写时写盘失败有审计标记（" + e + "）");
        Ok(s > 0, "T18 目录不可写时按锁定处理（lockSec=" + s + " 秒）");
        bool lk = GuardHost.GmFailLocked("203.0.113.51", out rem, out why);
        Ok(lk, "T18 目录不可写时其他来源 fail-closed（why=" + why + " 剩 " + rem + " 秒）");
        Ok(!GuardHost.GmFailLocked("<LOOPBACK>", out rem, out why), "T18 目录不可写时回环仍放行");
        Console.WriteLine("SUMMARY pass=" + pass + " fail=" + fail);
        return fail == 0 ? 0 : 1;
    }
}
