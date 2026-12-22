// The account backup on a private claude.ai page: save, read back, conflict, failure.
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import vm from 'node:vm'
const source=readFileSync('tools/play/play.js','utf8')
function page(claude){
  const el=()=>({style:{},hidden:false})
  const window={gameBuild:{cloud:false,megabytes:1,assets:{},config:{}},fetch(){},claude}
  const context={window,document:{getElementById:el,documentElement:{}},matchMedia:()=>({matches:false}),navigator:{userAgent:''},setTimeout,clearTimeout,Promise,Error,Object,screen:{},location:{}}
  vm.runInNewContext(source,context)
  return window.Hermanas
}
const ask=(api,action,raw='',rev=-1)=>new Promise(r=>api.transfer(7,action,raw,rev,(id,code,value,version)=>r({code,value,version})))
const docs=new Map(),paths=[]
let cached=false
const db={doc(path){paths.push(path);return {
  async get(){return {exists:docs.has(path),data:()=>docs.get(path),metadata:{fromCache:cached}}},
  async set(x){docs.set(path,structuredClone(x))}
}}}
const api=page({use:async name=>name==='db'?db:{id:async()=>'reader1'}})
assert.equal(api.cloud,true)
assert.equal((await ask(api,'load')).code,'empty')
assert.deepEqual(await ask(api,'check'),{code:'ready',value:'',version:0})
assert.deepEqual(await ask(api,'save','{"a":1}',0),{code:'saved',value:'{"a":1}',version:1})
assert.deepEqual(await ask(api,'load'),{code:'load',value:'{"a":1}',version:1})
assert.equal((await ask(api,'save','{"a":2}',0)).code,'conflict')
assert.equal((await ask(api,'load')).value,'{"a":1}')
assert.equal((await ask(api,'save','{"a":2}',1)).version,2)
cached=true
assert.equal((await ask(api,'save','{"a":3}',2)).code,'error')
assert.ok(paths.every(x=>x==='data/users/reader1/journey'))
assert.equal((await ask(page({use:async()=>null}),'load')).code,'error')
const plain=page(undefined)
assert.equal(plain.cloud,false)
assert.equal((await ask(plain,'load')).code,'error')
console.log('Passed shelf')
process.exit()
