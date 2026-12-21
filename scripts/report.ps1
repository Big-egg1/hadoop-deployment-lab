#Requires -Version 7.4
$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot/.."
$body=(ConvertFrom-Markdown -Path report/技术报告.md).Html
$body=[regex]::Replace($body,'<p><img src="(\.\./(?:tutorial/)?evidence/[a-zA-Z0-9/-]+\.png)" alt="([^"]+)" /></p>',{
    param($m)
    $src=$m.Groups[1].Value
    $alt=$m.Groups[2].Value
    $raw=[Convert]::ToBase64String([IO.File]::ReadAllBytes((Resolve-Path "report/$src").Path))
    "<figure><img src='data:image/png;base64,$raw' alt='$alt'><figcaption>$alt</figcaption></figure>"
})
$nav=[regex]::Matches($body,'<h2 id="([^"]+)">([^<]+)</h2>') | ForEach-Object { "<a href='#$($_.Groups[1].Value)'>$($_.Groups[2].Value)</a>" }
@"
<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Hadoop 集群搭建与运维实践</title>
<style>
*{box-sizing:border-box}html{scroll-behavior:smooth}body{margin:0;background:#f4f7f8;color:#182f42;font:16px/1.85 "Microsoft YaHei",sans-serif}
main{max-width:1160px;background:white;margin:0 auto;padding:4% 6%;border-top:8px solid #147568}
nav{display:flex;flex-wrap:wrap;gap:6px 22px;border-bottom:1px solid #d1dce1;padding-bottom:20px;font-size:14px}a{color:#08695f;text-underline-offset:4px}nav a{text-decoration:none}
h1{font-size:clamp(26px,4vw,42px);line-height:1.35;margin:1.2em 0 .2em}h1+p{color:#506777}
h2{margin-top:2.1em;padding-top:1em;border-top:1px solid #bfcecf;color:#096358}h3{margin-top:1.8em}strong{color:#103c50}
table{border-collapse:collapse;width:100%;font-size:15px}td,th{border-bottom:1px solid #ccd8db;padding:10px 12px;text-align:left;vertical-align:top;overflow-wrap:anywhere}th{background:#183949;color:white}tr:nth-child(even){background:#f1f7f7}
code{font:0.94em/1.6 Consolas,monospace;overflow-wrap:anywhere;color:#114d5f}pre{white-space:pre-wrap;padding:18px;background:#edf4f5;border-left:4px solid #158575}
figure{margin:28px 0 36px}img{display:block;width:100%;border:1px solid #d6dfe1}figcaption{text-align:center;font-size:14px;color:#49626f;padding-top:6px}
@media print{nav{display:none}main{padding:0;border:0}body{font-size:11pt}figure,pre,tr{break-inside:avoid}h2,h3{break-after:avoid}img{max-height:215mm;object-fit:contain}th{background:white;color:black}}
</style><main><nav>$($nav -join '')</nav>$body</main></html>
"@ | Set-Content report/技术报告.html -Encoding utf8
