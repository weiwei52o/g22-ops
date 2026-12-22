<%@ Page Language="C#" ValidateRequest="false" %>
<%@ Import Namespace="System" %>
<%@ Import Namespace="System.IO" %>
<%@ Import Namespace="System.Collections.Generic" %>
<%@ Import Namespace="System.Security.Cryptography" %>
<%@ Import Namespace="System.Text" %>
<%@ Import Namespace="System.Web" %>
<script runat="server">
    const string GMPASS = "Wangxin2";
    static readonly string SECRET = System.Configuration.ConfigurationManager.AppSettings["DlToken"];
    const string EXE = @"D:\g22\_newshop\server\_master\updates\root\G22Launcher.exe";
    const string COOKIE = "g22dl";

    string Token()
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
        return c != null && c.Value == Token();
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
    if (!Authed()) { Response.StatusCode = 403; Response.Write("no auth"); return; }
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
