// Reads and writes Godot 4.8 PCK files (v4, not encrypted, offsets relative to the file).
import {createHash} from 'node:crypto'
import assert from 'node:assert/strict'
export function read(src){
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
  return {head:Buffer.from(src.subarray(0,base)),files}
}
export function write(head,files){
  const header=Buffer.from(head),base=head.length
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
  return Buffer.concat([...buffers,...index])
}
// The picture or sound behind an imported file: .godot/imported/x.ctex belongs to art/x.webp
export function owners(files){
  const own=new Map()
  for(const [name,file] of files){
    if(!name.endsWith('.import'))continue
    const target=file.data.toString().match(/^path(?:\.\w+)?="res:\/\/(.+)"$/m)?.[1]
    if(target)own.set(target,name.slice(0,-7))
  }
  return own
}
