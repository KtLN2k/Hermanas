// Turns the plans into game maps: places trees, marks what is solid, checks that every place can be reached.
const fs=require('fs'),path=require('path'),L=require('./layouts.js'),K=require('./kinds.js');
const out=path.resolve(__dirname,'../../data/maps'),C=20;let bad=0;
const rng=s=>()=>{s|=0;s=s+0x6D2B79F5|0;let t=Math.imul(s^s>>>15,1|s);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296;};
function spline(p,closed){const n=p.length,o=[];const g=i=>closed?p[(i+n)%n]:p[Math.max(0,Math.min(n-1,i))];for(let i=0;i<(closed?n:n-1);i++){const a=g(i-1),b=g(i),c=g(i+1),d=g(i+2);const m=Math.max(4,Math.ceil(Math.hypot(c[0]-b[0],c[1]-b[1])/16));for(let k=0;k<m;k++){const t=k/m,t2=t*t,t3=t2*t;o.push([0,1].map(j=>Math.round((.5*((2*b[j])+(-a[j]+c[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t2+(-a[j]+3*b[j]-3*c[j]+d[j])*t3))*10)/10));}}if(!closed)o.push(p[n-1]);return o;}
const inside=(p,x,y)=>{let r=false;for(let i=0,j=p.length-1;i<p.length;j=i++)if((p[i][1]>y)!==(p[j][1]>y)&&x<(p[j][0]-p[i][0])*(y-p[i][1])/(p[j][1]-p[i][1])+p[i][0])r=!r;return r;};
const dist=(p,x,y,closed)=>{let m=1e9;for(let i=closed?0:1;i<p.length;i++){const a=p[(i-1+p.length)%p.length],b=p[i],dx=b[0]-a[0],dy=b[1]-a[1],t=Math.max(0,Math.min(1,((x-a[0])*dx+(y-a[1])*dy)/(dx*dx+dy*dy||1)));m=Math.min(m,Math.hypot(x-a[0]-dx*t,y-a[1]-dy*t));}return m;};
const only=process.argv[2]?process.argv[2].split(","):null;                     // node build.js meadow,abbey — only these maps
const index=only?JSON.parse(fs.readFileSync(path.join(__dirname,"index.json"))):{};
for(const [id,m] of Object.entries(L)){if(only&&!only.includes(id))continue;
 let seed=0;for(const c of id)seed=seed*31+c.charCodeAt(0)|0;const R=rng(seed),W=Math.ceil(m.w/C),H=Math.ceil(m.h/C);
 const paths=(m.path||[]).map(p=>({w:p[0],p:spline(p.slice(1))})),rivers=(m.river||[]).map(p=>({w:p[0],p:spline(p.slice(1))}));
 const ponds=(m.pond||[]).map(([x,y,a,b])=>spline(Array.from({length:10},(_,i)=>{const t=i/10*6.2832,k=.86+R()*.26;return[x+Math.cos(t)*a*k,y+Math.sin(t)*b*k];}),true));
 const isles=(m.isle||[]).map(([x,y,a,b])=>spline(Array.from({length:10},(_,i)=>{const t=i/10*6.2832,k=.9+R()*.2;return[x+Math.cos(t)*a*k,y+Math.sin(t)*b*k];}),true));
 const sea=m.sea?spline(m.sea,true):null,hills=(m.hill||[]).map(h=>({p:spline(h.p,true),stairs:h.stairs,h:74}));
 for(const h of hills)h.st=h.stairs.map(x=>{let y=0;for(const q of h.p)if(Math.abs(q[0]-x)<26)y=Math.max(y,q[1]);return[x,Math.round(y)];});
 const bridges=m.bridge||[],rooms=m.room||null;
 const water=(x,y,g=0)=>{for(const b of bridges){const[a,c]=b[3]==='h'?[b[2]/2,44]:[46,b[2]/2];if(Math.abs(x-b[0])<a&&Math.abs(y-b[1])<c)return false;}if(isles.some(p=>inside(p,x,y)&&(g>0||dist(p,x,y,true)>14)))return false;return rivers.some(r=>dist(r.p,x,y)<r.w/2+g)||ponds.some(p=>inside(p,x,y)||(g>0&&dist(p,x,y,true)<g))||!!(sea&&(inside(sea,x,y)||(g>0&&dist(sea,x,y,true)<g)));};
 const onstair=(x,y)=>hills.some(h=>h.st.some(s=>Math.abs(x-s[0])<50&&y>s[1]-46&&y<s[1]+h.h+26));
 const cliff=(x,y,g=0)=>{if(onstair(x,y))return false;for(const h of hills){const i=inside(h.p,x,y),d=dist(h.p,x,y,true);if(i&&d<16+g)return true;if(!i&&d<14+g)return true;if(!i)for(let k=8;k<=h.h+g;k+=12)if(inside(h.p,x,y-k))return true;}return false;};
 const floor=(x,y,g=0)=>!rooms||rooms.some(r=>x>r[0]+g&&x<r[0]+r[2]-g&&y>r[1]+g*.6&&y<r[1]+r[3]-g*.4);
 const road=(x,y)=>{let d=1e9;for(const p of paths)d=Math.min(d,dist(p.p,x,y)-p.w/2);for(const p of m.plaza||[]){const q=Math.hypot((x-p[0])/p[2],(y-p[1])/p[3]);d=Math.min(d,(q-1)*Math.min(p[2],p[3]));}return d;};
 const props=[];const add=(k,x,y,s,f)=>{if(!K[k])throw Error(id+' unknown '+k);props.push([k,Math.round(x),Math.round(y),+(s||K[k].s).toFixed(3),f?1:0]);};
 for(const p of m.put||[])add(p[0],p[1],p[2],p[3]);
 const spots=[];const keep=(x,y,r)=>spots.push([x,y,r]);
 for(const e of m.exit||[])keep(...e.at,190);for(const n of m.npc||[])keep(n[1],n[2],120);for(const c of m.chest||[])keep(c[0],c[1],105);for(const c of m.letter||[])keep(c[0],c[1],90);if(m.lair)keep(m.lair[0],m.lair[1]+60,150);keep(...m.spawn,120);for(const p of m.put||[])keep(p[1],p[2],p[0][0]==='b'&&p[0].length===2?330:120);for(const h of hills)for(const s of h.st)keep(s[0],s[1]+30,130);for(const f of m.foe||[])keep(f[1],f[2],95);for(const b of bridges)for(let t=-b[2]/2-60;t<=b[2]/2+60;t+=60)b[3]==='h'?keep(b[0]+t,b[1],110):keep(b[0],b[1]+t,110);
 const free=(x,y,r)=>spots.every(s=>Math.hypot(x-s[0],(y-s[1])*1.25)>r*.5+s[2]*.5);
 const nearexit=(x,y)=>(m.exit||[]).some(e=>Math.hypot(e.at[0]-x,e.at[1]-y)<150);
 // a crown of leaves may never hide a person standing where something happens, nor the middle of a road
 const TREE=['olive','almond','orange','palm','fir'],seen_=[];const stand=(x,y)=>seen_.push([x,y]);
 for(const e of m.exit||[]){const d={n:[0,1],s:[0,-1],e:[-1,0],w:[1,0]}[e.side]||[0,1];for(let t=0;t<=360;t+=60)stand(e.at[0]+d[0]*t,e.at[1]+d[1]*t);}
 for(const n of m.npc||[])stand(n[1],n[2]+20);for(const c of [...(m.chest||[]),...(m.letter||[]),...(m.lever||[]),...(m.spike||[])])stand(c[0],c[1]+20);for(const p of m.put||[])stand(p[1],p[2]+30);if(m.lair)stand(m.lair[0],m.lair[1]+40);stand(...m.spawn);for(const f of m.foe||[])stand(f[1],f[2]);
 const hides=(k,x,y,s,roads)=>{if(!TREE.includes(k))return false;const w=432*s*.34,top=y-432*s*.9,low=y-20;if(seen_.some(q=>Math.abs(q[0]-x)<w+26&&q[1]-100<low&&q[1]>top&&q[1]<y))return true;if(roads)for(let t=70;t<432*s*.8;t+=60)if(road(x,y-t)<10)return true;return false;};
 if(m.border&&m.border.length){const b=m.border,pick=()=>b[Math.floor(R()*b.length)];const try_=(x,y)=>{if(Math.hypot(x-m.spawn[0],y-m.spawn[1])>190&&!nearexit(x,y)&&!water(x,y,20)&&!(sea&&y>1380)){const k=pick();if(!hides(k,x,y,K[k].s,false))add(k,x,y,null,R()<.5);}};
  for(let x=30;x<m.w;x+=88){try_(x+R()*30,78+R()*26);try_(x+44+R()*30,168+R()*34);try_(x+R()*30,m.h-18+R()*14);try_(x+50+R()*30,m.h+62);}
  for(let y=250;y<m.h-60;y+=80){try_(34+R()*26,y+R()*20);try_(128+R()*34,y+46+R()*20);try_(m.w-34-R()*26,y+R()*20);try_(m.w-128-R()*34,y+46+R()*20);}}
 for(const [k,n,gap] of m.scatter||[]){let c=0;for(let t=0;t<n*60&&c<n;t++){const x=150+R()*(m.w-300),y=260+R()*(m.h-380);if(road(x,y)<48+K[k].foot[0]*.4||water(x,y,60)||cliff(x,y,56)||!free(x,y,gap))continue;const z=K[k].s*(.88+R()*.24);if(hides(k,x,y,z,true))continue;add(k,x,y,z,R()<.5);keep(x,y,gap);c++;}}
 const solid=new Uint8Array(W*H);
 for(let j=0;j<H;j++)for(let i=0;i<W;i++){const x=i*C+C/2,y=j*C+C/2;let s=0;if(rooms)s=floor(x,y,14)?0:1;if(water(x,y,(m.biome==='cave'||rooms)?0:4)||cliff(x,y))s=1;if(m.border&&m.border.length&&(x<96||y<150||x>m.w-96||y>m.h-50)&&!nearexit(x,y))s=1;solid[j*W+i]=s;}
 const stamp=(x,y,a,b,v=1)=>{for(let j=Math.max(0,Math.floor((y-b)/C));j<=Math.min(H-1,(y+b)/C);j++)for(let i=Math.max(0,Math.floor((x-a)/C));i<=Math.min(W-1,(x+a)/C);i++){const dx=(i*C+C/2-x)/a,dy=(j*C+C/2-y)/b;if(dx*dx+dy*dy<=1)solid[j*W+i]=v;}};
 for(const [k,x,y,s] of props){const q=K[k].foot,z=s/K[k].s;if(!q[0])continue;if(q[0]>180){for(let j=Math.floor((y-q[1]*2+8)/C);j<(y-4)/C;j++)for(let i=Math.floor((x-q[0])/C);i<(x+q[0])/C;i++)if(i>=0&&j>=0&&i<W&&j<H)solid[j*W+i]=1;}else stamp(x,y-q[1]*.5,q[0]*z+7,q[1]*z+7);}
 if(m.gate)stamp(m.gate[0],m.gate[1],10,10,0);
 const doors=(m.door||[]).map(([k,to])=>{const p=props.find(q=>q[0]===k);return{to,at:[Math.round(p[1]+(K[k].door-.5)*432*p[3]),p[2]+14],k,prop:[p[1],p[2],p[3]]};});
 const start=[Math.floor(m.spawn[0]/C),Math.floor(m.spawn[1]/C)],seen=new Uint8Array(W*H),q=[start];seen[start[1]*W+start[0]]=1;if(solid[start[1]*W+start[0]]){console.log('!!',id,'spawn is solid');bad++;}
 while(q.length){const[i,j]=q.pop();for(const[a,b]of[[1,0],[-1,0],[0,1],[0,-1]]){const x=i+a,y=j+b;if(x<0||y<0||x>=W||y>=H||seen[y*W+x]||solid[y*W+x])continue;seen[y*W+x]=1;q.push([x,y]);}}
 const reach=(x,y,r)=>{for(let j=Math.floor((y-r)/C);j<=(y+r)/C;j++)for(let i=Math.floor((x-r)/C);i<=(x+r)/C;i++)if(i>=0&&j>=0&&i<W&&j<H&&seen[j*W+i]&&Math.hypot(i*C+10-x,j*C+10-y)<=r)return true;return false;};
 const need=(w,x,y,r)=>{if(!reach(x,y,r)){console.log('!!',id,w,x,y,'cannot be reached');bad++;}};
 for(const d of doors)need('door '+d.to,...d.at,50);for(const e of m.exit||[])need('exit '+e.to,Math.max(20,Math.min(m.w-20,e.at[0])),Math.max(20,Math.min(m.h-20,e.at[1])),70);for(const n of m.npc||[])need('npc'+n[0],n[1],n[2]+20,90);for(const c of m.chest||[])need('chest',c[0],c[1]+24,60);for(const c of m.letter||[])need('letter',c[0],c[1],50);for(const f of m.foe||[])need('foe'+f[0],f[1],f[2],60);if(m.lair)need('lair',m.lair[0],m.lair[1]+30,60);if(m.boss)need('boss',m.boss[1],m.boss[2]+40,90);for(const l of m.lever||[])need('lever',l[0],l[1]+30,60);for(const p of props)if(p[0]==='portal'||p[0]==='shrine')need(p[0],p[1],p[2]+30,60);
 for(let i=0;i<W*H;i++)if(!seen[i])solid[i]=1;
 const rows=[];for(let j=0;j<H;j++)rows.push(Buffer.from(solid.subarray(j*W,j*W+W)).map(v=>v+48).toString());
 props.sort((a,b)=>a[2]-b[2]);
 const o={id,name:m.name,w:m.w,h:m.h,biome:m.biome,tune:m.tune,safe:m.safe||0,dark:m.dark||0,wall:m.wall||0,spawn:m.spawn,props,doors,exits:m.exit||[],npcs:m.npc||[],chests:m.chest||[],letters:m.letter||[],foes:m.foe||[],lair:m.lair||null,gate:m.gate||null,levers:m.lever||[],spikes:m.spike||[],boss:m.boss||null,floor:m.floor||'',wallc:m.wallc||'',rug:m.rug||[],window:m.window||[],
  geo:{paths,plaza:m.plaza||[],rivers,ponds,isles,sea,hills,bridges,rooms},cell:C,solid:rows};
 fs.writeFileSync(path.join(out,id+'.json'),JSON.stringify(o));index[id]={name:m.name,w:m.w,h:m.h,n:props.length};
}
fs.writeFileSync(path.join(__dirname,'index.json'),JSON.stringify(index));
console.log(Object.entries(index).map(([k,v])=>k+':'+v.n).join(' '),bad?bad+' PROBLEMS':'all reachable');
