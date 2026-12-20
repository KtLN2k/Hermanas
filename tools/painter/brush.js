// Painter's brushes: leaves, shingles, stone, wood. One light (upper left), one ink, shared ramps.
import {mk,rng} from './lib.js';
export const S=1.5,INK='#2f1d2b';
export const RAMP={
 green:['#173234','#21503c','#37733f','#5e9a43','#97c24f','#d3e07a'],
 moss:['#1d2f2c','#33502f','#527237','#7d9840','#b0bf55','#e3e08c'],
 teal:['#152c40','#1d4a58','#2a6f70','#459a82','#84c595','#c9e7ad'],
 pink:['#43203f','#70305a','#a64a73','#d5748b','#f0a9a4','#fddcc6'],
 lilac:['#2b2349','#453a73','#6a55a0','#957cc6','#c2ace2','#e9dbf4'],
 gold:['#4a2822','#7f4128','#b5682b','#dc963a','#f1c45e','#fce79b'],
 wood:['#2f1c1f','#50302a','#764a35','#9c6a45','#c08e5c','#dfb780'],
 roof:['#3a1a2b','#6b2a34','#9c3f38','#c75f40','#e58a52','#f8bb7c'],
 blue:['#1c2245','#2b3a6b','#3f5a91','#5d82b3','#8fb0cf','#c8dce6'],
 stone:['#2b2a3d','#484a5f','#6b6f80','#9295a0','#bbbbba','#dedbcf'],
 cream:['#5d4552','#8d6d6c','#bb9a86','#dcc3a2','#f0dfbd','#fdf4d9'],
 straw:['#46301f','#775227','#a87c34','#d0a548','#e9cb70','#f9e8a6']};
export const rgb=h=>[1,3,5].map(i=>parseInt(h.slice(i,i+2),16));
export const mix=(a,b,t)=>{const A=rgb(a),B=rgb(b);return'#'+A.map((v,i)=>Math.round(v+(B[i]-v)*t).toString(16).padStart(2,'0')).join('');};
export const board=(w,h)=>{const c=mk(w*S,h*S),g=c.getContext('2d');g.scale(S,S);g.lineJoin=g.lineCap='round';return[c,g];};
export const poly=(g,p,close=true)=>{g.beginPath();p.forEach((q,i)=>i?g.lineTo(q[0],q[1]):g.moveTo(q[0],q[1]));if(close)g.closePath();};
export const ink=(g,w=2.2,c=INK)=>{g.lineWidth=w;g.strokeStyle=c;g.stroke();};
const pick=(R,a)=>a[Math.min(a.length-1,R()*a.length|0)];
export function soft(g,p,k=.5){g.beginPath();const n=p.length;for(let i=0;i<n;i++){const a=p[i],b=p[(i+1)%n],m=[(a[0]+b[0])/2,(a[1]+b[1])/2];i?g.quadraticCurveTo(a[0],a[1],m[0],m[1]):g.moveTo(m[0],m[1]);}const a=p[0],b=p[1];g.quadraticCurveTo(a[0],a[1],(a[0]+b[0])/2,(a[1]+b[1])/2);g.closePath();}
export function shadow(g,x,y,rx,ry,a=.34){g.save();g.translate(x,y);g.scale(1,ry/rx);const q=g.createRadialGradient(0,0,rx*.35,0,0,rx);q.addColorStop(0,`rgba(32,22,62,${a})`);q.addColorStop(.75,`rgba(32,22,62,${a*.75})`);q.addColorStop(1,'rgba(32,22,62,0)');g.fillStyle=q;g.beginPath();g.arc(0,0,rx,0,7);g.fill();g.restore();}
function scallop(g,R,b,grow,leaf){const n=Math.max(9,Math.round((b.r+b.ry)*3.2/leaf/1.5)),P=[];g.beginPath();
 for(let i=0;i<=n;i++){const t=i/n*Math.PI*2,k=1+.05*Math.sin(t*3+b.x)+.03*Math.sin(t*7+b.y);P.push([b.x+Math.cos(t)*(b.r+grow)*k,b.y+Math.sin(t)*(b.ry+grow)*k]);}
 g.moveTo(...P[0]);for(let i=1;i<=n;i++){const m=[(P[i][0]+P[i-1][0])/2-b.x,(P[i][1]+P[i-1][1])/2-b.y],d=Math.hypot(...m)||1,o=leaf*.75;g.quadraticCurveTo(b.x+m[0]*(1+o/d*1.5),b.y+m[1]*(1+o/d*1.5),P[i][0],P[i][1]);}g.closePath();}
export function canopy(g,R,blobs,ramp,leaf=8,mode='leaf'){
 g.fillStyle=mix(ramp[0],INK,.55);for(const b of blobs){scallop(g,R,b,3.4,leaf);g.fill();}
 for(const b of blobs){
  g.save();g.globalAlpha=.6;g.fillStyle=ramp[0];g.translate(1.5,4);scallop(g,R,b,2,leaf);g.fill();g.restore();
  g.fillStyle=ramp[1];scallop(g,R,b,0,leaf);g.fill();
  const L=[],n=b.r*b.ry/(leaf*leaf)*3.4|0;
  for(let i=0;i<n;i++){const t=R()*6.283,q=Math.sqrt(R())*.98,u=Math.cos(t)*q,v=Math.sin(t)*q;L.push([u,v,-u*.5-v*.8+Math.sqrt(1-q*q)*.42+(R()-.5)*.42]);}
  L.sort((a,c)=>c[1]-a[1]+(a[2]-c[2])*.12);
  for(const[u,v,l]of L){const k=Math.max(1,Math.min(5,Math.round(2.2+l*2.1+(b.lift||0)))),x=b.x+u*b.r,y=b.y+v*b.ry,z=leaf*(.75+R()*.5);
   g.save();g.translate(x,y);
   if(mode==='puff'){g.fillStyle=ramp[k];g.beginPath();g.arc(0,0,z*.85,0,7);g.fill();if(k<5){g.lineWidth=.8;g.globalAlpha=.4;g.strokeStyle=ramp[Math.max(0,k-1)];g.beginPath();g.arc(0,0,z*.85,.35,2.5);g.stroke();}}
   else{g.rotate(Math.atan2(v*1.2+.9,u)+(R()-.5)*.9);g.fillStyle=ramp[k];g.beginPath();g.moveTo(-z*.75,0);g.quadraticCurveTo(0,-z*.62,z*.95,0);g.quadraticCurveTo(0,z*.62,-z*.75,0);g.fill();g.lineWidth=.8;g.globalAlpha=.42;g.strokeStyle=ramp[Math.max(0,k-2)];g.stroke();}
   g.restore();}
 }}
export function trunk(g,R,x,y,w,h,bend=0,ramp=RAMP.wood){
 const t=w*.36,top=y-h,L=[[x-w*1.25,y+3],[x-w*.62,y-w*.35],[x-t-2,y-h*.4],[x-t+bend,top]],Q=[[x+t+bend,top],[x+t+3,y-h*.4],[x+w*.66,y-w*.3],[x+w*1.3,y+5]];
 const path=()=>{g.beginPath();g.moveTo(...L[0]);g.quadraticCurveTo(...L[1],...L[2]);g.lineTo(...L[3]);g.lineTo(...Q[0]);g.lineTo(...Q[1]);g.quadraticCurveTo(...Q[2],...Q[3]);g.quadraticCurveTo(x+w*.7,y+1,x+w*.35,y+9);g.quadraticCurveTo(x+w*.1,y-1,x-w*.25,y+10);g.quadraticCurveTo(x-w*.6,y+1,...L[0]);g.closePath();};
 path();g.fillStyle=ramp[2];g.fill();g.save();path();g.clip();
 g.fillStyle=ramp[1];g.beginPath();g.moveTo(x+t*.25+bend,top);g.quadraticCurveTo(x+w*.1,y-h*.4,x+w*.15,y+12);g.lineTo(x+w*2,y+12);g.lineTo(x+w*2,top);g.fill();
 for(let i=0;i<w*1.5;i++){const a=(R()*2-1),yy=top+R()*h,l=9+R()*24,s=a<-.2?pick(R,[3,4,3]):a<.25?pick(R,[1,3]):pick(R,[0,0,2]);g.strokeStyle=ramp[s];g.globalAlpha=.75;g.lineWidth=1.2+R()*1.8;const q=(yy-top)/h,ex=w*(.36+.75*Math.max(0,q-.72)/.28);g.beginPath();g.moveTo(x+a*ex+bend*(1-q),yy);g.quadraticCurveTo(x+a*ex*1.05+2,yy+l*.5,x+a*ex*1.12,yy+l);g.stroke();}
 g.restore();path();ink(g,2.6);}
// ---- surfaces drawn in flat local units, then projected -------------------------------------------------
function _shingles(g,R,w,h,ramp,rh=15,cw=19){g.fillStyle=ramp[1];g.fillRect(0,0,w,h);const rows=Math.ceil(h/rh);
 for(let r=rows;r>=0;r--)for(let c=-1;c*cw<w+cw;c++){const x=c*cw+(r%2)*cw*.5+(R()-.5)*2,y=r*rh-rh*.5+(R()-.5)*2,W=cw*(.92+R()*.12),H=rh*1.45;
  const k=Math.max(1,Math.min(5,(2.9-r/rows*.75+(R()-.5)*1.7)|0||1));g.beginPath();g.moveTo(x,y);g.lineTo(x+W,y);g.lineTo(x+W,y+H*.68);g.quadraticCurveTo(x+W*.5,y+H*1.12,x,y+H*.68);g.closePath();g.fillStyle=ramp[k];g.fill();ink(g,1.15,mix(ramp[0],INK,.35));
  g.strokeStyle=ramp[Math.min(5,k+1)];g.globalAlpha=.6;g.lineWidth=1.2;g.beginPath();g.moveTo(x+2.4,y+3);g.lineTo(x+2.4,y+H*.62);g.stroke();g.globalAlpha=1;}}
function _thatch(g,R,w,h,ramp){g.fillStyle=ramp[1];g.fillRect(0,0,w,h);const rows=Math.ceil(h/24);
 for(let r=rows;r>=0;r--){const y=r*24;g.fillStyle='rgba(50,24,30,.42)';g.fillRect(0,y+25,w,7);
  for(let i=0;i<w*1.25;i++){const x=R()*w,l=24+R()*13,k=Math.max(1,Math.min(5,(3.2-r/rows*.7+(R()-.5)*2.6)|0));g.strokeStyle=ramp[k];g.lineWidth=1.3+R()*1.5;g.beginPath();g.moveTo(x,y-4);g.lineTo(x+(R()-.5)*6,y+l);g.stroke();}}}
function _stones(g,R,w,h,ramp,rh=17){g.fillStyle=ramp[0];g.fillRect(0,0,w,h);for(let y=0;y<h;){const H=rh*(.8+R()*.45);for(let x=-R()*20;x<w;){const W=rh*(1.05+R()*1.2),k=pick(R,[2,3,3,4]),q=()=>(R()-.5)*3;
  soft(g,[[x+q(),y+q()],[x+W/2,y-1],[x+W-1+q(),y+q()],[x+W,y+H/2],[x+W-1+q(),y+H-1+q()],[x+W/2,y+H],[x+q(),y+H-1+q()],[x-1,y+H/2]]);g.fillStyle=ramp[k];g.fill();ink(g,1.1,ramp[0]);
  g.strokeStyle=ramp[Math.min(5,k+1)];g.lineWidth=1.7;g.globalAlpha=.8;g.beginPath();g.moveTo(x+4,y+H*.6);g.quadraticCurveTo(x+3,y+3.4,x+W*.6,y+3);g.stroke();g.globalAlpha=1;x+=W;}y+=H;}}
function _planks(g,R,w,h,ramp,pw=16){for(let x=0;x<w;x+=pw){const k=pick(R,[2,3,3]);g.fillStyle=ramp[k];g.fillRect(x,0,pw+1,h);g.strokeStyle=ramp[k-1];g.lineWidth=1;for(let i=0;i<3;i++){const a=x+3+R()*(pw-6),y=R()*h*.6;g.beginPath();g.moveTo(a,y);g.quadraticCurveTo(a+2,y+h*.2,a,y+h*.35);g.stroke();}g.strokeStyle=ramp[Math.min(5,k+1)];g.beginPath();g.moveTo(x+1.8,1);g.lineTo(x+1.8,h);g.stroke();g.strokeStyle=ramp[0];g.lineWidth=1.5;g.beginPath();g.moveTo(x,0);g.lineTo(x,h);g.stroke();}}
function _plaster(g,R,w,h,ramp){g.fillStyle=ramp[4];g.fillRect(0,0,w,h);for(let i=0;i<w*h/330;i++){g.globalAlpha=.25+R()*.3;g.fillStyle=ramp[pick(R,[3,3,5,5,2])];const x=R()*w,y=R()*h,r=3+R()*10;g.beginPath();g.ellipse(x,y,r*1.6,r*.6,(R()-.5)*.6,0,7);g.fill();}g.globalAlpha=1;
 const q=g.createLinearGradient(0,0,0,h);q.addColorStop(0,'rgba(70,30,70,.38)');q.addColorStop(.28,'rgba(70,30,70,0)');q.addColorStop(.8,'rgba(70,40,40,0)');q.addColorStop(1,'rgba(60,40,40,.32)');g.fillStyle=q;g.fillRect(0,0,w,h);
 for(let i=0;i<3;i++){const x=R()*w*.9,y=h*(.45+R()*.4);for(let j=0;j<4;j++){g.fillStyle=mix('#b5674c','#8d4a42',R());g.fillRect(x+(j%2)*13-(j>1?6:0),y+(j>1?8:0),12,7);g.strokeStyle='#5c3038';g.lineWidth=.9;g.strokeRect(x+(j%2)*13-(j>1?6:0),y+(j>1?8:0),12,7);}}}
export const beam=(g,R,x,y,w,h,ramp=RAMP.wood)=>{g.fillStyle=ramp[2];g.fillRect(x,y,w,h);g.save();g.beginPath();g.rect(x,y,w,h);g.clip();g.lineWidth=1.1;for(let i=0;i<5;i++){g.strokeStyle=ramp[pick(R,[1,3,3])];g.beginPath();if(h>w){const a=x+R()*w;g.moveTo(a,y);g.lineTo(a+(R()-.5)*3,y+h);}else{const a=y+R()*h;g.moveTo(x,a);g.lineTo(x+w,a+(R()-.5)*3);}g.stroke();}g.restore();g.strokeStyle=INK;g.lineWidth=1.7;g.strokeRect(x,y,w,h);};
// ---- dimetric projection -----------------------------------------------------------------------------------
export const iso=(x,y,z=0)=>[(x-y)*.88,(x+y)*.44-z*.95];
export function plane(g,o,u,v,fn){const O=iso(...o),U=iso(...u),V=iso(...v);g.save();g.transform(U[0],U[1],V[0],V[1],O[0],O[1]);fn(g);g.restore();}
export const face=(g,p,w=2.4)=>{poly(g,p.map(q=>iso(...q)));ink(g,w);};
export const tint=(g,p,c)=>{poly(g,p.map(q=>iso(...q)));g.save();g.globalCompositeOperation='multiply';g.fillStyle=c;g.fill();g.restore();};

const clipped=f=>(g,R,w,h,...a)=>{g.save();g.beginPath();g.rect(0,0,w,h);g.clip();f(g,R,w,h,...a);g.restore();};
export const shingles=clipped(_shingles),thatch=clipped(_thatch),stones=clipped(_stones),planks=clipped(_planks),plaster=clipped(_plaster);
