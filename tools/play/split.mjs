// Cuts the finished pack into the small one that opens the title and those that follow (data/packs.json).
//   node tools/play/split.mjs game.pck <folder>
// Every file lands in exactly one pack. What no pack names goes to "village".
import {mkdirSync,readFileSync,writeFileSync} from 'node:fs'
import {join} from 'node:path'
import assert from 'node:assert/strict'
import {read,write,owners} from './pck.mjs'
const [input,out]=process.argv.slice(2)
const plan=JSON.parse(readFileSync('data/packs.json','utf8'))
const {head,files}=read(readFileSync(input))
const own=owners(files)
const place=new Map(Object.entries(plan.places).flatMap(([pack,list])=>list.map(p=>[p,pack])))
const starts=(list,path)=>list.some(p=>path.startsWith(p))
function home(name){
  const path=own.get(name) ?? (name.endsWith('.import')?name.slice(0,-7):name)
  if(!/^(art|music)\//.test(path) || starts(plan.core,path))return 'core'
  const where=path.match(/^art\/realm\/(?:map|arena)\/(\w+?)(?:_w)?\.\w+$/)?.[1]
  if(place.has(where))return place.get(where)
  return starts(plan.start,path)?'start':'village'
}
const packs=new Map(['core','start','village',...Object.keys(plan.places)].map(n=>[n,new Map()]))
for(const [name,file] of files)packs.get(home(name)).set(name,file)
const maps=[...files.keys()].filter(n=>/^data\/maps\/\w+\.json$/.test(n)).map(n=>n.slice(10,-5))
for(const map of maps)assert(files.has(`art/realm/map/${map}.webp.import`),'No picture of '+map)
for(const map of place.keys())assert(maps.includes(map),'Nobody knows the place '+map)
mkdirSync(out,{recursive:true})
let sum=0
for(const [name,list] of packs){
  assert(list.size,'Nothing in '+name)
  const bytes=write(head,list)
  sum+=list.size
  writeFileSync(join(out,name+'.pck'),bytes)
  console.log(name.padEnd(10),(bytes.length/1e6).toFixed(1)+' MB',list.size,'files')
}
assert.equal(sum,files.size)
