const fs=require('fs'),z=require('zlib')
const out=fs.openSync('cluster.cpio','w'),seen=new Set();let ino=0
function put(name,data='',mode=0o100755){
 if(!name||seen.has(name))return
 if(name.includes('/'))put(name.slice(0,name.lastIndexOf('/')),'',0o40755)
 seen.add(name)
 data=Buffer.from(data)
 const header='070701'+[++ino,mode,0,0,1,Math.floor(Date.now()/1000),data.length,0,0,0,0,Buffer.byteLength(name)+1,0].map(i=>i.toString(16).padStart(8,'0')).join('')+name+'\0'
 for(const b of [Buffer.from(header),data]){fs.writeSync(out,b);if(b.length%4)fs.writeSync(out,Buffer.alloc(4-b.length%4))}
}
function tar(file,hadoop=false){
 const b=z.gunzipSync(fs.readFileSync(file))
 let long=''
 for(let i=0;i<b.length;){
  const str=(k,n)=>b.toString('utf8',i+k,i+k+n).split('\0')[0]
  const name=long||[str(345,155),str(0,100)].filter(Boolean).join('/'),type=str(156,1),n=parseInt(str(124,12),8)||0,mode=parseInt(str(100,8),8),link=str(157,100)
  const data=b.subarray(i+512,i+512+n);i+=512+Math.ceil(n/512)*512;long=''
  if(type==='L'){long=data.toString().split('\0')[0];continue}
  if(!name||name.startsWith('.')||name.startsWith('boot/')||name.startsWith('usr/share/man/')||name.startsWith('usr/share/doc/'))continue
  let f=name.replace(/\/$/,'')
  if(hadoop){
    f=f.replace(/^hadoop-3.3.6\//,'opt/hadoop/')
    if(!/^opt\/hadoop\/(etc|bin|sbin|libexec|share\/hadoop\/(common|hdfs|mapreduce|yarn))\//.test(f)||/\/sources\/|-tests.jar$/.test(f))continue
  }
  if(type==='5')put(f,'',0o40000|mode)
  else if(type==='2')put(f,link,0o120777)
  else if(type==='0'||type==='')put(f,data,0o100000|mode)
 }
}
put('init',fs.readFileSync('init'));put('root/.ssh/authorized_keys',fs.readFileSync('labkey.pub'),0o100600)
for(const f of fs.readdirSync('apk'))tar('apk/'+f)
tar('hadoop.tgz',true)
put('TRAILER!!!','',0);fs.closeSync(out);console.log(ino,fs.statSync('cluster.cpio').size)
