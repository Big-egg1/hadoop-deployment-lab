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
$shots=Get-ChildItem evidence,tutorial/evidence -Recurse -File -Filter *.png
Assert-Lab ($links.Count -eq $shots.Count -and $shots.Count -ge 33) "Report images ($($links.Count))"
$seen=@{}
for($i=0;$i -lt $links.Count;$i++){
    $ref=$links[$i].Groups[1].Value
    if($seen.ContainsKey($ref) -or !$links[$i].Value.StartsWith("![图 $($i+1)　")){throw "Check figure $ref"}
    $seen[$ref]=$true
}
foreach($doc in Get-Item README.md,report/技术报告.md,tutorial/复现实验.md){
    foreach($m in [regex]::Matches((Get-Content $doc -Raw),'\]\((?!https?://)([^)]+)\)')){
        if(!(Test-Path -LiteralPath (Join-Path $doc.DirectoryName $m.Groups[1].Value))){throw "Missing link $m"}
    }
}
Assert-Lab $true 'Sequential figures and local Markdown links'
$embedded=[regex]::Matches((Get-Content report/技术报告.html -Raw),'data:image/png;base64,')
Assert-Lab ($embedded.Count -eq $links.Count) 'All images embedded in HTML'
$images=[regex]::Matches((Get-Content report/技术报告.html -Raw),"data:image/png;base64,([^']+)'")
for($i=0;$i -lt $links.Count;$i++){
    $path=Resolve-Path ("report/"+$links[$i].Groups[1].Value)
    if([Convert]::ToBase64String([IO.File]::ReadAllBytes($path.Path)) -cne $images[$i].Groups[1].Value){throw "Different image $path"}
}
Assert-Lab $true 'Embedded PNGs match source files'
$ha=@{}
foreach($xml in Get-ChildItem tutorial/conf/*-site.xml){
    foreach($p in ([xml](Get-Content $xml -Raw)).configuration.property){
        if($ha.ContainsKey($p.name)){throw "Duplicate tutorial setting $($p.name)"}
        $ha[$p.name]=$p.value
    }
}
Assert-Lab ($ha['fs.defaultFS'] -eq 'hdfs://hdfs-cluster' -and $ha['dfs.ha.automatic-failover.enabled'] -eq 'true' -and $ha['yarn.resourcemanager.ha.enabled'] -eq 'true') 'HA configuration'
$zk=Get-Content tutorial/evidence/01-cluster/01-hadoop12-quorum.log -Raw
$quorum='hadoop11:2181,hadoop12:2181,hadoop13:2181'
$servers=Get-Content tutorial/conf/zoo.cfg
foreach($id in 11,12,13){
    if("server.$id=hadoop${id}:2888:3888" -notin $servers){throw "ZooKeeper server $id"}
}
Assert-Lab ($ha['ha.zookeeper.quorum'] -eq $quorum -and $ha['yarn.resourcemanager.zk-address'] -eq $quorum -and $ha['dfs.namenode.shared.edits.dir'] -eq 'qjournal://hadoop11:8485;hadoop12:8485;hadoop13:8485/hdfs-cluster' -and $ha['yarn.resourcemanager.store.class'] -match '\.ZKRMStateStore$') 'Tutorial ZooKeeper, QJM and YARN state store'
$inventory=Get-Content tutorial/evidence/01-cluster/01-hadoop11-cluster.log
foreach($role in 'QuorumPeerMain','JournalNode','NameNode','DFSZKFailoverController','ResourceManager','DataNode','NodeManager'){
    $expect=if($role -in 'NameNode','DFSZKFailoverController','ResourceManager'){2}else{3}
    Assert-Lab (@($inventory -match "^\d+ $role$").Count -eq $expect) "$expect $role"
}
$watch=Get-Content tutorial/evidence/02-watch/02-hadoop13-client.log -Raw
Assert-Lab ($watch -match 'NodeDataChanged' -and $watch -match 'yarn-leader-election' -and $watch -match 'hadoop-ha' -and $watch -match 'rmstore') 'Watch and HA paths'
$health=Get-Content tutorial/evidence/09-health/09-hadoop12-health.log -Raw
Assert-Lab ($health -match '(?s)hadoop11 namenode standby\s+hadoop11 resourcemanager standby\s+hadoop12 namenode active\s+hadoop12 resourcemanager active\s+PASS 3 DataNodes, 3 NodeManagers\s+PASS\s*$') 'Final HA roles and workers'
Assert-Lab ([regex]::Matches($zk,'Mode: leader').Count -eq 1 -and [regex]::Matches($zk,'Mode: follower').Count -eq 2) 'ZooKeeper quorum'
foreach($daemon in 'namenode','resourcemanager'){
    $file=if($daemon -eq 'namenode'){'06-nn-failover/06-hadoop11-nn.log'}else{'07-rm-failover/07-hadoop11-rm.log'}
    $record=Get-Content "tutorial/evidence/$file" -Raw
    Assert-Lab ($record -match "(?s)BEFORE hadoop11 active -> hadoop12 standby.*kill -KILL.*AUTOMATIC hadoop12 active.*PASS $daemon hadoop11 standby hadoop12 active") "$daemon failover"
}
$events=Get-Content tutorial/evidence/09-health/09-hadoop12-events.log -Raw
Assert-Lab ($events -match '(?s)Fencing successful.*Successfully transitioned NameNode.*to active state.*Transitioned to active state') 'Controller logs'
foreach($file in '05-wordcount/05-hadoop11-verify.log','08-read/08-hadoop11-read.log'){
    $r=Get-Content "tutorial/evidence/$file" -Raw
    Assert-Lab ($r -match "hadoop\s+3\s+hdfs\s+2\s+yarn\s+1" -and $r -match '(?m)^PASS\s*$') $file
}
if(Test-Path .git){
    $tracked=git ls-files
    if($LASTEXITCODE){throw 'Unable to inspect repository'}
    Assert-Lab (!($tracked -match '^\.local/|\.(pem|key|pub)$|labkey|id_ed25519')) 'No tracked keys or cache'
}
