import {DatabaseSync} from 'node:sqlite'
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {gunzipSync} from 'node:zlib'
import {join} from 'node:path'
import worker from './worker.mjs'
const db=new DatabaseSync(':memory:')
db.exec(readFileSync(new URL('0000_journeys.sql',import.meta.url),'utf8'))
const env={DB:{prepare(sql){
  const stmt=db.prepare(sql)
  return {bind(...args){
    return {first:()=>stmt.get(...args),run:()=>({meta:stmt.run(...args)})}
  }}
}}}
const payload=JSON.stringify({v:3,map:'village',party:[{},{},{}],at:[1,2],seals:0,gear:[],saved:123})
const call=(owner,rev,body,origin='https://example.test')=>worker.fetch(new Request('https://example.test/api/journey',{
  method:body?'PUT':'GET',body,headers:{'x-hermanas':'1','content-type':'application/json','x-revision':String(rev),origin,'oai-authenticated-user-id':owner}
}),env)
assert.equal((await call('')).status,401)
assert.equal((await call('a',0,payload,'https://other.example')).status,403)
assert.equal((await call('a',0,'{')).status,400)
assert.equal((await call('a',0,'x'.repeat(262145))).status,413)
assert.equal((await call('a',0,'{}')).status,422)
assert.equal((await call('a',0,payload)).status,200)
assert.equal((await call('a',0,payload)).status,409)
assert.deepEqual(await (await call('b')).json(),{raw:'',rev:0})
assert.deepEqual(await (await call('a')).json(),{raw:payload,rev:1})
const race=await Promise.all([call('a',1,payload),call('a',1,payload)])
assert.deepEqual(race.map(r=>r.status).sort(),[200,409])
assert.equal((await (await call('a')).json()).rev,2)
console.log('Account backup, isolation and concurrent writes passed')
db.close()
const [input,out]=process.argv.slice(2)
if(out){
  const data=JSON.parse(readFileSync(join(out,'files.js'),'utf8').split('=')[1].trim().slice(0,-1))
  for(const [name,parts] of Object.entries({...data.assets,...data.packs})){
    const original=readFileSync(name==='index.wasm'?join(input,name):join(input,'packs',(name==='index.pck'?'core':name)+'.pck'))
    let offset=0
    for(const part of parts){
      const stored=readFileSync(join(out,part.src))
      const bytes=part.gzip?gunzipSync(stored):stored
      assert.equal(bytes.length,part.size)
      assert(bytes.equals(original.subarray(offset,offset+bytes.length)))
      offset+=bytes.length
    }
    assert.equal(offset,original.length)
    if(data.assets[name]) assert.equal(offset,data.config.fileSizes[name])
    if(name.endsWith('wasm')) assert(WebAssembly.validate(original))
    console.log('Verified every byte of',name,offset)
  }
}
