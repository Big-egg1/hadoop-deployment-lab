# PowerShell 7.4+, Node.js 22+, Git for Windows, Bandizip console.
$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot/.."
New-Item .local/apk -ItemType Directory -Force | Out-Null
Set-Location .local
function Get-LabFile($Url,$Path,$Hash,$Algorithm='SHA256'){
    if(!(Test-Path -LiteralPath $Path)){
        curl.exe -fsSL --retry 3 $Url -o "$Path.tmp"
        if($LASTEXITCODE){throw "Download failed: $Url"}
        Move-Item -LiteralPath "$Path.tmp" -Destination $Path
    }
    if((Get-FileHash $Path -Algorithm $Algorithm).Hash -ne $Hash){throw "Hash mismatch: $Path"}
}
Get-LabFile 'https://mirrors.huaweicloud.com/apache/hadoop/common/hadoop-3.3.6/hadoop-3.3.6.tar.gz' hadoop.tgz 'de3eaca2e0517e4b569a88b63c89fae19cb8ac6c01ff990f1ff8f0cc0f3128c8e8a23db01577ca562a0e0bb1b4a3889f8c74384e609cd55e537aada3dcaa9f8a' SHA512
if(!(Test-Path qemu/qemu-system-x86_64.exe)){
    $exe='qemu-w64-setup-20261213.exe'
    Get-LabFile "https://qemu.weilnetz.de/w64/$exe" $exe '73E7DE1BEB57A2C7CB8338BC710923B8E87E5761A2F9B9548E3B2A3A99406DBF'
    & "$env:ProgramFiles/Bandizip/bz.exe" x -y -o:qemu $exe
    if(!(Test-Path qemu/qemu-system-x86_64.exe)){throw 'QEMU extraction failed'}
}
$hashes=@{}
Get-Content ../vm/apk.sha256 | ForEach-Object { $hash,$file=$_ -split ' '; $hashes[$file]=$hash }
foreach($entry in Get-Content ../vm/packages.txt){
    $name=Split-Path -Leaf $entry
    Get-LabFile "https://dl-cdn.alpinelinux.org/alpine/v3.21/$entry" "apk/$name" $hashes[$name]
}
if((Get-ChildItem apk -File).Count -ne $hashes.Count){ throw 'Unexpected APK files' }
tar -xzf (Get-Item apk/linux-virt-*.apk).FullName boot/vmlinuz-virt
if($LASTEXITCODE){throw 'Cannot extract guest kernel'}
Copy-Item boot/vmlinuz-virt vmlinuz-virt
if(!(Test-Path labkey)){ ssh-keygen -q -t ed25519 -N '' -f labkey }
if(!(Test-Path labkey.pub)){throw 'Missing public key'}
Copy-Item ../vm/init init
node ../vm/build.cjs
if($LASTEXITCODE){throw 'Guest image build failed'}
Set-Location "$PSScriptRoot/.."
