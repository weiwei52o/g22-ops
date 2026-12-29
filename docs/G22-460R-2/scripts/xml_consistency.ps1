# G22-460R-2 交叉校验库：被 check.ps1（C-22）与 regress_xml_stats.ps1 共同引用
# 规则：任意字段 / 任意方法不一致，或输入缺失 / 解析异常 / 结果缺失 / 输入哈希不符，均判不通过。
# 不以任何固定数字（如 1049）作为通过条件。
function Test-XmlStatsConsistency {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$JsonPath,
        [string]$InputPath = ''
    )
    $reasons = [System.Collections.Generic.List[string]]::new()
    $res = [pscustomobject]@{
        Ok      = $false
        Reasons = $reasons
        M3      = $null
        M4      = $null
        ShaOk   = $false
    }

    if (-not (Test-Path -LiteralPath $JsonPath)) { $reasons.Add("统计结果文件缺失: $JsonPath"); return $res }
    $raw = Get-Content -LiteralPath $JsonPath -Raw -Encoding UTF8
    try { $obj = $raw | ConvertFrom-Json } catch { $reasons.Add("统计结果 JSON 解析异常: $($_.Exception.Message)"); return $res }
    if ($null -eq $obj) { $reasons.Add('统计结果 JSON 为空'); return $res }

    $m3 = $null; $m4 = $null
    if ($null -ne $obj.methods -and $null -ne $obj.methods.M3) { $m3 = $obj.methods.M3 }
    if ($null -ne $obj.methods -and $null -ne $obj.methods.M4) { $m4 = $obj.methods.M4 }
    $res.M3 = $m3; $res.M4 = $m4
    if ($null -eq $m3) { $reasons.Add('缺少方法3(M3)统计结果') }
    if ($null -eq $m4) { $reasons.Add('缺少方法4(M4)统计结果') }
    if ($null -eq $m3 -or $null -eq $m4) { return $res }

    foreach ($p in 'nodes', 'nodes_with_xml', 'onuse_client', 'onuse') {
        if ($null -eq $m3.$p) { $reasons.Add("方法3 结果缺失字段: $p") }
        if ($null -eq $m4.$p) { $reasons.Add("方法4 结果缺失字段: $p") }
    }
    if ($reasons.Count -gt 0) { return $res }

    # 输入哈希（防止拿别的文件或旧结果冒充）
    if ($InputPath) {
        if (-not (Test-Path -LiteralPath $InputPath)) {
            $reasons.Add("输入文件缺失: $InputPath")
        } elseif ([string]::IsNullOrWhiteSpace($obj.sha256)) {
            $reasons.Add('统计结果未记录输入 SHA256')
        } else {
            $now = (Get-FileHash -LiteralPath $InputPath -Algorithm SHA256).Hash
            if ($now -ne $obj.sha256) {
                $reasons.Add("输入 SHA256 不符: JSON=$($obj.sha256) 实际=$now")
            } else { $res.ShaOk = $true }
        }
    }

    # 四个维度逐项对照（两方法互相校验，不看具体数值等于多少）
    if ($m3.nodes -ne $m4.nodes) { $reasons.Add("节点数不一致: M3=$($m3.nodes) M4=$($m4.nodes)") }
    if ($m3.nodes_with_xml -ne $m4.nodes_with_xml) { $reasons.Add("含XML属性节点数不一致: M3=$($m3.nodes_with_xml) M4=$($m4.nodes_with_xml)") }
    if ($m3.onuse_client -ne $m4.onuse_client) { $reasons.Add("onuse_client 不一致: M3=$($m3.onuse_client) M4=$($m4.onuse_client)") }
    if ($m3.onuse -ne $m4.onuse) { $reasons.Add("onuse 不一致: M3=$($m3.onuse) M4=$($m4.onuse)") }

    $res.Ok = ($reasons.Count -eq 0)
    return $res
}
