import {mkdirSync,writeFileSync,copyFileSync,readFileSync,readdirSync} from 'node:fs'
import {gzipSync} from 'node:zlib'
import {createHash} from 'node:crypto'
import {join} from 'node:path'
const [input,out,option]=process.argv.slice(2)
mkdirSync(out,{recursive:true})
const copy=(source,name)=>copyFileSync(source,join(out,name))
for(const name of ['index.js','index.audio.worklet.js','index.audio.position.worklet.js']) copy(join(input,name),name)
for(const name of ['index.html','play.js']) copy(join('tools/play',name),name)
copy('tools/play/letter.webp','letter.webp')
for(const name of ['icon.png','icon_180.png','share.jpg']) copy('art/'+name,name)
const config=JSON.parse(readFileSync(join(input,'index.html'),'utf8').match(/const GODOT_CONFIG = (\{.+\});/)[1])
const assets={},packs={}
let bytes=0,opening=0
const folder=join(input,'packs')
const order=['start','village',...Object.keys(JSON.parse(readFileSync('data/packs.json','utf8')).places)]
if(readdirSync(folder).filter(f=>f.endsWith('.pck')).length!==order.length+1) throw Error('Run split.mjs first')
for(const name of ['index.wasm','index.pck',...order]){
  const first=name.startsWith('index.')
  const data=readFileSync(name==='index.wasm'?join(input,name):join(folder,(first?'core':name)+'.pck'))
  if(first) config.fileSizes[name]=data.length
  const parts=(first?assets:packs)[name]=[]
  const step=(name==='index.wasm'?4:2)*1024*1024       // small steps move the bar evenly
  for(let offset=0;offset<data.length;offset+=step){
    const plain=data.subarray(offset,offset+step)
    const zipped=gzipSync(plain,{level:9})
    const gzip=zipped.length<plain.length*.985
    const stored=gzip?zipped:plain
    const src=createHash('sha256').update(stored).digest('hex').slice(0,24)+'.bin'
    writeFileSync(join(out,src),stored)
    parts.push({src,gzip,size:plain.length})
    bytes+=stored.length
    if(first) opening+=stored.length
  }
}
const info={assets,packs,config,cloud:option==='--account'}
writeFileSync(join(out,'files.js'),'window.gameBuild='+JSON.stringify(info)+';\n')
writeFileSync(join(out,'game.webmanifest'),JSON.stringify({name:'Hermanas · מסע האחיות בעולם החלומות',short_name:'Hermanas',display:'standalone',orientation:'any',lang:'he',dir:'rtl',start_url:'./',background_color:'#07060f',theme_color:'#07060f',icons:[{src:'icon_180.png',type:'image/png',sizes:'180x180'},{src:'icon.png',type:'image/png',sizes:'any'}]}))
console.log('Before the title:',opening,'bytes. Altogether:',bytes)
