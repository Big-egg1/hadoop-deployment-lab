const fs=require('fs'),pk={},pv={},out=new Set
for(const r of ['main','community'])for(const item of fs.readFileSync(r+'.idx','utf8').split('\n\n')){
 const x=Object.fromEntries(item.split('\n').map(l=>[l[0],l.slice(2)])); x.repo=r;pk[x.P]=x;for(const v of (x.p||'').split(' '))pv[v.split('=')[0]]??=x
}
function add(n){
 if(!n||n.startsWith('!')||n.startsWith('/'))return
 const p=pk[n]||pv[n]; if(!p){console.error(n);return}
 if(out.has(p))return;out.add(p)
 if(!['linux-virt','openjdk11-jdk','java-cacerts'].includes(p.P))for(const d of (p.D||'').split(' '))add(d.split(/[=~<>]/)[0])
}
'linux-virt alpine-baselayout busybox bash openjdk11-jdk openjdk11-jre-headless iproute2-minimal util-linux-misc openssh-server openssh-client-default procps-ng coreutils findutils kmod curl zstd'.split(' ').forEach(add)
fs.writeFileSync('deps.txt',Array.from(out,p=>p.repo+'/x86_64/'+p.P+'-'+p.V+'.apk').join('\n'))
