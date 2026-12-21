#Requires -Version 7.4
param([ValidateSet('prepare','boot','deploy','start','state','verify','nn','rm','read','inspect','web','shell','stop')][string]$Action='state')
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$gitroot=Split-Path (Split-Path (Get-Command git.exe).Source)
$ssh="$gitroot/usr/bin/ssh.exe"
$opts=@('-p','22391','-i','.local/labkey','-o','UserKnownHostsFile=.local/known_hosts','-o','ConnectTimeout=15','-o','BatchMode=yes','-o','StrictHostKeyChecking=yes','root@127.0.0.1')
function Invoke-TutorialStep([string]$Step){
    & $ssh @opts "cd /work && test -d /opt/installs/hadoop3.1.4 && $Step"
    if($LASTEXITCODE){throw "Guest stage failed ($LASTEXITCODE): $Step"}
}
switch($Action){
    prepare { & ./vm/prepare.ps1 -Tutorial }
    boot {
        $prior=$env:LAB_TUTORIAL
        try { $env:LAB_TUTORIAL='1'; & ./lab.ps1 boot } finally { $env:LAB_TUTORIAL=$prior }
    }
    deploy {
        tar -cf - scripts/hosts.sh scripts/nodes.sh scripts/ctl.sh scripts/inventory.sh -C tutorial conf scripts |
          & $ssh @opts 'cd /work && test -d /opt/installs/hadoop3.1.4 && tar -xf - && bash scripts/prepare.sh && bash scripts/format-zk.sh'
        if($LASTEXITCODE){throw 'Check ZooKeeper logs in /nodes/*/data/logs/'}
    }
    start { Invoke-TutorialStep 'bash scripts/start-ha.sh && bash scripts/start-yarn.sh && bash scripts/ready.sh' }
    state { Invoke-TutorialStep 'bash scripts/state.sh' }
    inspect { Invoke-TutorialStep 'bash scripts/inventory.sh && bash scripts/ctl.sh run $(tail -1 runtime/workers) bash scripts/zk-client.sh' }
    verify { Invoke-TutorialStep 'bash scripts/ready.sh && bash scripts/ctl.sh run $(head -1 runtime/workers) bash scripts/verify-ha.sh' }
    nn { Invoke-TutorialStep 'bash scripts/ready.sh && bash scripts/failover.sh namenode && bash scripts/ready.sh' }
    rm { Invoke-TutorialStep 'bash scripts/ready.sh && bash scripts/failover.sh resourcemanager && bash scripts/ready.sh' }
    read { Invoke-TutorialStep 'bash scripts/ctl.sh run $(head -1 runtime/workers) bash scripts/read-after.sh' }
    web {
        $n=Get-Content tutorial/conf/hosts | ForEach-Object { ($_ -split '\s+')[1] }
        & $ssh -N -o ExitOnForwardFailure=yes -L "127.0.0.1:29871:$($n[0]):9870" -L "127.0.0.1:29872:$($n[1]):9870" -L "127.0.0.1:28081:$($n[0]):8088" -L "127.0.0.1:28082:$($n[1]):8088" @opts
    }
    shell { & ./lab.ps1 shell }
    stop { & ./lab.ps1 stop }
}
