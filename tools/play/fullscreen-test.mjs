// Exercise the browser bridge without requesting a GPU or network access.
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import vm from 'node:vm'
const source=readFileSync(new URL('play.js',import.meta.url),'utf8')
for(const mode of ['touch','webkit','desktop','denied','standalone','unsupported']){
  let enters=0,locks=0,starts=0
  const elements=new Map()
  const root={}
  const document={
    getElementById(id){
      if(!elements.has(id)) elements.set(id,{focus(){},style:{},hidden:id==='hint'||id==='play'})
      return elements.get(id)
    },
    documentElement:root,
    createElement:()=>({getContext:()=>true})
  }
  async function enter(){
    enters++
    if(mode==='denied')throw Error('fullscreen unavailable')
    document.fullscreenElement=root
  }
  if(mode==='webkit')root.webkitRequestFullscreen=enter
  else if(mode!=='unsupported')root.requestFullscreen=enter
  document.exitFullscreen=async()=>{document.fullscreenElement=null}
  const hears={}
  let resumed=0
  const window={gameBuild:{config:{},megabytes:137},fetch(){},addEventListener(kind,f){hears[kind]=f},
    AudioContext:class {state='suspended';async resume(){resumed++;this.state='running'}}}
  const env={
    document,window,console,navigator:{standalone:mode==='standalone',userAgent:''},
    screen:{orientation:{lock:async direction=>{assert.equal(direction,'landscape');locks++}}},
    getComputedStyle:()=>({paddingLeft:'42px',paddingRight:'0px',paddingTop:'0px',paddingBottom:'20px'}),
    matchMedia:q=>({matches:q.includes('coarse') && mode!=='desktop'}),
    innerWidth:840,innerHeight:400,clearTimeout(){},setTimeout(){},
    Engine:class {async startGame(){starts++;new window.AudioContext()}}
  }
  window.WebAssembly=window.DecompressionStream=true
  vm.runInNewContext(source,env)
  const el=id=>document.getElementById(id)
  await new Promise(done=>setImmediate(done))
  const api=window.Hermanas
  // nobody has touched anything, and the game is already open
  assert.equal(api.opened,true)
  assert.equal(el('play').hidden,true)
  assert.equal(api.sounding,false)
  assert.equal(enters,0)
  hears.pointerup()
  await new Promise(done=>setImmediate(done))
  assert.equal(resumed,1)
  assert.equal(api.sounding,true)
  assert.equal(api.safeX,.05)
  assert.equal(api.safeY,.05)
  assert.equal(starts,1)
  assert.equal(el('splash').hidden,true)
  assert.equal(enters,['touch','webkit','denied'].includes(mode)?1:0)
  assert.equal(locks,['touch','webkit','standalone'].includes(mode)?1:0)
  assert.equal(el('hint').hidden,true)              // nothing covers the opening letter
  if(['unsupported','denied'].includes(mode)){
    await api.toggleFullscreen()
    assert.equal(el('hint').hidden,false)
  }
  if(['touch','webkit'].includes(mode)){
    await api.toggleFullscreen()
    assert.equal(api.fullscreen,false)
    await api.toggleFullscreen()
    assert.equal(api.fullscreen,true)
  }
  assert.equal(api.lang,'he')
  api.setLang('en')
  assert.equal(api.lang,'en')
  assert.equal(root.dir,'ltr')
  assert(!/[א-ת]/.test(el('play').textContent+el('choose').textContent+document.title))
  api.setLang('klingon')
  assert.equal(api.lang,'en')
  console.log('Passed',mode)
}
