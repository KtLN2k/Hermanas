'use strict'
const byId = id => document.getElementById(id)
const canvas = byId('canvas'), play = byId('play'), message = byId('message')
const files = window.gameBuild
const nativeFetch = window.fetch.bind(window)
// The page speaks the language of the game: what was chosen before, then ?lang=, then the reader's own.
const WORDS = {
  he:{open:'לפתוח את המכתב',again:'ניסיון נוסף',opening:'פותחים…',almost:'עוד רגע…',
    stopped:'הטעינה נעצרה. בדקו את החיבור ונסו שוב.',closed:'המשחק נסגר. אפשר להיכנס שוב.',
    old:'נדרש דפדפן עדכני עם תמיכה ב־WebGL 2. נסו לפתוח ב־Safari או ב־Chrome.',choose:'בחירת קובץ שמירה',cancel:'ביטול',
    apple:'למסך מלא ב־Safari בחרו בשיתוף ואז בהוספה למסך הבית ופתחו מהסמל.',
    full:'הדפדפן לא אפשר מסך מלא. נסו להוסיף את המשחק למסך הבית ולפתוח אותו משם.',
    title:'Hermanas · מסע האחיות בעולם החלומות',other:'English'},
  en:{open:'Open the letter',again:'Try again',opening:'Opening…',almost:'Almost there…',
    stopped:'Loading stopped. Check your connection and try again.',closed:'The game has closed. You can come back in.',
    old:'A recent browser with WebGL 2 is needed. Try Safari or Chrome.',choose:'Choose a save file',cancel:'Cancel',
    apple:'For full screen in Safari, choose Share, then Add to Home Screen, and open it from the icon.',
    full:'The browser did not allow full screen. Try adding the game to your home screen and opening it from there.',
    title:'Hermanas · A Sisters’ Journey Through the World of Dreams',other:'עברית'}
}
function firstLang() {
  try {
    const kept = localStorage.getItem('hermanas-lang')
    if (WORDS[kept]) return kept
  } catch {}
  try {
    const asked = new URLSearchParams(location.search).get('lang')
    if (asked === 'he' || asked === 'en') return asked
    if ((navigator.languages || [navigator.language]).some(x=>/^(he|iw)/i.test(x))) return 'he'
    if (Intl.DateTimeFormat().resolvedOptions().timeZone === 'Asia/Jerusalem') return 'he'
    return navigator.language ? 'en' : 'he'
  } catch { return 'he' }
}
let lang = firstLang(), said = {}
function tell(key) {          // the sentence under the button, kept by name so that it can change language
  said.message = key
  message.textContent = WORDS[lang][key]
}
function label(key) {
  said.play = key
  play.textContent = WORDS[lang][key]
}
function speak(next, keep = true) {
  if (!Object.hasOwn(WORDS,next)) return
  lang = next
  if (keep) try { localStorage.setItem('hermanas-lang',lang) } catch {}
  const page = document.documentElement
  page.lang = lang
  page.dir = lang === 'he' ? 'rtl' : 'ltr'
  document.title = WORDS[lang].title
  byId('choose').textContent = WORDS[lang].choose
  byId('cancel').textContent = WORDS[lang].cancel
  byId('tongue').textContent = WORDS[lang].other
  byId('tongue').lang = lang === 'he' ? 'en' : 'he'
  label(said.play || 'open')
  if (said.message) tell(said.message)
}
function openFile(done) {
  const input = Object.assign(document.createElement('input'),{type:'file',accept:'.json,application/json'})
  const overlay = byId('picker')
  const finish = (...args) => {
    overlay.hidden = true
    byId('choose').onclick = byId('cancel').onclick = null
    input.remove()
    canvas.focus()
    done(...args)
  }
  input.oncancel = () => finish('cancel')
  input.onchange = async () => {
    const file = input.files?.[0]
    if (!file || !file.size || file.size > 262144) return finish('invalid')
    try { finish('load',await file.text()) } catch { finish('invalid') }
  }
  input.hidden = true
  overlay.appendChild(input)
  byId('choose').onclick = () => input.click()
  byId('cancel').onclick = () => finish('cancel')
  overlay.hidden = false
  if (navigator.userActivation?.isActive) input.click()
}
const coarse = matchMedia('(any-pointer: coarse)')
const root = document.documentElement
const full = () => !!(document.fullscreenElement || document.webkitFullscreenElement ||
  navigator.standalone || matchMedia('(display-mode: standalone), (display-mode: fullscreen)').matches)
let hintTimer
function explain() {
  const hint = byId('hint')
  hint.textContent = /iPhone|iPad|iPod/.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1)
    ? WORDS[lang].apple : WORDS[lang].full
  hint.hidden = false
  clearTimeout(hintTimer)
  hintTimer = setTimeout(()=>{hint.hidden=true},6500)
}
async function immerse(asked = true) {
  if (!full()) {
    const enter = root.requestFullscreen || root.webkitRequestFullscreen
    if (!enter) return asked && explain()
    try {
      await enter.call(root)
    } catch { return asked && explain() }
  }
  try { await screen.orientation?.lock?.('landscape') } catch {}
}
async function toggleFullscreen() {
  const exit = document.exitFullscreen || document.webkitExitFullscreen
  if (!full()) return immerse()
  if ((document.fullscreenElement || document.webkitFullscreenElement) && exit) {
    try { await exit.call(document) } catch {}
  }
  canvas.focus()
}
function safe(axis) {
  const style = getComputedStyle(byId('safe'))
  const sides = axis === 'x' ? [style.paddingLeft,style.paddingRight] : [style.paddingTop,style.paddingBottom]
  return Math.max(...sides.map(x=>parseFloat(x)||0)) / Math.max(1,axis === 'x' ? innerWidth : innerHeight)
}
// On a private claude.ai page the backup lives in the reader's own shelf there.
const hosted = typeof window.claude?.use === 'function'
const within = (promise, ms) => Promise.race([promise,new Promise((_,no)=>setTimeout(()=>no(Error('Too slow')),ms))])
async function shelf(action, raw, rev) {
  const [db,user] = await within(Promise.all([window.claude.use('db'),window.claude.use('user')]),20000)
  const id = await within(Promise.resolve(user?.id()),10000)
  if (!db || !id) throw Error('No shelf')
  const page = db.doc('data/users/'+id+'/journey')
  const kept = await within(page.get(),15000)
  if (kept.metadata?.fromCache) throw Error('Not confirmed')
  const now = kept.exists ? kept.data() : {rev:0,raw:''}
  if (action !== 'save') return now
  if (now.rev !== rev) return null
  const next = {rev:rev+1,raw}
  await within(page.set(next),15000)
  return next
}
window.Hermanas = {
  get lang(){return lang},
  setLang(next){speak(String(next))},
  get safeX(){return safe('x')},
  get safeY(){return safe('y')},
  get fullscreen(){return full()},
  toggleFullscreen,
  cloud:files.cloud || hosted,
  // The game opens with a small pack and the rest comes in while it is played (src/realm/shelf.gd).
  get packs(){return Object.keys(files.packs || {}).join(',')},
  get opened(){return opened},
  want(names){                      // bring these first; how much of them is here, in percent
    const list = names.split(',').filter(n=>files.packs[n])
    wanted = list.find(n=>left.includes(n)) || ''
    const here = list.reduce((sum,n)=>sum+(arrived[n] || 0),0)
    return stuck ? -1 : Math.min(99,Math.floor(100*here/Math.max(1,list.reduce((sum,n)=>sum+weight(files.packs[n]),0))))
  },
  async transfer(id, action, raw, rev, callback) {
    const done = (code, value='', version=0) => callback(id,code,value,version)
    if (action === 'file') return openFile(done)
    if (!files.cloud && !hosted) return done('error')
    const save = action === 'save'
    const answer = x => done(save?'saved':action==='check'?'ready':x.rev?'load':'empty',x.raw||'',x.rev)
    if (hosted) {
      try {
        const kept = await shelf(action,raw,rev)
        return kept ? answer(kept) : done('conflict')
      } catch { return done('error') }
    }
    try {
      const response = await nativeFetch('/api/journey',{
        method:save?'PUT':'GET',cache:'no-store',credentials:'same-origin',
        signal:AbortSignal.timeout(25000),
        headers:{'X-Hermanas':'1', 'Content-Type':'application/json', 'X-Revision':String(rev)},
        body:save?raw:undefined
      })
      if (response.status === 409) return done('conflict')
      if (!response.ok) return done('error')
      const result = await response.json()
      if (!Number.isSafeInteger(result.rev) || result.rev<0) return done('error')
      answer(result)
    } catch { done('error') }
  }
}
// Every part is named after its contents, so whoever comes back finds the whole game already here.
const SHELF = 'hermanas-parts'
const parts = () => [...Object.values(files.assets || {}),...Object.values(files.packs || {})].flat()
const weight = list => list.reduce((sum,part)=>sum+part.size,0)
let kept
async function cupboard() {
  try { return await (kept ||= caches.open(SHELF)) } catch { return null }
}
async function tidy() {
  try {
    const store = await cupboard(), names = new Set(parts().map(part=>new URL(part.src,location.href).href))
    for (const old of await store.keys()) if (!names.has(old.url)) await store.delete(old)
  } catch {}
}
async function unpack(part, res) {
  let bytes = new Uint8Array(await res.arrayBuffer())
  // Some hosts (itch.io) mark a gzip part as encoded, and then the browser has already unpacked it.
  if (part.gzip && bytes.byteLength !== part.size) {
    bytes = new Uint8Array(await new Response(new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer())
  }
  if (bytes.byteLength !== part.size) throw Error('Incomplete game download')
  return bytes
}
async function chunk(part) {
  const store = await cupboard()
  try {
    const old = await store?.match(part.src)
    if (old) return await unpack(part,old)
  } catch {}
  const res = await nativeFetch(part.src,{signal:AbortSignal.timeout(120000)})
  if (!res.ok) throw Error('Asset unavailable')
  const copy = store && res.clone()
  const bytes = await unpack(part,res)
  if (copy) store.put(part.src,copy).catch(()=>{})
  return bytes
}
const rest = ms => new Promise(done=>setTimeout(done,ms))
async function again(part, times) {
  for (let n = 1;; n++) {
    try { return await chunk(part) } catch (e) {
      if (n >= times) throw e
      await rest(700*n)
    }
  }
}
// Return standard responses to the stock Godot Web preloader.
// Keep only a few small chunks ahead of the reader, including on iPad.
function gameFetch(input, options) {
  const parts = typeof input==='string' && Object.hasOwn(files.assets,input) && files.assets[input]
  if (!parts) return nativeFetch(input,options)
  const queue = []
  let next = 0
  const stream = new ReadableStream({
    async pull(controller) {
      while (queue.length < 4 && next < parts.length) queue.push(again(parts[next++],4).catch(e=>e))
      if (!queue.length) return controller.close()
      const bytes = await queue.shift()
      if (bytes instanceof Error) {
        failed('stopped')
        return controller.error(bytes)
      }
      controller.enqueue(bytes)
    }
  })
  return Promise.resolve(new Response(stream,{headers:{
    'Content-Type':input.endsWith('.wasm')?'application/wasm':'application/octet-stream',
    'Content-Length':String(files.config.fileSizes[input])
  }}))
}
function failed(why) {
  window.fetch = nativeFetch
  byId('splash').hidden = false
  byId('track').hidden = true
  label('again')
  play.onclick = () => location.reload()
  play.hidden = false
  tell(why)
}
// ---------------------------------------------------------------- the packs that come in while the game is played
let engine, arrived = {}, wanted = '', stuck = false
async function pack(name) {
  const list = files.packs[name], whole = new Uint8Array(weight(list))
  arrived[name] = 0
  let at = 0
  const queue = []
  let next = 0
  while (at < whole.length) {
    if (stopped(name)) return false                    // the game stands before another door: that one first
    while (queue.length < 3 && next < list.length) queue.push(again(list[next++],3).catch(e=>e))
    const bytes = await queue.shift()
    if (bytes instanceof Error) throw bytes
    whole.set(bytes,at)
    at += bytes.length
    arrived[name] = at
  }
  await running
  engine.copyToFS('/packs/'+name+'.pck',whole.buffer)
  return true
}
const stopped = name => wanted && wanted !== name && left.includes(wanted)
let left = [], running
async function packs() {
  left = Object.keys(files.packs || {})
  const thrifty = navigator.connection?.saveData       // somebody counts every megabyte: bring only what is asked for
  while (left.length) {
    const name = left.includes(wanted) ? wanted : thrifty && left[0] !== 'start' ? '' : left[0]
    if (!name) { await rest(500); continue }
    try {
      if (await pack(name)) left = left.filter(n=>n!==name)
      stuck = false
    } catch (e) {
      stuck = true
      await rest(4000)
    }
  }
  void tidy()
}
// ---------------------------------------------------------------- the letter
// The game wakes up behind the closed letter as soon as the page is here. Opening it is then a matter of a tap.
let opened = false, ready = false, percent = 0, sounds = []
const Sound = window.AudioContext
if (Sound) window.AudioContext = class extends Sound { constructor(...a){super(...a);sounds.push(this)} }
function show() {
  if (!opened || !ready) return
  byId('splash').hidden = true
  canvas.focus()
}
function wake() {
  if (running) return running
  window.fetch = gameFetch
  engine = new Engine(files.config)
  running = engine.startGame({canvas, onProgress(current,total){
    percent = total ? Math.min(100,Math.floor(current*100/total)) : 0
    if (percent>=100 && !left.length) void packs()     // the line is free: the evening before sleep comes next
    if (opened && play.hidden) bar()
  },onExit:()=>failed('closed')}).then(()=>{
    window.fetch = nativeFetch
    ready = true
    if (!left.length) void packs()
    show()
  })
  running.catch(e=>{
    console.error(e)
    failed('stopped')
  })
  return running
}
function bar() {
  byId('light').style.width = percent+'%'
  if (percent>=100) tell('almost')
  else message.textContent = percent+'%'
}
const able = () => window.WebAssembly && window.DecompressionStream && document.createElement('canvas').getContext('webgl2')
async function start() {
  if (play.hidden) return
  if (!able()) return failed('old')
  play.hidden = true
  opened = true
  for (const s of sounds) s.resume?.().catch?.(()=>{})        // sound is allowed only from a touch
  if (coarse.matches) void immerse(false)      // nothing may cover the opening letter
  byId('tongue').hidden = true
  if (!ready) {
    byId('track').hidden = false
    bar()
  }
  await wake()
  show()
}
play.onclick=start
byId('tongue').onclick=e=>{e.stopPropagation?.();speak(lang==='he'?'en':'he')}
byId('letter').onclick=e=>{if(e.target!==play)play.click()}     // the letter itself opens too
speak(lang,false)
if (!navigator.connection?.saveData && able()) void wake().catch(()=>{})
