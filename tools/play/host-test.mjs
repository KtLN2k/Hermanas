// Some hosts (itch.io) see that a part is gzip and add Content-Encoding, so the browser
// unpacks it before play.js does. Both kinds of host must give the same bytes.
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {gzipSync,gunzipSync} from 'node:zlib'
import vm from 'node:vm'
const source=readFileSync('tools/play/play.js','utf8')
const plain=Buffer.from('hermanas '.repeat(5000)),raw=Buffer.from([1,2,3,4,5])
const stored={'a.bin':gzipSync(plain),'b.bin':raw}
const parts=[{src:'a.bin',gzip:true,size:plain.length},{src:'b.bin',gzip:false,size:raw.length}]
async function load(serve){
  const el=()=>({style:{},hidden:false})
  const window={gameBuild:{cloud:false,megabytes:1,assets:{'index.pck':parts},config:{fileSizes:{'index.pck':plain.length+raw.length}}},fetch:async src=>new Response(serve(src))}
  const context={window,document:{getElementById:el,documentElement:{}},matchMedia:()=>({matches:false}),navigator:{userAgent:''},setTimeout,clearTimeout,Promise,Error,Object,String,Uint8Array,Response,ReadableStream,DecompressionStream,AbortSignal,Blob,screen:{},location:{}}
  vm.runInNewContext(source,context)
  return Buffer.from(await (await vm.runInContext('gameFetch("index.pck")',context)).arrayBuffer())
}
const whole=Buffer.concat([plain,raw])
assert.ok((await load(src=>stored[src])).equals(whole),'a host that sends parts as they are')
assert.ok((await load(src=>src==='a.bin'?gunzipSync(stored[src]):stored[src])).equals(whole),'a host that lets the browser unpack')
await assert.rejects(load(src=>stored[src].subarray(0,4)),'a cut download must fail')
console.log('Passed host')
