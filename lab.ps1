#Requires -Version 7.4
param([ValidateSet('prepare','boot','deploy','start','verify','inspect','checkpoint','drill','image','web','shell','status','export','stop')][string]$Action='status')
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$gitroot=Split-Path (Split-Path (Get-Command git.exe).Source)
$ssh="$gitroot/usr/bin/ssh.exe"
$opts=@('-p','22391','-i','.local/labkey','-o','StrictHostKeyChecking=accept-new','-o','UserKnownHostsFile=.local/known_hosts','-o','ConnectTimeout=15','-o','BatchMode=yes','root@127.0.0.1')
function Invoke-LabCommand([string]$Cmd){
    & $ssh @opts "cd /work && $Cmd"
    if($LASTEXITCODE){throw "Guest command failed ($LASTEXITCODE)"}
}
switch($Action){
    prepare { & ./vm/prepare.ps1 }
    boot {
        $image=if($env:LAB_TUTORIAL -eq '1'){'tutorial/ha.cpio'}else{'cluster.cpio'}
        if(!(Test-Path ".local/$image")){throw 'Run prepare first'}
        if(Get-NetTCPConnection -LocalPort 22391 -State Listen -ErrorAction SilentlyContinue){throw 'Port 22391 already in use'}
        $vm=Start-Process -WindowStyle Hidden -WorkingDirectory "$PWD/.local" -FilePath "$PWD/.local/qemu/qemu-system-x86_64.exe" -ArgumentList ('-L qemu/share -machine q35 -accel tcg,thread=multi -cpu max -smp 4 -m 6500 -kernel vmlinuz-virt -initrd cluster.cpio -append "console=ttyS0 quiet random.trust_cpu=on" -display none -monitor none -serial file:boot.txt -nic user,model=e1000,restrict=on,hostfwd=tcp:127.0.0.1:22391-:22 -no-reboot'.Replace('cluster.cpio', $image)) -PassThru
        Start-Sleep 3
        if($vm.HasExited){throw 'QEMU could not start'}
        for($i=0;$i -lt 90;$i++){
            if(Select-String -Quiet -Pattern 'READY' -Path .local/boot.txt){break}
            Start-Sleep 2
        }
        if($vm.HasExited -or $i -ge 90){throw 'Check .local/boot.txt'}
        # Each fresh RAM boot has a new host key. Only use the lab-specific file.
        Set-Content .local/known_hosts '' -Encoding ascii
        Invoke-LabCommand 'hostname; uname -a'
    }
    deploy {
        tar -cf - conf scripts | & $ssh @opts 'cd /work && tar -xf - && bash scripts/nodes.sh && bash scripts/ctl.sh deploy'
        if($LASTEXITCODE){throw 'Deploy failed'}
    }
    start { Invoke-LabCommand 'bash scripts/ctl.sh start && bash scripts/wait.sh' }
    inspect { Invoke-LabCommand 'bash scripts/inventory.sh && bash scripts/config.sh' }
    verify { Invoke-LabCommand 'bash scripts/wait.sh && bash scripts/ctl.sh run $(head -1 runtime/workers) bash scripts/verify.sh' }
    checkpoint { Invoke-LabCommand 'bash scripts/checkpoint.sh' }
    drill { Invoke-LabCommand 'bash scripts/drill.sh' }
    image { Invoke-LabCommand 'bash scripts/save-image.sh' }
    status { Invoke-LabCommand 'bash scripts/wait.sh && bash scripts/inventory.sh' }
    shell { & $ssh -t @opts 'cd /work && exec bash' }
    web {
        $names=Get-Content conf/hosts | ForEach-Object { ($_ -split '\s+')[1] }
        & $ssh -N -o ExitOnForwardFailure=yes -L "127.0.0.1:29870:$($names[0]):9870" -L "127.0.0.1:28088:$($names[2]):8088" -L "127.0.0.1:29868:$($names[1]):9868" @opts
    }
    export {
        $name=Get-Date -Format 'yyyyMMdd-HHmmss'
        & $ssh @opts 'cd /nodes && tar -czf - */data/logs' > ".local/daemon-$name.tgz"
        if($LASTEXITCODE){throw 'Log export failed'}
    }
    stop { Invoke-LabCommand 'test "$(hostname)" = lab && (nohup sh -c "sleep 2; /bin/busybox poweroff -f" </dev/null >/dev/null 2>&1 &)' }
}
