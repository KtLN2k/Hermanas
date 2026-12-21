// Takes the sisters' painted layers apart into the pieces of a jointed figure: head, crown, body, sleeves, legs,
// boots, cape and hands. Sharp pixels come from the large pictures; what they hide comes from the small layers.
import {mk,img} from './lib.js';
import {put} from './ground.js';
const ORDER=['cape','pants','boots','tunic','weapon','gloves','head','crown'];
export const CW=176,CH=208,OX=88;
// joints of the standing picture, in layer pixels: shoulder half width, shoulder height, side-view shoulder, arm, leg
export const J=[
 {sx:16.4,sy:81.4,ey:84,up:20,fo:17,ra:6.2,pad:8.4,hx:9.5,hy:111.5,kn:143,an:171.5,rl:9.6,el:[63.3,100.4],wl:[63,115],er:[114,98.5],wr:[121,103],tor:127},
 {sx:15.2,sy:91,ey:93,up:19,fo:15.5,ra:5.8,pad:7.6,hx:9,hy:118,kn:147,an:173,rl:9.1,el:[62.7,108.6],wl:[61,116.7],er:[112.3,108.6],wr:[114.9,116.4],tor:130},
 {sx:13.2,sy:115.4,ey:117.9,up:15.3,fo:13.4,ra:5.5,pad:7.3,hx:7.5,hy:135.5,kn:157,an:175.5,rl:7.7,el:[69,130.5],wl:[69.5,139],er:[110.5,127.5],wr:[118.5,132],tor:148}];
const D=c=>c.getContext('2d',{willReadFrequently:true});
const data=c=>D(c).getImageData(0,0,c.width,c.height);
const from=(d)=>{const c=mk(d.width,d.height);D(c).putImageData(d,0,0);return c;};
export async function load(w,s){const o={};for(const p of ORDER){const k=p==='head'?`${w}/head`:`${w}/${s}_${p}`;o[p]=[await img(`/art/realm/hero/${k}.webp`),await(await fetch(`/art/realm/hero/${k}.json`)).json()];}o.hd=await img(`/art/realm/hd/${w}_${s}.webp`);return o;}
export function lay(o,p,a,d,f){const c=mk(CW,CH),[im,r]=o[p],i=(a*64+d*8+f)*6;if(r[i+2])D(c).drawImage(im,r[i],r[i+1],r[i+2],r[i+3],r[i+4],r[i+5],r[i+2],r[i+3]);return c;}
const up=c=>{const o=mk(CW*2,CH*2),g=D(o);g.imageSmoothingEnabled=true;g.imageSmoothingQuality='high';g.drawImage(c,0,0,CW*2,CH*2);return o;};
const hdcell=(o,d)=>{const c=mk(352,416);D(c).drawImage(o.hd,d%4*352,(d/4|0)*416,352,416,0,0,352,416);return c;};
const clear=(dt,n=.5)=>{for(let i=3;i<dt.data.length;i+=4){let a=dt.data[i]/255;a=Math.min(1,Math.max(0,(a-.5)*1.55+.5));dt.data[i]=a*255;}return dt;};
// one layer at double size: painted from the large picture where nothing covers it
export function sharp(o,p,d,above){const base=data(up(lay(o,p,0,d,0))),hd=data(hdcell(o,d)),cov=new Float32Array(352*416);for(const q of above){const a=data(up(lay(o,q,0,d,0))).data;for(let i=0;i<cov.length;i++)cov[i]=Math.max(cov[i],a[i*4+3]);}
 const hid=new Uint8Array(cov.length);for(let y=2;y<414;y++)for(let x=2;x<350;x++){const i=y*352+x;if(cov[i]>6){for(let v=-1;v<=1;v++)for(let u=-1;u<=1;u++)hid[i+v*352+u]=1;}}
 const b=base.data,h=hd.data,solid=new Uint8Array(cov.length);for(let i=0;i<cov.length;i++)solid[i]=b[i*4+3]>250?1:0;
 for(let y=2;y<414;y++)for(let x=2;x<350;x++){const i=y*352+x;if(hid[i]||b[i*4+3]<90)continue;if(h[i*4+3]>200&&solid[i]&&solid[i-1]&&solid[i+1]&&solid[i-352]&&solid[i+352]){for(let k=0;k<3;k++)b[i*4+k]=h[i*4+k];}}
 return {d:clear(base),hid};}

// where the tunic picture sits on each sister: top, height, width from the front, width from the side
const BODY=[[72.3,54.2,47.4,31.8],[82.1,47.4,40.3,26.8],[108.1,39.6,38.5,26.2]];
const INK='#34141f';
async function icon(w,s,k){const im=await img(`/art/realm/gear/${w}_${s}_${k}.webp`),c=mk(im.width,im.height);D(c).drawImage(im,0,0);return c;}
function bounds(c,t=60){const q=data(c),b=[9999,9999,0,0];for(let y=0;y<c.height;y++)for(let x=0;x<c.width;x++)if(q.data[(y*c.width+x)*4+3]>t){b[0]=Math.min(b[0],x);b[1]=Math.min(b[1],y);b[2]=Math.max(b[2],x+1);b[3]=Math.max(b[3],y+1);}return[b[0],b[1],Math.max(1,b[2]-b[0]),Math.max(1,b[3]-b[1])];}
// separate blobs of a picture, largest first
function blobs(c){const q=data(c),w=c.width,h=c.height,id=new Int32Array(w*h),out=[];let n=0;for(let i=0;i<w*h;i++){if(id[i]||q.data[i*4+3]<90)continue;n++;const st=[i],px=[];id[i]=n;while(st.length){const a=st.pop();px.push(a);const x=a%w,y=a/w|0;for(const[u,v]of[[1,0],[-1,0],[0,1],[0,-1]]){const X=x+u,Y=y+v;if(X<0||Y<0||X>=w||Y>=h)continue;const b=Y*w+X;if(!id[b]&&q.data[b*4+3]>=90){id[b]=n;st.push(b);}}}out.push([px,n]);}
 out.sort((a,b)=>b[0].length-a[0].length);return out.map(([px,m])=>{const o=new ImageData(w,h),near=new Uint8Array(w*h);for(const a of px)for(let v=-1;v<=1;v++)for(let u=-1;u<=1;u++){const b=a+v*w+u;if(b>=0&&b<w*h&&(id[b]===m||id[b]===0))near[b]=1;}for(let i=0;i<w*h;i++)if(near[i])for(let k=0;k<4;k++)o.data[i*4+k]=q.data[i*4+k];return from(o);});}
const pieces=()=>{const L={};return{L,add(name,c,px,py,k){if(k>3.1){const q=2.8/k,e=mk(c.width*q,c.height*q),h=D(e);h.imageSmoothingQuality='high';h.drawImage(c,0,0,e.width,e.height);c=e;px*=q;py*=q;k=2.8;}const b=bounds(c,8),o=mk(b[2]+2,b[3]+2);D(o).drawImage(c,-b[0]+1,-b[1]+1);L[name]=[o,px-b[0]+1,py-b[1]+1,k];}};};
// cut a straight capsule out of a double-size picture and stand it upright; pivot is the first joint
function limb(src,a,b,r,len){const k=2,W=Math.ceil((r*2+3)*k),H=Math.ceil((len+r*2+3)*k),o=mk(W,H),g=D(o),L=Math.hypot(b[0]-a[0],b[1]-a[1]),an=Math.atan2(b[1]-a[1],b[0]-a[0])-Math.PI/2,sc=len/L;
 g.save();g.beginPath();g.arc(W/2,(r+1.5)*k,(r+.2)*k,Math.PI,0);g.lineTo(W/2+(r+.2)*k,(r+1.5+len)*k);g.arc(W/2,(r+1.5+len)*k,(r+.2)*k,0,Math.PI);g.closePath();g.clip();g.imageSmoothingQuality='high';
 g.translate(W/2,(r+1.5)*k);g.scale(1,sc);g.rotate(-an);g.translate(-a[0]*k,-a[1]*k);g.drawImage(src,0,0);g.restore();return[o,W/2,(r+1.5)*k];}
// a plain sleeve grown from one cross cut of the real one
function sleeve(src,a,b,r,len,t=.56){const q=data(src),k=2,n=Math.ceil(r*k)+1,dx=b[0]-a[0],dy=b[1]-a[1],L=Math.hypot(dx,dy),nx=-dy/L,ny=dx/L,pr=[];for(let i=-n;i<=n;i++){const c=[0,0,0];let m=0;for(const u of[-.06,-.03,0,.03,.06]){const x=Math.round((a[0]+dx*(t+u))*k+nx*i),y=Math.round((a[1]+dy*(t+u))*k+ny*i),z=(y*q.width+x)*4;if(q.data[z+3]>120){for(let j=0;j<3;j++)c[j]+=q.data[z+j];m++;}}pr.push(m?c.map(v=>v/m):null);}
 const W=n*2+3,H=Math.ceil((len+r*2)*k)+3,o=new ImageData(W,H),cx=n+1,y0=r*k+1,y1=y0+len*k;for(let y=0;y<H;y++)for(let x=0;x<W;x++){const e=y<y0?y0-y:y>y1?y-y1:0,u=x-cx,di=Math.hypot(u,e);if(di>r*k+.6)continue;let c=pr[Math.round(Math.sign(u||1)*Math.min(di,r*k))+n]||pr[n]||[60,60,90];const ed=Math.max(0,(di-(r*k-2.2))/2.2);const z=(y*W+x)*4;for(let j=0;j<3;j++)o.data[z+j]=c[j]*(1-Math.min(1,ed)*.75)+[52,20,31][j]*Math.min(1,ed)*.75;o.data[z+3]=255*Math.min(1,Math.max(0,r*k+.6-di));}
 return[from(o),cx,y0];}
const hex=c=>`rgb(${c.map(v=>Math.max(0,Math.min(255,Math.round(v)))).join(',')})`;
// a closed hand: four fingers wrapped round an upright handle, thumb across the top
function fist(col,back){const k=3,z=4,u=k*z,c=mk(16*u,16*u),g=D(c);g.scale(u,u);g.translate(8,8);g.lineJoin=g.lineCap='round';const lt=hex(col.map(v=>v*1.13+12)),md=hex(col),dk=hex(col.map(v=>v*.72));
 g.fillStyle=INK;g.beginPath();g.roundRect(-5.5,-5.9,11,11.8,4.6);g.fill();
 const q=g.createLinearGradient(-5,-5,5,5);q.addColorStop(0,hex(back.map(v=>v*1.15+8)));q.addColorStop(1,hex(back.map(v=>v*.8)));g.fillStyle=q;g.beginPath();g.roundRect(-4.6,-5,9.2,10,3.8);g.fill();
 for(let i=0;i<4;i++){const y=-3.75+i*2.5,x0=-.9+Math.abs(i-1.2)*.35;const f=g.createLinearGradient(0,y-1.2,0,y+1.2);f.addColorStop(0,lt);f.addColorStop(.6,md);f.addColorStop(1,dk);g.fillStyle=INK;g.beginPath();g.roundRect(x0-.45,y-1.55,6.0-x0,3.1,1.5);g.fill();g.fillStyle=f;g.beginPath();g.roundRect(x0,y-1.12,5.05-x0,2.24,1.1);g.fill();}
 g.save();g.translate(-1.2,-3.1);g.rotate(.5);g.fillStyle=INK;g.beginPath();g.roundRect(-2.6,-1.6,6.2,3.2,1.6);g.fill();const t=g.createLinearGradient(0,-1.2,0,1.2);t.addColorStop(0,lt);t.addColorStop(1,md);g.fillStyle=t;g.beginPath();g.roundRect(-2.15,-1.15,5.3,2.3,1.15);g.fill();g.restore();
 const o=mk(16*k,16*k),h=D(o);h.imageSmoothingQuality='high';h.drawImage(c,0,0,16*k,16*k);return[o,8*k,8*k,k];}
function average(c,y0,y1){const q=data(c),b=bounds(c),s=[0,0,0];let n=0;const list=[];for(let y=b[1]+b[3]*y0|0;y<b[1]+b[3]*y1;y++)for(let x=b[0];x<b[0]+b[2];x++){const i=(y*c.width+x)*4;if(q.data[i+3]>240)list.push([q.data[i],q.data[i+1],q.data[i+2]]);}list.sort((a,e)=>a[0]+a[1]+a[2]-e[0]-e[1]-e[2]);for(const v of list.slice(list.length*.45|0,list.length*.85|0)){for(let k=0;k<3;k++)s[k]+=v[k];n++;}return s.map(v=>v/Math.max(1,n));}
// the weapon by itself, standing upright, pinned at its grip; the bow loses its string, which is drawn live
const GRIPX=[90,87,85,92,80,92,90,80,77,82];
async function weapon(P,w,s){const c=await icon(w,s,5);
 if(w===0){const o=mk(340,460),g=D(o),an=Math.atan2(55,112);g.imageSmoothingQuality='high';g.translate(170,300);g.rotate(-an);g.scale(1.5,1.5);g.drawImage(c,-59,-108);P.add('weapon',o,170,300,2.4);}
 else if(w===1)P.add('weapon',c,80,113,3.05);
 else{const q=data(c),d=q.data,n=[];for(let x=25;x<60;x++){let k=0;for(let y=62;y<98;y++)if(d[(y*160+x)*4+3]>90)k++;n.push([k,x]);}n.sort((a,b)=>b[0]-a[0]);const sx=n[0][1];let top=999,bot=0;
  for(let y=14;y<148;y++){let a=-1,b=-1;for(let x=sx-9;x<sx+12;x++){if(d[(y*160+x)*4+3]>40){if(a<0)a=x;b=x;}else if(a>=0&&x>sx+2)break;}if(a>=sx-5&&b<=sx+6&&b-a<=9){for(let x=a-1;x<=b+1;x++)d[(y*160+x)*4+3]=0;top=Math.min(top,y);bot=Math.max(bot,y);}}
  const o=from(q);P.add('weapon',o,GRIPX[s],84,2.3);P.L.string=[mk(2,2),(sx+.5-GRIPX[s])/2.3,(top-84)/2.3,(bot-84)/2.3];}}
function arrow(P,col){const k=3,c=mk(52*k,14*k),g=D(c);g.scale(k,k);g.lineJoin=g.lineCap='round';const line=(w,s,f)=>{g.lineWidth=w;g.strokeStyle=s;g.beginPath();f();g.stroke();};line(3,INK,()=>{g.moveTo(4,7);g.lineTo(43,7);});line(1.5,'#b98546',()=>{g.moveTo(4,7);g.lineTo(43,7);});
 g.fillStyle=INK;g.beginPath();g.moveTo(51,7);g.lineTo(41,2.2);g.lineTo(43,7);g.lineTo(41,11.8);g.fill();g.fillStyle='#ffe39a';g.beginPath();g.moveTo(49,7);g.lineTo(42.6,4);g.lineTo(44,7);g.fill();g.fillStyle='#d99a35';g.beginPath();g.moveTo(49,7);g.lineTo(42.6,10);g.lineTo(44,7);g.fill();
 for(const q of[-1,1]){g.fillStyle=INK;g.beginPath();g.moveTo(1,7);g.lineTo(0.5,7+q*5);g.lineTo(9,7+q*5);g.lineTo(14,7);g.fill();g.fillStyle=hex(col.map(v=>v*(q<0?1.25:.95)+(q<0?25:0)));g.beginPath();g.moveTo(2.4,7+q*.8);g.lineTo(2,7+q*3.8);g.lineTo(8.6,7+q*3.8);g.lineTo(11.6,7+q*.8);g.fill();}P.add('arrow',c,3*k,7*k,k);}
// the body turned a little: its middle line moves towards where she looks
function turned(ic,W,H,shift,k){const b=bounds(ic),o=mk(W*k+4,H*k+4),g=D(o);g.imageSmoothingQuality='high';const n=Math.round(W*k);for(let i=0;i<n;i++){const x=(i+.5)/n*2-1;let t=shift?(1-Math.sqrt(Math.max(0,1-4*shift*(x-shift))))/(2*shift):x;t=Math.max(-1,Math.min(1,t));const x2=(i+1.5)/n*2-1;let t2=shift?(1-Math.sqrt(Math.max(0,1-4*shift*(x2-shift))))/(2*shift):x2;const sw=Math.max(.6,(t2-t)/2*b[2]);g.drawImage(ic,b[0]+(t+1)/2*b[2]-sw/2,b[1],sw,b[3],i+2,2,1.15,H*k);}return o;}
export async function bare(w){const O=[];for(let s=0;s<10;s++)O.push(await load(w,s));return[0,1,2,3,4].map(d=>{const a=sharp(O[0],'head',d,['crown']);for(let s=1;s<10;s++){const b=sharp(O[s],'head',d,['crown']);for(let i=0;i<a.hid.length;i++)if(a.hid[i]&&!b.hid[i]){for(let k=0;k<3;k++)a.d.data[i*4+k]=b.d.data[i*4+k];a.hid[i]=0;}}return blobs(from(a.d))[0];});}
// a thin ink line round a piece whose edge was cut straight
function inked(c,n=1.2){const o=mk(c.width,c.height),g=D(o),t=mk(c.width,c.height),h=D(t);h.drawImage(c,0,0);h.globalCompositeOperation='source-in';h.fillStyle=INK;h.fillRect(0,0,t.width,t.height);for(let i=0;i<12;i++)g.drawImage(t,Math.cos(i*.5236)*n,Math.sin(i*.5236)*n);g.drawImage(c,0,0);return o;}
export async function cut(w,s){const o=await load(w,s),j=J[w],P=pieces(),B=BODY[w];
 const arms=from(sharp(o,'tunic',0,['weapon','gloves','head','crown']).d),legs=from(sharp(o,'pants',0,['boots','tunic','weapon','gloves']).d);
 const sl=[OX-j.sx,j.sy];P.add('upper',...sleeve(arms,sl,j.el,j.ra,j.up),2);P.add('fore',...limb(arms,j.el,j.wl,j.ra-.1,j.fo),2);
 {const c=mk(40,40),g=D(c);g.beginPath();g.arc(20,20,j.pad*2+1,0,7);g.clip();g.drawImage(arms,20-sl[0]*2,20-sl[1]*2);P.add('pad',c,20,20,2);}
 const hx=OX+j.hx;P.add('thigh',...limb(legs,[hx,j.hy],[hx,j.kn],j.rl,j.kn-j.hy),2);P.add('shin',...limb(legs,[hx,j.kn],[hx,j.an],j.rl,j.an-j.kn),2);
 const bt=(d,x0,x1,cx)=>{const a=from(sharp(o,'boots',d,['tunic','weapon','gloves']).d),c=mk(352,416);D(c).drawImage(a,x0*2,0,(x1-x0)*2,416,x0*2,0,(x1-x0)*2,416);P.add('boot'+d,inked(c),cx*2,j.an*2,2);};bt(0,OX,OX+40,OX+j.hx);bt(2,OX-40,OX+40,w===0?90:w===1?89.5:90);bt(4,OX,OX+40,OX+j.hx);
 for(let d=0;d<5;d++)P.add('crown'+d,from(sharp(o,'crown',d,[]).d),OX*2,(j.sy-7)*2,2);
 const tn=await icon(w,s,1),K=2.6;for(const[d,wd,sh]of[[0,B[2],0],[1,B[2]*.86,.2],[2,B[3]*1.06,.3],[3,B[2]*.86,0],[4,B[2],0]]){const c=turned(tn,wd,B[1],sh,K);P.add('body'+d,c,wd*K/2+2,(j.hy-B[0])*K+2,K);}
 const cp=up(lay(o,'cape',0,0,0)),cb=bounds(cp);P.add('cape',from(clear(data(cp))),OX*2,cb[1],2);
 {const a=from(sharp(o,'tunic',4,['weapon','gloves','head','crown']).d),m=from(clear(data(up(lay(o,'cape',0,0,0))))),b=bounds(m),g=D(a),k=mk(352,416),h=D(k);h.filter='blur(1.5px)';const tw=j.sx*.62*2,bw=b[2]/2-7;h.beginPath();h.moveTo(OX*2-tw,b[1]+5);h.lineTo(OX*2+tw,b[1]+5);h.lineTo(OX*2+bw,b[1]+b[3]-9);h.lineTo(OX*2-bw,b[1]+b[3]-9);h.fill();g.globalCompositeOperation='destination-in';g.drawImage(k,0,0);const q=D(m);q.drawImage(a,0,0);P.add('back',m,OX*2,b[1],2);}
 const gl=blobs(await icon(w,s,3)).slice(0,2).map(c=>[c,bounds(c)]).sort((a,b)=>a[1][0]-b[1][0]);{const[c,b]=gl[1]||gl[0],gk=b[3]/(j.ra*3.5);const col=average(c,.72,.98),back=average(c,.42,.6);
  const tilt=Math.atan2(b[2]*.22,b[3]),o2=mk(220,220),g=D(o2);g.translate(110,60);g.rotate(gl[1]?-tilt*.9:tilt*.9);g.drawImage(c,-(b[0]+b[2]*.5),-(b[1]+b[3]*.16));P.add('open',o2,110,60,gk);
  const o3=mk(220,220),h=D(o3);h.drawImage(o2,0,0);h.globalCompositeOperation='destination-in';h.fillRect(0,0,220,60+b[3]*.36);P.add('cuff',o3,110,60,gk);P.add('fist',...fist(col,back));}
 await weapon(P,w,s);if(w===2)arrow(P,average(tn,.3,.9));
 return P.L;}
export async function pack(L,name){const list=Object.entries(L).sort((a,b)=>b[1][0].height-a[1][0].height);const W=640;let x=0,y=0,h=0;const R={};for(const[n,[c,px,py,k]]of list){if(x+c.width>W){x=0;y+=h+4;h=0;}R[n]=[x,y,c.width,c.height,+px.toFixed(2),+py.toFixed(2),+k.toFixed(4)];x+=c.width+4;h=Math.max(h,c.height);}const a=mk(W,Math.ceil((y+h)/4)*4),g=D(a);for(const[n,[c]]of list)g.drawImage(c,R[n][0],R[n][1]);await put(a,`art/realm/rig/${name}.webp`,'image/webp',.96);const q=await fetch(`/save/art/realm/rig/${name}.json`,{method:'POST',body:JSON.stringify(R)});if(!q.ok)throw Error(name);return a;}
export async function main(){const P=new URLSearchParams(location.search),ws=(P.get('w')||'0,1,2').split(',').map(Number),ss=(P.get('s')||'0,1,2,3,4,5,6,7,8,9').split(',').map(Number);
 for(const w of ws){const H=await bare(w),L=pieces();H.forEach((c,d)=>L.add('head'+d,c,OX*2,(J[w].sy-7)*2,2));document.body.append(await pack(L.L,w+'_head'));for(const s of ss)document.body.append(await pack(await cut(w,s),`${w}_${s}`));}}
