# G22-383 生成锁定核心 v2（D1/D2 最小补丁）：只改 GmFailWrite / GmFailRegister / 新增可写性与 gating 辅助
$ErrorActionPreference = 'Stop'
$Out = '<DEPLOY-ROOT>\G22-383'
$src = Join-Path $Out 'src\guard_block_382.txt'
$dst = Join-Path $Out 'src\guard_block_v2.txt'
$ev  = Join-Path $Out 'EVIDENCE'
$rows = New-Object System.Collections.Generic.List[string]
$fail = 0
function Chk($ok, $msg) { $script:rows.Add(('  ' + $(if ($ok) { 'PASS' } else { 'FAIL' }) + '  ' + $msg)); if (-not $ok) { $script:fail++ } }

$t = [IO.File]::ReadAllText($src, [Text.Encoding]::UTF8).Replace("`r`n", "`n")
$origLen = $t.Length
function Rep([string]$text, [string]$old, [string]$new, [string]$what) {
  $n = ([regex]::Matches($text, [regex]::Escape($old))).Count
  Chk ($n -eq 1) "锚点命中 1 次：$what（实际 $n）"
  if ($n -ne 1) { return $text }
  return $text.Replace($old, $new)
}

# ---------- D2：常量与进程内状态 ----------
$e1old = @'
    const int GMFAIL_STALE_HOURS = 24;
'@ -replace "`r`n", "`n"
$e1new = @'
    const int GMFAIL_STALE_HOURS = 24;
    // 20261225 G22-383（D2）：状态无法可靠写盘时的临时拒绝窗口 + 可写性探测缓存，避免保护静默降级
    const int GMFAIL_PERSIST_MIN = 5;
    static long gmFailPersistBadUntil = 0;
    static string gmFailPersistBadWhy = "";
    static long gmFailProbeUntil = 0;
    static bool gmFailProbeOk = true;
'@ -replace "`r`n", "`n"
$t = Rep $t $e1old $e1new 'D2-1 常量与静态字段'

# ---------- D1：GmFailWrite 整体替换 ----------
$e2old = @'
    // 写：成功返回空串；失败返回错误标记（调用方写入审计，不静默）
    static string GmFailWrite(System.Collections.Generic.Dictionary<string, GmFailRec> map)
    {
        string p = GmFailPath();
        long stale = DateTime.UtcNow.AddHours(-GMFAIL_STALE_HOURS).Ticks;
        System.Text.StringBuilder b = new System.Text.StringBuilder();
        int n = 0;
        foreach (System.Collections.Generic.KeyValuePair<string, GmFailRec> kv in map)
        {
            GmFailRec r = kv.Value;
            if (r.Fails == 0 && r.Until > 0 && r.Until < stale) continue;   // 过期记录顺手回收
            if (n >= GMFAIL_MAX_ENTRIES) break;
            b.Append(kv.Key).Append('\t').Append(r.Fails).Append('\t').Append(r.LockCount).Append('\t').Append(r.Until).Append('\n');
            n++;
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
'@ -replace "`r`n", "`n"
$e2new = @'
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
'@ -replace "`r`n", "`n"
$t = Rep $t $e2old $e2new 'D1-1 GmFailWrite 重写（排序淘汰 + keepKey）'

# ---------- D2：GmFailLocked 入口 gate + 可写性探测 ----------
$e3old = @'
        remainSec = 0; why = "";
        if (GmIpExempt(nip)) return false;
'@ -replace "`r`n", "`n"
$e3new = @'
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
'@ -replace "`r`n", "`n"
$t = Rep $t $e3old $e3new 'D2-2 GmFailLocked 加写入失败 gate'

$e4old = @'
            if (!GmFailRead(map, out err)) { why = "fail-corrupt:" + err; remainSec = GMFAIL_MAX_MIN * 60; return true; }
'@ -replace "`r`n", "`n"
$e4new = @'
            if (!GmFailRead(map, out err)) { why = "fail-corrupt:" + err; remainSec = GMFAIL_MAX_MIN * 60; return true; }
            if (!GmFailWritable()) { why = "fail-state-ro:" + gmFailPersistBadWhy; remainSec = GMFAIL_MAX_MIN * 60; return true; }
'@ -replace "`r`n", "`n"
$t = Rep $t $e4old $e4new 'D2-3 读后加可写性探测（跨回收仍有效）'

# ---------- D2：GmFailRegister 写失败即 fail-closed ----------
$e5old = @'
            err = GmFailWrite(map);
            if (err.Length > 0) { err = "persist-" + err; }
'@ -replace "`r`n", "`n"
$e5new = @'
            err = GmFailWrite(map, nip);
            if (err.Length > 0)
            {
                // 20261225 G22-383（D2）：状态无法可靠保存 => 本次及随后 5 分钟按锁定处理（fail-closed），并留审计标记
                err = "persist-" + err;
                GmFailMarkPersistBad(err);
                if (lockSec < GMFAIL_PERSIST_MIN * 60) lockSec = GMFAIL_PERSIST_MIN * 60;
            }
'@ -replace "`r`n", "`n"
$t = Rep $t $e5old $e5new 'D2-4 GmFailRegister 写失败 fail-closed'

# ---------- 调用点：GmFailClear ----------
$e6old = @'
            if (map.Remove(nip)) GmFailWrite(map);
'@ -replace "`r`n", "`n"
$e6new = @'
            if (map.Remove(nip)) GmFailWrite(map, "");
'@ -replace "`r`n", "`n"
$t = Rep $t $e6old $e6new 'D2-5 调用点 GmFailClear'

# ---------- 新增辅助函数（追加到文件末） ----------
$helpers = @'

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
'@ -replace "`r`n", "`n"
$t = $t.TrimEnd("`n") + "`n" + $helpers + "`n"
Chk ($t -notmatch "`r") 'v2 核心为纯 LF'
Chk ($t.Contains('GMFAIL_PERSIST_MIN') -and $t.Contains('GmFailWritable') -and $t.Contains('keepKey')) 'v2 关键标识齐全'
Chk (([regex]::Matches($t, 'GmFailWrite\(map, nip\)')).Count -eq 1) 'GmFailRegister 调用更新唯一'
Chk (([regex]::Matches($t, 'GmFailWrite\(map, ""\)')).Count -eq 1) 'GmFailClear 调用更新唯一'
[IO.File]::WriteAllText($dst, $t, (New-Object Text.UTF8Encoding($false)))

$rows.Add("G22-383 核心 v2 生成完成  FAIL=$fail  时间=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
$rows.Add("  382 核心: $origLen 字符  ->  v2 核心: $($t.Length) 字符（+$($t.Length - $origLen)）")
$rows.Add("  382 哈希: $((Get-FileHash -LiteralPath $src -Algorithm SHA256).Hash)")
$rows.Add("  v2  哈希: $((Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash)")
$txt = $rows -join "`r`n"
$txt | Set-Content -LiteralPath (Join-Path $ev '00-core-v2.txt') -Encoding utf8
$txt
exit $(if ($fail -gt 0) { 1 } else { 0 })
