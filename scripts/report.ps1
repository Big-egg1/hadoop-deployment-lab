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
@"
<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Hadoop 集群搭建与运维实践</title>
<style>
*{box-sizing:border-box}
body{margin:0;color:#111;background:#fff;font:16px/1.65 "SimSun","Microsoft YaHei",serif}
main{max-width:920px;margin:0 auto;padding:24px}
h1,h2,h3{font-family:"SimHei","Microsoft YaHei",sans-serif;break-after:avoid}
h1{text-align:center;font-size:1.7em}
h1+p,h1+p+p{text-align:center}
h2{font-size:1.3em;margin:1.3em 0 .45em}
h3{font-size:1.1em;margin:1.15em 0 .4em}
p{margin:.6em 0;orphans:2;widows:2}
a{color:inherit;text-decoration:underline}
table{width:100%;border-collapse:collapse;font-size:.94em;margin:.65em 0}
td,th{border:1px solid #777;padding:5px 7px;text-align:left;vertical-align:top;overflow-wrap:anywhere}
th{background:#eee}
pre,code{font-family:Consolas,monospace;overflow-wrap:anywhere}
pre{white-space:pre-wrap;background:#f3f3f3;border:1px solid #bbb;padding:8px;font-size:.88em;break-inside:avoid}
figure{margin:.8em 0;break-inside:avoid}
img{display:block;width:100%;height:auto}
figcaption{text-align:center;font-size:.94em;margin-top:4px}
@page{size:A4;margin:17mm 17mm 19mm}
@media print{main{padding:0;max-width:none}body{font-size:11pt;print-color-adjust:exact}tr{break-inside:avoid}}
</style><main>$body</main>
"@ | Set-Content report/技术报告.html -Encoding utf8
