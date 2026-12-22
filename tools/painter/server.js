// Local art workshop: serves the painter page and saves the PNGs it draws.
const http=require('http'),fs=require('fs'),path=require('path');
const root=__dirname,proj=path.resolve(root,'../..');
const T={'.html':'text/html; charset=utf-8','.js':'text/javascript; charset=utf-8','.png':'image/png','.webp':'image/webp','.json':'application/json'};
function safe(base,p){const f=path.resolve(base,'.'+path.posix.normalize('/'+p));return f===base||f.startsWith(base+path.sep)?f:null;}
http.createServer((q,r)=>{
  const u=new URL(q.url,'http://localhost'),p=decodeURIComponent(u.pathname);
  if(q.method==='POST'&&p.startsWith('/save/')){
    const rel=p.slice(6);
    if(!/^(art\/world|art\/ui|art\/realm\/(?:map|arena|furn|ui|rig|sis)|tools\/painter\/out)\/[\w\-]+\.(png|json|webp)$/.test(rel)){r.writeHead(403);return r.end('no');}
    const f=safe(proj,rel),b=[];q.on('data',c=>b.push(c));q.on('end',()=>{fs.mkdirSync(path.dirname(f),{recursive:true});fs.writeFileSync(f,Buffer.concat(b));r.end('ok');});return;
  }
  const f=p.startsWith('/art/')||p.startsWith('/data/')?safe(proj,p):p==='/kinds.js'?path.join(proj,'tools/realm/kinds.js'):safe(root,p==='/'?'index.html':p);
  if(!f||!fs.existsSync(f)||fs.statSync(f).isDirectory()){r.writeHead(404);return r.end('404');}
  r.writeHead(200,{'content-type':T[path.extname(f)]||'application/octet-stream','cache-control':'no-store'});fs.createReadStream(f).pipe(r);
}).listen(4173,'127.0.0.1',()=>console.log('painter on 4173'));
