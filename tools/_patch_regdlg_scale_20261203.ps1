$ErrorActionPreference='Stop'
$p = 'D:\g22\_launcher_src6\G20Launcher\MainForm.cs'
$enc = New-Object System.Text.UTF8Encoding($false)
$txt = [System.IO.File]::ReadAllText($p)

$scaleBlock = @'
			dlg.AutoScaleMode = AutoScaleMode.None;
			float dpiScale = 1f;
			try
			{
				using (Graphics gDpi = dlg.CreateGraphics())
				{
					dpiScale = gDpi.DpiX / 96f;
				}
			}
			catch
			{
				dpiScale = 1f;
			}
			if (dpiScale < 1f)
			{
				dpiScale = 1f;
			}
			if (dpiScale > 2.2f)
			{
				dpiScale = 2.2f;
			}
			Func<int, int> Sc = (int v) => (int)Math.Round((double)v * (double)dpiScale);
			Action<Control, int, int, int, int> SB = delegate(Control c, int x, int y, int w, int h)
			{
				c.SetBounds(Sc(x), Sc(y), Sc(w), Sc(h));
			};
			dlg.ClientSize = new Size(Sc(380), Sc(474));
			dlg.BackColor = backColor;
			dlg.ShowInTaskbar = false;
			dlg.KeyPreview = true;
'@

$txt2 = $txt.Replace("			dlg.ClientSize = new Size(380, 474);`r`n			dlg.BackColor = backColor;`r`n			dlg.ShowInTaskbar = false;`r`n			dlg.KeyPreview = true;`r`n", $scaleBlock + "`r`n")
if($txt2 -eq $txt){ throw 'scale block anchor not found' }

$pairs = @(
 @('panel.SetBounds(0, 0, 380, 40);','SB(panel, 0, 0, 380, 40);'),
 @('label.SetBounds(18, 0, 260, 40);','SB(label, 18, 0, 260, 40);'),
 @('xClose.SetBounds(338, 4, 34, 32);','SB(xClose, 338, 4, 34, 32);'),
 @('label2.SetBounds(0, 52, 380, 34);','SB(label2, 0, 52, 380, 34);'),
 @('label3.SetBounds(0, 86, 380, 20);','SB(label3, 0, 86, 380, 20);'),
 @('panel2.SetBounds(142, 112, 96, 1);','SB(panel2, 142, 112, 96, 1);'),
 @('label4.SetBounds(26, array3[i], 328, 18);','SB(label4, 26, array3[i], 328, 18);'),
 @('panel3.SetBounds(26, array3[i] + 22, 328, 34);','SB(panel3, 26, array3[i] + 22, 328, 34);'),
 @('textBox.SetBounds(11, 8, 304, 18);','SB(textBox, 11, 8, 304, 18);'),
 @('label5.SetBounds(26, array3[i] + 58, 328, 14);','SB(label5, 26, array3[i] + 58, 328, 14);'),
 @('label6.SetBounds(12, 9, 300, 16);','SB(label6, 12, 9, 300, 16);'),
 @('bOk.SetBounds(26, 352, 328, 40);','SB(bOk, 26, 352, 328, 40);'),
 @('label7.SetBounds(26, 404, 328, 34);','SB(label7, 26, 404, 328, 34);'),
 @('lMsg.SetBounds(26, 440, 328, 22);','SB(lMsg, 26, 440, 328, 22);')
)
foreach($pr in $pairs){
  $c = ([regex]::Matches($txt2, [regex]::Escape($pr[0]))).Count
  if($c -ne 1){ throw ("anchor count " + $c + " for " + $pr[0]) }
  $txt2 = $txt2.Replace($pr[0], $pr[1])
}
[System.IO.File]::WriteAllText($p, $txt2, $enc)
Write-Output ('已改写，文件长度 ' + $txt2.Length)
