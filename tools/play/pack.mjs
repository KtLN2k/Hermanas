// Godot 4.8 Web only. Replace the leading WebP frame with the original WebP
// without re-encoding. Preserve the imported mip chain and texture paths.
import {readFileSync,readdirSync,writeFileSync} from 'node:fs'
import {createHash} from 'node:crypto'
import assert from 'node:assert/strict'
const src=readFileSync(process.argv[2])
assert.equal(src.toString('ascii',0,4),'GDPC')
assert.deepEqual([4,8,12,20].map(i=>src.readUInt32LE(i)),[4,4,8,2],'Expected Godot 4.8 unencrypted PCK v4')
const base=Number(src.readBigUInt64LE(24))
let pos=Number(src.readBigUInt64LE(32))
const count=src.readUInt32LE(pos)
pos+=4
const files=new Map()
for(let i=0;i<count;i++){
  const start=pos,length=src.readUInt32LE(pos)
  pos+=4
  const path=src.toString('utf8',pos,pos+length).replace(/\0+$/,'')
  pos+=length
  const offset=base+Number(src.readBigUInt64LE(pos)),size=Number(src.readBigUInt64LE(pos+8))
  assert.equal(src.readUInt32LE(pos+32),0)
  pos+=36
  files.set(path,{entry:Buffer.from(src.subarray(start,pos)),data:src.subarray(offset,offset+size)})
}
assert(files.has('data/en.json') && files.has('data/maps/bedroom.json') && files.has('art/realm/rig/0_0.json'))
// Whole pictures that the code asks for by name (res://art/button.webp and others) always go along.
const code=readdirSync('src/realm').filter(f=>f.endsWith('.gd')).map(f=>readFileSync('src/realm/'+f,'utf8')).join('\n')
const named=new Set([...code.matchAll(/res:\/\/(art\/[\w\/]+\.(?:webp|png))/g)].map(m=>m[1]))
const keepUI=/^art\/ui\/(box|box_on|box_dim|pill|pill_on|plate|plate_on|white|gear|close|compass_ring|divider|fx_.*)\.png$|^art\/ui\/scene_title(_en)?\.webp$/
for(const [name,file] of files){
  if(!name.endsWith('.import') || !name.startsWith('art/')) continue
  const path=name.slice(0,-7)
  const target=file.data.toString().match(/^path="res:\/\/(.+)"$/m)?.[1]
  const tex=files.get(target)
  assert(tex,'Missing texture '+name)
  if(/^art\/realm\/(fx|hd)\//.test(path) || !/^art\/(realm|paper|studio)\//.test(path) && !keepUI.test(path) && !named.has(path) && !/^art\/(star\.webp|dudu\.webp|petal\.png|icon\.png|world\/idle\d\.png)$/.test(path)){
    files.delete(name)
    files.delete(target)
    continue
  }
  if(!path.endsWith('.webp')) continue
  const data=tex.data
  if(data.toString('ascii',0,4)!=='GST2' || data.readUInt32LE(4)!==1 || data.readUInt32LE(36)!==2) continue
  if(data.readUInt32LE(8)!==data.readUInt16LE(40) || data.readUInt32LE(12)!==data.readUInt16LE(42)) continue
  const original=readFileSync(path)
  assert.equal(original.toString('ascii',8,12),'WEBP')
  const size=data.readUInt32LE(52)
  if(original.length>=size) continue
  const header=Buffer.from(data.subarray(0,56))
  header.writeUInt32LE(original.length,52)
  tex.data=Buffer.concat([header,original,data.subarray(56+size)])
}
for(const path of named)assert(files.has(path+'.import'),'The game asks for a picture that is not in the pack: '+path)
// The old scores and sounds that have a softer twin are never played.
for(const name of [...files.keys()]){
  const tune=name.match(/^music\/([a-z_0-9]+)\.wav\.import$/)?.[1]
  if(!tune || !(files.has(`music/soft/${tune}.wav.import`) || files.has(`music/soft/${tune}.ogg.import`))) continue
  files.delete(files.get(name).data.toString().match(/^path="res:\/\/(.+)"$/m)[1])
  files.delete(name)
}
const header=Buffer.from(src.subarray(0,base))
const buffers=[header],index=[Buffer.alloc(4)]
index[0].writeUInt32LE(files.size)
let off=0
for(const {entry,data} of files.values()){
  const at=entry.length-36
  entry.writeBigUInt64LE(BigInt(off),at)
  entry.writeBigUInt64LE(BigInt(data.length),at+8)
  createHash('md5').update(data).digest().copy(entry,at+16)
  index.push(entry)
  const padding=Buffer.alloc((16-data.length%16)%16)
  buffers.push(data,padding)
  off+=data.length+padding.length
}
header.writeBigUInt64LE(BigInt(base+off),32)
const result=Buffer.concat([...buffers,...index])
writeFileSync(process.argv[3],result)
console.log('Web pack',result.length,'bytes',files.size,'entries')
