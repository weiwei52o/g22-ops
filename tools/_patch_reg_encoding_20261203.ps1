$ErrorActionPreference='Stop'
# 1) Register.aspx：强制 UTF-8 输出（该文件是 LF 换行）
$rp = 'D:\g22\_newshop\server\wwwroot\web\Register\Register.aspx'
$encBom = New-Object System.Text.UTF8Encoding($true)
$txt = [System.IO.File]::ReadAllText($rp, [System.Text.Encoding]::UTF8)
$anchor = "    protected void Page_Load(object sender, EventArgs e)`n    {`n"
if(-not $txt.Contains($anchor)){ throw 'aspx anchor not found' }
$new = "    protected void Page_Load(object sender, EventArgs e)`n    {`n        // 站点 web.config 是 gb2312，这里强制 UTF-8，否则启动器按 UTF-8 解码会乱码误判「注册被拒」`n        Response.ContentEncoding = Encoding.UTF8;`n        Response.Charset = ""utf-8"";`n"
$txt = $txt.Replace($anchor, $new)
[System.IO.File]::WriteAllText($rp, $txt, $encBom)
$b=[System.IO.File]::ReadAllBytes($rp); Write-Output ('aspx BOM:' + ($b[0] -eq 0xEF) + ' size:' + $b.Length)

# 2) 启动器：注册响应编码兜底
$mp = 'D:\g22\_launcher_src6\G20Launcher\MainForm.cs'
$enc = New-Object System.Text.UTF8Encoding($false)
$t = [System.IO.File]::ReadAllText($mp)
$old = 'string @string = Encoding.UTF8.GetString(bytes);'
$add = @'
string @string = Encoding.UTF8.GetString(bytes);
										if (@string.IndexOf("注册成功") < 0 && @string.IndexOf("用户名已存在") < 0)
										{
											try
											{
												string gbkText = Encoding.GetEncoding(936).GetString(bytes);
												if (gbkText.IndexOf("注册成功") >= 0 || gbkText.IndexOf("用户名已存在") >= 0)
												{
													@string = gbkText;
												}
											}
											catch
											{
											}
										}
'@
$cnt = ([regex]::Matches($t,[regex]::Escape($old))).Count
if($cnt -ne 1){ throw "mainform anchor count $cnt" }
$t = $t.Replace($old, $add)
[System.IO.File]::WriteAllText($mp, $t, $enc)
Write-Output 'MainForm 已加编码兜底'
