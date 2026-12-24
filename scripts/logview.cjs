// Create local, read-only views from unmodified logs. Original line numbers are retained.
const fs=require('node:fs'), path=require('node:path')
const escape=s=>s.replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;')
const plans=[
 ['04-ops/04e-', '04e-hadoop01-final', /bash scripts\/ctl|^hadoop0|UTC|Replication [0-9]+ set|Under-replicated blocks|Missing blocks|Corrupt blocks|Total blocks \(validated\)|Average block replication|HEALTHY|both report/],
 ['01-env/01b-', '01b-hadoop01-hadoop02-hadoop03', /./],
 ['01-env/01-', '01-hadoop01-hadoop02-hadoop03', /^(?!Picked up|OpenJDK|lo |$)/],
 ['02-config/02-', '02-hadoop01-hadoop02-hadoop03', /sha256sum|^[a-f0-9]{64}  (core-site|hdfs-site|yarn-site|mapred-site|workers|hadoop-env)|^hadoop0[123]$/],
 ['03-functional/03a-', '03a-hadoop01-error', /\$ hadoop jar|Submitted application|failed with state|find: unrecognized|BusyBox v/],
 ['03-functional/03b-', '03b-hadoop01-fsck', /\$ (hostname|date|cat |hdfs |cmp )|^hadoop|UTC|Live_repl=|Target Replicas|HEALTHY|Average block replication|Under-replicated blocks/],
 ['03-functional/03b-', '03c-hadoop01-wordcount', /\$ (hostname|hadoop jar|hdfs dfs -cat .*part|printf|diff|echo)|^hadoop01$|Submitted application|Running job:|map [0-9]+% reduce|completed successfully|Map input records|Reduce output records|^(hadoop|hdfs|yarn)\s+\d|^PASS/],
 ['04-ops/04a-', '04a-hadoop02-checkpoint', /bash scripts\/ctl|^hadoop0|UTC|edits_inprogress|fsimage_\d+$|Reading .*edits_|Checkpoint done|^\d+ SecondaryNameNode/],
 ['04-ops/04b-', '04b-hadoop03-drill', /bash scripts\/ctl.*(daemon|fsck|dfs -put)|^hadoop0|UTC|Live_repl=\d  \[|"NumLiveDataNodes" :|^PASS/],
 ['04-ops/04c-', '04c-hadoop01-image', /bash scripts\/ctl|^hadoop0|UTC|edits_inprogress|fsimage_\d+$|Safe mode|Save namespace|Rejecting a fsimage/]
]
const tutorial=process.argv.includes('--tutorial')
const base=tutorial?'tutorial/evidence/':'evidence/'
const course=[
 ['01-cluster/01-hadoop11','01-hadoop11-cluster',/^(lab |hadoop|Mon |\d+ |192\.|openjdk)/],
 ['01-cluster/01-hadoop12','01-hadoop12-quorum',/./],
 ['02-watch/02-hadoop13','02-hadoop13-client',/UTC|^hadoop13|CONNECTED|NodeDataChanged|^\[zookeeper|^Created|^before|^after|^hadoop-ha|^\[ActiveBread|^\[yarn-cluster/],
 ['03-hdfs/03-hadoop12','03-hadoop12-bootstrap',/^\+ bash scripts\/ctl|^Formatting using clusterid|successfully formatted|Found nn:|Downloaded file fsimage|^HDFS_STARTED/],
 ['05-wordcount/05-hadoop11','05-hadoop11-wordcount',/^\+ hadoop11 \$ (hostname|hdfs |hadoop jar|cmp|diff)|^hadoop11$|^Mon |Live_repl=3  \[|HEALTHY|Submitted application|completed successfully|map \d+% reduce|^(hadoop|hdfs|yarn)\s+\d|^PASS/],
 ['06-nn-failover/06-hadoop11','06-hadoop11-nn',/^(Mon |hadoop|BEFORE|AUTOMATIC|PASS|namenode PID|\+ bash scripts)/],
 ['07-rm-failover/07-hadoop11','07-hadoop11-rm',/^(Mon |hadoop|BEFORE|AUTOMATIC|PASS|resourcemanager PID|\+ bash scripts)/],
 ['08-read/08-hadoop11','08-hadoop11-read',/^\+ hadoop11|^hadoop|^hdfs|^yarn|^Mon |^PASS|after-\d+/],
 ['09-health/09-hadoop12','09-hadoop12-events',/^(\+ |hadoop|Mon )|Trying to make|Successfully transitioned|successfully fenced|Transitioned to active|become active|transition to active|Fencing successful/i]
]
fs.mkdirSync('.local',{recursive:true})
const jobs=[]
for(const [prefix,stem,rx] of (tutorial?course:plans)){
 const [dir,start]=prefix.split('/')
 const file=fs.readdirSync(base+dir).find(f=>f.startsWith(start)&&f.endsWith('.log'))
 if(!file)continue
 const rows=fs.readFileSync(base+dir+'/'+file,'utf8').split(/\r?\n/).map((line,i)=>({line,n:i+1})).filter(x=>x.line&&rx.test(x.line))
 const content=rows.map(({line,n})=>'<div><i>'+n+'</i><code class="'+(/^(lab |\+)/.test(line)?'cmd':'')+'">'+escape(line)+'</code></div>').join('')
 const html='<!doctype html><meta charset=utf-8><style>*{box-sizing:border-box}body{background:#101d2b;color:#e7eef5;margin:24px;font:17px/25px Consolas,monospace}header{border-bottom:1px solid #415565;padding-bottom:12px;margin-bottom:14px;color:#a7c1d7}div{display:flex}i{min-width:58px;color:#7491a9;font-style:normal}code{font:inherit;white-space:pre-wrap;overflow-wrap:anywhere;tab-size:4}.cmd{color:#6fe0c7}</style><header>'+escape(file)+' &nbsp; / &nbsp; selected log lines &nbsp; / &nbsp; UTC</header>'+content
 const p=path.resolve('.local',stem+'.html')
 fs.writeFileSync(p,html)
 jobs.push([require('node:url').pathToFileURL(p).href,dir+'/'+stem,1540,Math.max(360,122+25*rows.reduce((a,{line})=>a+Math.ceil(line.replaceAll('\t','    ').length/144),0))])
}
console.log(JSON.stringify(jobs))
