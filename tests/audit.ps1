#Requires -Version 7.4
$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot/.."
function Assert-Lab($Ok,$What) { if(!$Ok){throw $What}; "PASS  $What" }
$nodes=Get-Content conf/hosts | ForEach-Object { ($_ -split '\s+')[1] }
Assert-Lab (($nodes -join ',') -eq ((Get-Content conf/workers) -join ',')) 'worker names'
$config=@{}
foreach($xml in Get-ChildItem conf/*-site.xml){
    foreach($p in ([xml](Get-Content $xml -Raw)).configuration.property){
        if($config.ContainsKey($p.name)){throw "Duplicate setting $($p.name)"}
        $config[$p.name]=$p.value
    }
}
Assert-Lab ($config['dfs.replication'] -eq 3 -and $config['mapreduce.framework.name'] -eq 'yarn') 'HDFS + YARN'
$log=Get-Content evidence/03-functional/03b*.log -Raw
Assert-Lab ($log -match 'Live_repl=3' -and $log -match 'completed successfully' -and $log -match "hadoop\s+3\s+hdfs\s+2\s+yarn\s+1" -and $log -match '(?m)^PASS\s*$') 'WordCount + fsck'
$ops=Get-Content evidence/04-ops/04b*.log -Raw
$blocks=[regex]::Matches($ops,'(blk_\d+_\d+) len=\d+ Live_repl=(\d)')
$seq=@{}
foreach($m in $blocks){$seq[$m.Groups[1].Value]+=$m.Groups[2].Value}
Assert-Lab ($seq.Count -eq 2 -and ($seq.Values -match '^323$') -and ($seq.Values -match '^2+3$') -and $ops -match '(?m)^PASS\s*$') 'DataNode recovery and new block replication'
$img=Get-Content evidence/04-ops/04c*.log -Raw
Assert-Lab ($img -match 'fsimage_0*[1-9]' -and $img -match '(?s)Safe mode is ON.*Safe mode is OFF') 'namespace saved and writes resumed'
$md=Get-Content report/技术报告.md -Raw
$final=Get-Content evidence/04-ops/04e*.log -Raw
Assert-Lab ($final -match 'Under-replicated blocks:\s+0' -and $final -match 'Missing blocks:\s+0' -and $final -match 'Corrupt blocks:\s+0' -and $final -match 'both report three live nodes') 'Final cluster health'
$links=[regex]::Matches($md,'!\[[^\]]*\]\(([^)]+)\)')
foreach ($m in $links){if(!(Test-Path ("report/"+$m.Groups[1].Value))){throw $m.Value}}
Assert-Lab ($links.Count -ge 12) "Report images ($($links.Count))"
$embedded=[regex]::Matches((Get-Content report/技术报告.html -Raw),'data:image/png;base64,')
Assert-Lab ($embedded.Count -eq $links.Count) 'All images embedded in HTML'
$ha=@{}
foreach($xml in Get-ChildItem tutorial/conf/*-site.xml){
    foreach($p in ([xml](Get-Content $xml -Raw)).configuration.property){
        if($ha.ContainsKey($p.name)){throw "Duplicate tutorial setting $($p.name)"}
        $ha[$p.name]=$p.value
    }
}
Assert-Lab ($ha['fs.defaultFS'] -eq 'hdfs://hdfs-cluster' -and $ha['dfs.ha.automatic-failover.enabled'] -eq 'true' -and $ha['yarn.resourcemanager.ha.enabled'] -eq 'true') 'HA configuration'
$zk=Get-Content tutorial/evidence/01-hadoop12-quorum.log -Raw
Assert-Lab ([regex]::Matches($zk,'Mode: leader').Count -eq 1 -and [regex]::Matches($zk,'Mode: follower').Count -eq 2) 'ZooKeeper quorum'
foreach($daemon in 'namenode','resourcemanager'){
    $file=if($daemon -eq 'namenode'){'06-hadoop11-nn.log'}else{'07-hadoop11-rm.log'}
    $record=Get-Content "tutorial/evidence/$file" -Raw
    Assert-Lab ($record -match "(?s)BEFORE hadoop11 active -> hadoop12 standby.*kill -KILL.*AUTOMATIC hadoop12 active.*PASS $daemon hadoop11 standby hadoop12 active") "$daemon failover"
}
$events=Get-Content tutorial/evidence/09-hadoop12-events.log -Raw
Assert-Lab ($events -match '(?s)Fencing successful.*Successfully transitioned NameNode.*to active state.*Transitioned to active state') 'Controller logs'
foreach($file in '05-hadoop11-verify.log','08-hadoop11-read.log'){
    $r=Get-Content "tutorial/evidence/$file" -Raw
    Assert-Lab ($r -match "hadoop\s+3\s+hdfs\s+2\s+yarn\s+1" -and $r -match '(?m)^PASS\s*$') $file
}
if(Test-Path .git){
    $tracked=git ls-files
    if($LASTEXITCODE){throw 'Unable to inspect repository'}
    Assert-Lab (!($tracked -match '^\.local/|\.(pem|key|pub)$|labkey|id_ed25519')) 'No tracked keys or cache'
}
