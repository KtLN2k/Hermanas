// Use only behind a trusted gateway which strips client identity headers
// and injects the signed-in user's site-scoped ID.
function reply(data,status=200) {
  return Response.json(data,{status,headers:{'cache-control':'private, no-store'}})
}
export default {
  async fetch(request,env) {
    const url=new URL(request.url)
    if(url.pathname!=='/api/journey') return env.ASSETS.fetch(request)
    const owner=request.headers.get('oai-authenticated-user-id')
    if(!owner) return reply({},401)
    if(request.headers.get('x-hermanas')!=='1') return reply({},403)
    if(request.method==='GET') {
      const row=await env.DB.prepare('SELECT revision AS rev,payload AS raw FROM journeys WHERE owner=?').bind(owner).first()
      return reply(row||{rev:0,raw:''})
    }
    if(request.method!=='PUT') return reply({},405)
    const origin=request.headers.get('origin')
    if(origin && origin!==url.origin) return reply({},403)
    if(request.headers.get('content-type')!=='application/json') return reply({},415)
    const rev=request.headers.get('x-revision')
    if(!rev || !/^\d{1,9}$/.test(rev)) return reply({},400)
    if(!request.body || Number(request.headers.get('content-length'))>262144) return reply({},413)
    let total=0
    const parts=[]
    for await(const part of request.body) {
      total+=part.byteLength
      if(total>262144) return reply({},413)
      parts.push(part)
    }
    const raw=await new Blob(parts).text()
    let d
    try{ d=JSON.parse(raw) } catch {return reply({},400)}
    if(d?.v!==3 || typeof d.map!=='string' || !Array.isArray(d.party) || d.party.length!==3 ||
       !Array.isArray(d.gear) || !Array.isArray(d.at) || d.at.length!==2 ||
       !Number.isInteger(d.seals) || !Number.isFinite(d.saved)) return reply({},422)
    const expected=Number(rev)
    const op=expected===0?
      env.DB.prepare('INSERT INTO journeys(owner,revision,payload) VALUES (?,1,?) ON CONFLICT(owner) DO NOTHING').bind(owner,raw):
      env.DB.prepare('UPDATE journeys SET payload=?,revision=revision+1 WHERE owner=? AND revision=?').bind(raw,owner,expected)
    const result=await op.run()
    return result.meta.changes===1?reply({rev:expected+1}):reply({},409)
  }
}
