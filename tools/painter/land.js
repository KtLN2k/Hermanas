// Paints a whole region: ground, paths, water, cliffs, then works out where feet can go.
import {mk,rng,save,saveJSON} from './lib.js';
import {S,INK,RAMP,rgb,mix,poly,ink,soft,shadow} from './brush.js';
import {bloom,tuft} from './props.js';
const NS=256,NT=(()=>{const R=rng(77),a=new Float32Array(NS*NS);for(let i=0;i<a.length;i++)a[i]=R();return a;})();
const nz=(x,y)=>{const X=Math.floor(x),Y=Math.floor(y);let u=x-X,v=y-Y;u=u*u*(3-2*u);v=v*v*(3-2*v);const a=X&255,b=(X+1)&255,c=(Y&255)*NS,d=((Y+1)&255)*NS;return(NT[c+a]*(1-u)+NT[c+b]*u)*(1-v)+(NT[d+a]*(1-u)+NT[d+b]*u)*v;};
const fbm=(x,y)=>nz(x,y)*.55+nz(x*2.1+9,y*2.1+4)*.28+nz(x*4.3+3,y*4.3+7)*.17;
const hs=(x,y)=>{let n=Math.imul(x,374761393)+Math.imul(y,668265263)|0;n=Math.imul(n^n>>>13,1274126177);return((n^n>>>16)>>>0)/4294967296;};
const cell={e:0,id:0,u:0,v:0};
function cob(x,y,cw,ch){const X=Math.floor(x/cw),Y=Math.floor(y/ch);let a=9,b=9;for(let j=-1;j<2;j++)for(let i=-1;i<2;i++){const h=hs(X+i,Y+j),k=hs(X+i+91,Y+j+37),u=(X+i+.15+h*.7+(Y+j&1)*.25)-x/cw,v=(Y+j+.2+k*.6)-y/ch,d=u*u+v*v;if(d<a){b=a;a=d;cell.id=h*.6+k*.4;cell.u=u;cell.v=v;}else if(d<b)b=d;}cell.e=Math.sqrt(b)-Math.sqrt(a);return cell;}
export const spline=(g,p)=>{g.beginPath();g.moveTo(...p[0]);for(let i=1;i<p.length-1;i++){const m=i===p.length-2?p[i+1]:[(p[i][0]+p[i+1][0])/2,(p[i][1]+p[i+1][1])/2];g.quadraticCurveTo(...p[i],...m);}if(p.length===2)g.lineTo(...p[1]);};
export async function land(cfg){
 const{W,H,name}=cfg,w=W*S|0,h=H*S|0,R=rng(cfg.seed||5),log=[];
 const mask=(draw,blur=0)=>{const c=mk(w,h),g=c.getContext('2d');g.scale(S,S);g.strokeStyle=g.fillStyle='#fff';g.lineCap=g.lineJoin='round';draw(g);let k=c;if(blur){k=mk(w,h);const q=k.getContext('2d');q.filter=`blur(${blur*S}px)`;q.drawImage(c,0,0);}const d=k.getContext('2d',{willReadFrequently:true}).getImageData(0,0,w,h).data,o=new Uint8Array(w*h);for(let i=0;i<o.length;i++)o[i]=d[i*4+3];return o;};
 const lines=(g,a)=>{for(const[p,t]of a||[]){g.lineWidth=t;spline(g,p);g.stroke();}},blobs=(g,a)=>{for(const[x,y,rx,ry]of a||[]){g.beginPath();g.ellipse(x,y,rx,ry,0,0,7);g.fill();}},polys=(g,a)=>{for(const p of a||[]){soft(g,p);g.fill();}};
 const wat=mask(g=>{lines(g,cfg.rivers);blobs(g,cfg.lakes);polys(g,cfg.seas);if(cfg.dry){g.globalCompositeOperation='destination-out';blobs(g,cfg.dry.blobs);polys(g,cfg.dry.polys);lines(g,cfg.dry.lines);}},7),deep=mask(g=>{lines(g,cfg.rivers);blobs(g,cfg.lakes);polys(g,cfg.seas);if(cfg.dry){g.globalCompositeOperation='destination-out';blobs(g,cfg.dry.blobs);polys(g,cfg.dry.polys);lines(g,cfg.dry.lines);}},26),
  pth=mask(g=>{lines(g,cfg.paths);blobs(g,cfg.yards);},7),ter=(cfg.terraces||[]).map(t=>({m:mask(g=>{poly(g,t.p);g.fill();}),h:t.h*S,last:new Float32Array(w).fill(-1e6)}));
 const cls=new Uint8Array(w*h),dep=new Uint8Array(w*h),bank=(cfg.bank??24)*S,dry=new Float32Array(w).fill(-1e6),under=new Float32Array(w).fill(-1e6);
 const out=mk(w,h),g=out.getContext('2d',{willReadFrequently:true}),I=g.createImageData(w,h),d=I.data;
 const C=a=>a.map(rgb),G=C(cfg.grass),Pc=C(cfg.path),Wc=C(cfg.water||['#0f5d7c','#1b87a0','#37b3b9','#8fe0d2']),F=C(cfg.rock||RAMP.stone),B=C(cfg.bankRamp||cfg.rock||RAMP.stone),ik=rgb(INK),foam=rgb(cfg.foam||'#e9fbf2'),hue=rgb(cfg.hue||'#d9d36a');
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){
  const i=y*w+x,X=x/S,Y=y/S,n1=nz(X/17,Y/17)-.5,n2=nz(X/17+40,Y/17+80)-.5;let c=0,D=0;
  for(const t of ter){const sx=Math.max(0,Math.min(w-1,x+n1*16|0)),sy=Math.max(0,Math.min(h-1,y+n2*10|0));if(t.m[sy*w+sx]>127)t.last[x]=y;else if(y-t.last[x]<t.h){c=4;D=(y-t.last[x])/t.h*255;}}
  if(c!==4){const q=wat[i]/255+(n1+n2)*.22;if(q>.5){if(y-dry[x]<bank){c=3;D=(y-dry[x])/bank*255;}else c=2;}else{dry[x]=y;if(pth[i]/255+(n1*.5+n2*.5+(hs(x>>2,y>>2)-.5)*.16)*.62>.5)c=1;}}else{under[x]=y;dry[x]=y;}
  if(c<2&&y-under[x]<15*S)D=255-(y-under[x])/(15*S)*255;
  cls[i]=c;dep[i]=D;}
 const set=(i,c,m=1,add=0)=>{i*=4;d[i]=c[0]*m+add;d[i+1]=c[1]*m+add;d[i+2]=c[2]*m+add;d[i+3]=255;},bl=(i,c,t)=>{i*=4;d[i]+=(c[0]-d[i])*t;d[i+1]+=(c[1]-d[i+1])*t;d[i+2]+=(c[2]-d[i+2])*t;};
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){const i=y*w+x,X=x/S,Y=y/S,c=cls[i],dz=(hs(x,y)-.5),e=dep[i]/255;
  if(c===0){if(cfg.tile){const k=cob(X,Y,cfg.tile[0],cfg.tile[1]),v=fbm(X/210+3,Y/150)*1.25+(k.id-.5)*.75;set(i,G[Math.max(0,Math.min(3,v*4|0))]);if(k.e<.085)bl(i,G[0],.75);else if(k.e<.2&&k.v>0)bl(i,[255,244,214],.2);}
   else{const v=(fbm(X/190+3,Y/130)-.5)*1.75+.5+dz*.1;set(i,G[Math.max(0,Math.min(3,v*4|0))]);const t=fbm(X/310+50,Y/240+9);if(t>.56)bl(i,hue,Math.min(.3,(t-.56)*2.4));}
   if(e>0)bl(i,[36,30,78],e*.42);}
  else if(c===1){if(cfg.pave){const k=cob(X,Y,cfg.pave[0],cfg.pave[1]);set(i,Pc[Math.max(0,Math.min(3,(k.id*2.6+nz(X/70,Y/60)*1.4)|0))]);if(k.e<.1)bl(i,Pc[0],.8);else if(k.e<.22&&k.v>0)bl(i,[255,246,220],.28);}else{const v=(fbm(X/85+8,Y/48+3)-.5)*1.6+.52+dz*.13;set(i,Pc[Math.max(0,Math.min(3,v*4|0))]);}if(e>0)bl(i,[36,30,78],e*.4);}
  else if(c===2){const q=Math.max(0,Math.min(1,(deep[i]/255-.5)*2.1)),v=q*2.6+(fbm(X/80,Y/40)-.5)*1.1,k=3-Math.max(0,Math.min(2.99,v));const a=Math.floor(k),f=k-a;set(i,Wc[a]);bl(i,Wc[Math.min(3,a+1)],f>.5?.55:0);
   const z=cob(X+Math.sin(Y/19)*6,Y+Math.sin(X/23)*4,54,25);if(z.e<.055)bl(i,foam,cfg.void?0:.2*(1-q*.35));if(cfg.void&&hs(x>>1,y>>1)>.9985)bl(i,[255,246,210],.95);}
  else{const b=c===3,k=b?cob(X,Y,19,12):cob(X,Y,34,22),r=b?B:F,t=Math.max(1,Math.min(4.9,(b?2.2:2.9)+(k.id-.5)*2.1-e*1.25+(k.v>.12?.7:0)-(k.u<-.18?.5:0)));set(i,r[t|0]);if(k.e<.1)bl(i,r[0],.88);if(nz(X/34,Y/24)>.69-(1-e)*.16)bl(i,rgb(cfg.moss||'#577a35'),.55);if(b&&e>.8)bl(i,[16,52,78],.55);bl(i,[42,26,74],e*.34);}
 }
 // ink where one material meets another
 const at=(x,y)=>x<0||y<0||x>=w||y>=h?255:cls[y*w+x];
 for(let y=0;y<h;y++)for(let x=0;x<w;x++){const i=y*w+x,c=cls[i];
  if(c<2){let f=0;for(let k=1;k<8&&!f;k++)if(at(x,y+k)>2&&at(x,y+k)<9)f=k;if(f){if(f<3)bl(i,ik,.85);else bl(i,[246,240,160],.42);continue;}
   let s=0;for(let k=1;k<4&&!s;k++)if(at(x-k,y)===2||at(x+k,y)===2||at(x,y-k)===2||at(x,y+k)===2)s=k;if(s)bl(i,cfg.void?ik:[64,52,52],.8);
   else if(c===1&&!cfg.pave){for(let k=1;k<4;k++)if(at(x,y-k)===0||at(x-k,y)===0){bl(i,Pc[0],.65);break;}}}
  else if(c===2){let s=0;for(let k=1;k<9&&!s;k++)if(at(x-k,y)<2||at(x+k,y)<2||at(x,y-k)<2||at(x,y+k)<2||at(x,y-k)===3)s=k;if(s&&!cfg.void)bl(i,foam,s<5?.85:s>6?.5:0);}
  else if(at(x,y-1)<2||at(x,y-2)<2||at(x,y-5)<2)bl(i,ik,.6);else if(at(x-2,y)<2||at(x+2,y)<2)bl(i,ik,.8);}
 g.putImageData(I,0,0);g.scale(S,S);g.lineCap=g.lineJoin='round';
 const K=(x,y)=>at(Math.round(x*S),Math.round(y*S)),gr=cfg.blades||['#2f6a43','#4d8c48','#8dc158','#bada70'];
 if(!cfg.tile)for(let i=0;i<W*H/210;i++){const x=R()*W,y=R()*H;if(K(x,y)||K(x,y-6)>2)continue;const t=fbm(x/60,y/60);if(t<.38)continue;g.strokeStyle=gr[Math.min(3,(t*1.3+R()*.9-.3)*4*.8|0)]||gr[1];g.lineWidth=1.25;g.globalAlpha=.85;g.beginPath();const l=4+R()*5;g.moveTo(x-2.5,y);g.lineTo(x-4,y-l*.8);g.moveTo(x,y);g.lineTo(x+(R()-.5)*2,y-l);g.moveTo(x+2.5,y);g.lineTo(x+4.5,y-l*.75);g.stroke();}
 g.globalAlpha=1;
 for(let x=4;x<W;x+=6.5)for(let y=10;y<H;y+=4){const a=K(x,y),b=K(x,y+4);if(a<2&&b>2&&b<9&&!cfg.tile){tuft(g,R,x+R()*4,y+8+R()*4,8+R()*7,RAMP[cfg.lip||'green'],5);}}
 if(!cfg.tile||cfg.weeds)for(let i=0;i<W*H/(cfg.weeds||15000);i++){const x=R()*W,y=R()*H;if(K(x,y)===0&&K(x,y-18)===0)tuft(g,R,x,y,11+R()*9,RAMP[cfg.lip||'green'],7);}
 for(let i=0;i<(cfg.flowers??75);i++){const x=R()*W,y=R()*H,col=cfg.bloom[R()*cfg.bloom.length|0];for(let j=0,n=4+R()*8;j<n;j++){const a=x+(R()-.5)*90,b=y+(R()-.5)*46;if(K(a,b)===0&&K(a,b+9)===0&&K(a,b-9)===0){g.strokeStyle=RAMP.green[2];g.lineWidth=1.6;g.beginPath();g.moveTo(a,b+7);g.lineTo(a,b);g.stroke();bloom(g,a,b,2.9+R()*1.9,col);}}}
 for(let i=0;i<W*H/5200;i++){const x=R()*W,y=R()*H;if(K(x,y)!==1||cfg.pave)continue;const r=2+R()*4.4;g.fillStyle=mix(cfg.path[0],INK,.3);g.beginPath();g.ellipse(x+.8,y+1.6,r*1.3,r*.85,0,0,7);g.fill();g.fillStyle=cfg.path[3];g.beginPath();g.ellipse(x,y,r*1.15,r*.7,0,0,7);g.fill();}
 if(cfg.lilies)for(let i=0;i<cfg.lilies;i++){const x=R()*W,y=R()*H;let ok=1;for(const[a,b]of[[0,0],[28,0],[-28,0],[0,16],[0,-34]])if(K(x+a,y+b)!==2)ok=0;if(!ok)continue;for(let j=0;j<3;j++){const a=x+(R()-.5)*34,b=y+(R()-.5)*18,r=7+R()*6;g.fillStyle='rgba(8,48,74,.5)';g.beginPath();g.ellipse(a+2,b+3,r*1.25,r*.7,0,0,7);g.fill();g.beginPath();g.moveTo(a,b);g.ellipse(a,b,r*1.25,r*.7,0,.5,6.1);g.closePath();g.fillStyle=RAMP.green[3+(j&1)];g.fill();ink(g,1.3,RAMP.green[1]);}if(R()<.6)bloom(g,x,y-3,6,'#f08fb8');}
 cfg.paint?.(g,{R,K});
 // props: hand-placed first, then scattered where they neither block a path nor hide a story point
 const list=[...cfg.props],pts=cfg.points,defs=cfg.defs,near=(x,y,r)=>pts.some(p=>Math.hypot(p[0]-x,(p[1]-y)*1.3)<r),hides=(x,y,q)=>q.h>170&&pts.some(p=>Math.abs(p[0]-x)<q.w*.42&&p[1]<y-q.h*.36&&p[1]>y-q.h*.96);
 const clear=(x,y,r)=>{for(let a=0;a<8;a++)if(K(x+Math.cos(a*.785)*r,y+Math.sin(a*.785)*r*.55)!==0)return false;return K(x,y)===0;};
 for(const s of cfg.scatter){let n=0;for(let t=0;t<s.n*60&&n<s.n;t++){const[a,b,c,e]=s.area||[0,0,W,H],x=a+R()*(c-a),y=b+R()*(e-b),id=s.ids[R()*s.ids.length|0],q=defs[id];if(!clear(x,y,s.r||30)||near(x,y,s.keep||85)||(!s.over&&hides(x,y,q)))continue;if(list.some(p=>Math.hypot(p[1]-x,(p[2]-y)*1.6)<(s.gap||90)+(defs[p[0]].foot?170:0)))continue;list.push([id,x|0,y|0,q.foot||q.noflip?0:R()<.5?1:0]);n++;if(s.group)for(let j=0,m=1+R()*s.group|0;j<m;j++){const a=x+(R()-.5)*150,b=y+(R()-.5)*70,k=s.ids[R()*s.ids.length|0];if(clear(a,b,24)&&!near(a,b,s.keep||85)&&!list.some(p=>Math.hypot(p[1]-a,(p[2]-b)*1.6)<46))list.push([k,a|0,b|0,R()<.5?1:0]);}}log.push(s.ids[0]+':'+n);}
 g.save();g.globalCompositeOperation='multiply';for(const[id,x,y,f]of list){const q=defs[id];if(q.flat)continue;if(q.foot){g.save();g.translate(x,y);poly(g,q.foot.map(p=>[p[0]*(f?-1:1)+(p[0]>0?58:8),p[1]+20]));g.filter=`blur(${5*S}px)`;g.fillStyle='rgba(58,44,104,.62)';g.fill();g.restore();}else{const r=q.sh||q.w*.36;shadow(g,x+r*.22,y+r*.07,r,r*(q.h>170?.46:.36),.5);}}g.restore();
 // light falling through the crowns, darker rim
 g.save();g.globalCompositeOperation='soft-light';for(let i=0;i<(cfg.sun??26);i++){const x=R()*W,y=R()*H,r=60+R()*150;shadowLight(g,x,y,r,cfg.sunCol||'255,236,160');}g.restore();
 g.save();g.globalCompositeOperation='multiply';for(const[x0,y0,x1,y1]of[[0,0,W*.13,0],[W,0,W*.87,0],[0,0,0,H*.2],[0,H,0,H*.87]]){const q=g.createLinearGradient(x0,y0,x1,y1);q.addColorStop(0,cfg.rim||'rgba(70,62,128,.6)');q.addColorStop(1,'rgba(255,255,255,0)');g.fillStyle=q;g.fillRect(0,0,W,H);}g.restore();
 // where feet may go
 const Z=12,nx=Math.ceil(W/Z),ny=Math.ceil(H/Z),sol=new Uint8Array(nx*ny),inside=(p,x,y)=>{let c=false;for(let i=0,j=p.length-1;i<p.length;j=i++)if(p[i][1]>y!==p[j][1]>y&&x<(p[j][0]-p[i][0])*(y-p[i][1])/(p[j][1]-p[i][1])+p[i][0])c=!c;return c;};
 const[mx0,my0,mx1,my1]=cfg.bounds||[.1*W,.2*H,.905*W,.9*H];
 for(let j=0;j<ny;j++)for(let i=0;i<nx;i++){const x=(i+.5)*Z,y=(j+.5)*Z;let s=x<mx0||x>mx1||y<my0||y>my1||K(x,y)>1;if(s&&cfg.open?.some(p=>inside(p,x,y)))s=false;if(!s)for(const[id,a,b,f]of list){const q=defs[id];if(q.foot?inside(q.foot.map(p=>[p[0]*(f?-1:1),p[1]]),x-a,y-b):q.solid&&Math.hypot(x-a,(y-b)*1.8)<q.solid){s=true;break;}}if(cfg.block?.some(p=>inside(p,x,y)))s=true;sol[j*nx+i]=s?1:0;}
 const walls=[],open={};for(let j=0;j<ny;j++){const row={};for(let i=0;i<nx;){if(!sol[j*nx+i]){i++;continue;}let e=i;while(e<nx&&sol[j*nx+e])e++;const k=i+'_'+e;if(open[k]){open[k][3]+=Z;row[k]=open[k];}else{row[k]=[i*Z,j*Z,(e-i)*Z,Z];walls.push(row[k]);}i=e;}for(const k in open)delete open[k];Object.assign(open,row);}
 for(const p of pts){const i=p[0]/Z|0,j=p[1]/Z|0;if(sol[j*nx+i])log.push('BLOCKED '+p.join(','));}
 if(cfg.rivers||cfg.lakes||cfg.seas){const m=mk(W/2,H/2),q=m.getContext('2d'),J=q.createImageData(m.width,m.height);for(let y=0;y<m.height;y++)for(let x=0;x<m.width;x++){const i=Math.min(h-1,y*2*S|0)*w+Math.min(w-1,x*2*S|0),o=(y*m.width+x)*4;J.data[o]=deep[i];J.data[o+1]=J.data[o+2]=255;J.data[o+3]=cls[i]===2&&!cfg.open?.some(p=>inside(p,x*2,y*2))?255:0;}q.putImageData(J,0,0);await save(m,`art/world/${name}_water.png`);}
 list.sort((a,b)=>a[2]-b[2]);
 const used=new Set(list.map(p=>p[0]));for(const id of used)await save(defs[id].c,`art/world/${cfg.lib||name}_${id}.png`);
 const b=await new Promise(r=>out.toBlob(r,'image/webp',.93));await fetch(`/save/art/world/${name}_ground.webp`,{method:'POST',body:b});
 await saveJSON({size:[W,H],walls,props:list,lib:cfg.lib||name,water:!!(cfg.rivers||cfg.lakes||cfg.seas),void:!!cfg.void,defs:Object.fromEntries([...used].map(id=>{const q=defs[id];return[id,{w:q.w,h:q.h,ax:q.ax,ay:q.ay,sway:q.sway||0}];})),move:cfg.move||{}},`art/world/${name}.json`);
 // composite for review
 const v=mk(W*.8,H*.8),q=v.getContext('2d');q.scale(.8,.8);q.drawImage(out,0,0,W,H);const im=new Image();im.src='/art/world/idle0.png';await im.decode();const all=[...list.map(p=>[p[2],()=>{const z=defs[p[0]];q.save();q.translate(p[1],p[2]);if(p[3])q.scale(-1,1);q.drawImage(z.c,-z.ax,-z.ay,z.w,z.h);q.restore();}]),...(cfg.stand||[]).map(p=>[p[1],()=>q.drawImage(im,0,0,240,300,p[0]-80,p[1]-181,160,200)])].sort((a,b)=>a[0]-b[0]);all.forEach(a=>a[1]());
 if(cfg.showPoints)for(const p of pts){q.fillStyle='#ff00ff';q.fillRect(p[0]-4,p[1]-4,8,8);}
 await save(v,`tools/painter/out/${name}.png`);{const m=mk(1100,1100*H/W);m.getContext('2d').drawImage(v,0,0,m.width,m.height);const b=await new Promise(r=>m.toBlob(r,'image/webp',.9));await fetch(`/save/art/world/${name}_map.webp`,{method:'POST',body:b});}
 document.body.append(Object.assign(document.createElement('pre'),{textContent:'LOG '+log.join(' | ')+' walls '+walls.length+' props '+list.length}));
}
function shadowLight(g,x,y,r,c){const q=g.createRadialGradient(x,y,0,x,y,r);q.addColorStop(0,`rgba(${c},.6)`);q.addColorStop(1,`rgba(${c},0)`);g.save();g.translate(0,y*.4);g.scale(1,.6);g.fillStyle=q;g.fillRect(x-r,y-r,2*r,2*r);g.restore();}
export function stairs(g,x,y,w,h,ramp,n=5){const s=h/n;for(let i=0;i<n;i++){const yy=y+i*s;g.fillStyle=ramp[4];g.fillRect(x,yy,w,s*.55);g.fillStyle=ramp[2];g.fillRect(x,yy+s*.55,w,s*.45);g.strokeStyle=INK;g.lineWidth=1.5;g.strokeRect(x,yy,w,s);g.strokeStyle=ramp[5];g.beginPath();g.moveTo(x+3,yy+2.2);g.lineTo(x+w-3,yy+2.2);g.stroke();for(let k=1;k<4;k++){g.strokeStyle=ramp[1];g.lineWidth=1.2;const a=x+w*(k/4)+((i*37)%17)-8;g.beginPath();g.moveTo(a,yy+1);g.lineTo(a,yy+s);g.stroke();}}for(const a of[x-13,x+w-3]){g.fillStyle=ramp[3];g.beginPath();g.roundRect(a,y-12,16,h+18,5);g.fill();ink(g,2.4);g.fillStyle=ramp[5];g.fillRect(a+3,y-9,4,h+10);}}
export function bridge(g,R,x,y,w,h,ramp=RAMP.wood){g.save();g.globalCompositeOperation='multiply';g.fillStyle='rgba(30,40,90,.55)';g.fillRect(x+44,y+h,w-88,22);g.restore();const n=Math.round(w/17),arc=t=>-Math.sin(t*Math.PI)*13;for(let i=0;i<n;i++){const a=x+i*w/n,o=arc((i+.5)/n),k=[2,3,3,4][R()*4|0];g.fillStyle=ramp[k];g.beginPath();g.roundRect(a,y+o+(R()-.5)*4,w/n-.6,h+(R()-.5)*5,2.5);g.fill();ink(g,1.8);g.strokeStyle=ramp[Math.max(0,k-2)];g.lineWidth=1;g.beginPath();g.moveTo(a+5,y+o+8+R()*20);g.lineTo(a+5+(R()-.5)*3,y+o+h*.8);g.stroke();g.fillStyle=ramp[0];for(const q of[9,h-9]){g.beginPath();g.arc(a+w/n/2,y+o+q,1.7,0,7);g.fill();}}}
