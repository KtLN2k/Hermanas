import {mk,img,save} from './lib.js';
const P=['01_girl_pool','03_girl_scooter','02_toddler'];           // Abigail, Arbel, Avia
const TALL=[142,124,106];                                          // world height of each sister
export const CW=240,CH=300,FX=120,FY=272,K=1.5;                    // sheet cell, foot anchor, texture density
const cache={};
export function clean(im,holes,cap=224){
  const w=im.width+4,h=im.height+4,c=mk(w,h),g=c.getContext('2d',{willReadFrequently:true});g.drawImage(im,2,2);
  const D=g.getImageData(0,0,w,h),d=D.data,N=w*h,gone=new Uint8Array(N);
  const lum=i=>.3*d[i*4]+.59*d[i*4+1]+.11*d[i*4+2],sat=i=>Math.max(d[i*4],d[i*4+1],d[i*4+2])-Math.min(d[i*4],d[i*4+1],d[i*4+2]);
  let q=[];for(let i=0;i<N;i++)if(d[i*4+3]<110){gone[i]=1;q.push(i,0);}
  // Peel the pale rim and grey cast shadow inwards until the ink line stops us.
  for(let k=0;k<q.length;k+=2){const i=q[k],dep=q[k+1],x=i%w,y=i/w|0;
    for(const[a,b]of[[1,0],[-1,0],[0,1],[0,-1]]){const X=x+a,Y=y+b;if(X<0||Y<0||X>=w||Y>=h)continue;const j=Y*w+X;if(gone[j])continue;
      const L=lum(j),S=sat(j);if((S<9&&L>125&&L<cap)||(dep<3&&L>168&&S<46)){gone[j]=1;q.push(j,dep+1);}}}
  // Background trapped between limbs and curls.
  let top=h;for(let i=0;i<N;i++)if(!gone[i]){top=i/w|0;break;}
  for(let i=0;i<N;i++)if(!gone[i]&&(i/w|0)<top+(h-top)*.17&&lum(i)>150&&sat(i)<60)gone[i]=1;
  if(holes){const seen=new Uint8Array(N);for(let s0=0;s0<N;s0++){if(gone[s0]||seen[s0]||sat(s0)>7||lum(s0)<165||lum(s0)>222)continue;const st=[s0],all=[];seen[s0]=1;
    while(st.length){const i=st.pop();all.push(i);for(const j of[i-1,i+1,i-w,i+w])if(j>=0&&j<N&&!gone[j]&&!seen[j]&&sat(j)<=7&&lum(j)>=165&&lum(j)<=222){seen[j]=1;st.push(j);}}
    if(all.length>22)for(const i of all){gone[i]=1;for(const j of[i-1,i+1,i-w,i+w])if(j>=0&&j<N&&lum(j)>170&&sat(j)<40)gone[j]=1;}}}
  // Drop loose specks.
  const id=new Int32Array(N),sz=[0];let n=0;
  for(let s=0;s<N;s++)if(!gone[s]&&!id[s]){n++;sz[n]=0;const st=[s];id[s]=n;while(st.length){const i=st.pop();sz[n]++;const x=i%w,y=i/w|0;
    for(let a=-1;a<2;a++)for(let b=-1;b<2;b++){const X=x+a,Y=y+b;if(X<0||Y<0||X>=w||Y>=h)continue;const j=Y*w+X;if(!gone[j]&&!id[j]){id[j]=n;st.push(j);}}}}
  const big=Math.max(...sz);for(let i=0;i<N;i++)if(!gone[i]&&sz[id[i]]<big*.2)gone[i]=1;
  // Rebuild a solid ink contour along the new silhouette.
  const src=new Uint8ClampedArray(d);
  for(let y=1;y<h-1;y++)for(let x=1;x<w-1;x++){const i=y*w+x;if(gone[i]){d[i*4+3]=0;continue;}d[i*4+3]=255;
    if(gone[i-1]||gone[i+1]||gone[i-w]||gone[i+w]){let m=1e9,mj=i;for(let b=-2;b<3;b++)for(let a=-2;a<3;a++){const j=i+b*w+a;if(j<0||j>=N||gone[j])continue;const L=.3*src[j*4]+.59*src[j*4+1]+.11*src[j*4+2];if(L<m){m=L;mj=j;}}
      const t=.72;d[i*4]=src[mj*4]*t+46*(1-t);d[i*4+1]=src[mj*4+1]*t+26*(1-t);d[i*4+2]=src[mj*4+2]*t+30*(1-t);}}
  // colour under transparent pixels, so scaling never bleeds white again
  for(let i=0;i<N;i++)if(gone[i]){d[i*4]=46;d[i*4+1]=26;d[i*4+2]=30;d[i*4+3]=0;}
  g.putImageData(D,0,0);
  let x0=w,x1=0,y0=h,y1=0;for(let y=0;y<h;y++)for(let x=0;x<w;x++)if(d[(y*w+x)*4+3]){x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y);}
  let hx=0,hn=0;const lim=y0+(y1-y0)*.3;for(let y=y0;y<lim;y++)for(let x=x0;x<=x1;x++)if(d[(y*w+x)*4+3]){hx+=x;hn++;}
  return{c,x0,x1,y0,y1:y1+1,hx:hx/hn};
}
export async function frame(who,sheet,r,f){const u=`sprites/${P[who]}/frames/${sheet}/row0${r}_frame0${f}.png`;return cache[u]??=clean(await img(u),who===0,who===2?256:224);}
const E='eight_directions',S='side_movements',F='front_movements',B='back_movements',FB='front_and_back_movements';
// Drawn height of each row relative to standing: walking dips a little, running leans.
const RATIO=(s,r)=>s===E||r===1?1:r===2?.975:(s===S&&r===4)?.95:.93;
async function rowScale(who,s,r,f){const k=who+s+r+(s===FB&&f>4);if(k in rowScale)return rowScale[k];let m=0;
  const base=s===FB&&f>4?5:1;for(let i=base;i<base+(s===E?3:s===S?3:4);i++){try{const a=await frame(who,s,r,i);m=Math.max(m,a.y1-a.y0);}catch{}}
  return rowScale[k]=TALL[who]*RATIO(s,r)/m;}
const rep=(...a)=>a.flatMap(([s,r,f,n,bob=0])=>Array(n).fill([s,r,f,bob]));
const CLIP=[
 {idle:{0:[E,3,2],1:[E,3,3],2:[S,1,1],3:[S,1,1],4:[B,1,1]},
  walk:{0:rep([F,2,1,3],[F,1,1,3,2],[F,2,2,3],[F,1,1,3,2]),2:rep([S,2,1,2],[S,2,2,1],[S,1,1,3,2],[S,2,5,2],[S,2,4,1],[S,1,1,3,2]),4:rep([B,2,1,3],[B,1,1,3,2],[B,2,2,3],[B,1,1,3,2])},
  run:{0:rep([F,3,1,2,4],[F,3,2,2,2],[F,2,1,2],[F,3,3,2,4],[F,3,4,2,2],[F,2,3,2]),2:rep([S,3,1,2,5],[S,3,2,2,2],[S,4,4,2],[S,3,5,2,5],[S,3,6,2,2],[S,4,4,2]),4:rep([B,3,1,3,3],[B,3,2,3,1],[B,3,3,3,3],[B,3,4,3,1])}},
 {idle:{0:[F,1,1],1:[E,3,3],2:[S,1,1],3:[E,1,3],4:[FB,1,5]},
  walk:{0:rep([F,2,1,3],[F,1,1,3,2],[F,2,2,3],[F,1,1,3,2]),2:rep([S,2,1,2],[S,2,2,1],[S,1,1,3,2],[S,2,4,2],[S,2,3,1],[S,1,1,3,2]),4:rep([FB,2,5,3],[FB,1,5,3,2],[FB,2,7,3],[FB,1,5,3,2])},
  run:{0:rep([F,3,1,2,4],[F,3,2,2,2],[F,1,1,2],[F,3,3,2,4],[F,3,4,2,2],[F,1,1,2]),2:rep([S,3,1,2,5],[S,3,2,2,2],[S,2,5,2],[S,3,4,2,5],[S,3,5,2,2],[S,2,5,2]),4:rep([FB,2,5,3,4],[FB,1,5,3],[FB,2,7,3,4],[FB,1,5,3])}},
 {idle:{0:[E,3,2],1:[E,3,3],2:[S,1,1],3:[E,1,3],4:[FB,1,5]},
  walk:{0:rep([FB,2,1,3],[FB,1,1,3,2],[FB,2,3,3],[FB,1,1,3,2]),2:rep([S,2,1,2],[S,2,2,1],[S,1,1,3,2],[S,2,5,2],[S,2,6,1],[S,1,1,3,2]),4:rep([FB,2,5,3],[FB,1,5,3,2],[FB,2,6,3],[FB,1,5,3,2])},
  run:{0:rep([FB,4,2,3,4],[FB,1,1,3],[FB,4,3,3,4],[FB,1,1,3]),2:rep([S,3,1,2,5],[S,3,2,2,2],[S,2,3,2],[S,3,4,2,5],[S,3,5,2,2],[S,2,3,2]),4:rep([FB,3,7,3,4],[FB,1,5,3],[FB,3,8,3,4],[FB,1,5,3])}}];
export async function put(g,who,[s,r,f,bob=0],x,y,flip,sc=K){
  const a=await frame(who,s,r,f),z=sc*await rowScale(who,s,r,f);
  g.save();g.translate(x,y-bob*sc);g.scale(flip?-z:z,z);g.imageSmoothingQuality='high';g.drawImage(a.c,-a.hx,-a.y1);g.restore();
}
export async function sheets(){
  const out=[];
  for(let w=0;w<3;w++)for(const[name,cols]of[['idle',8],['walk',12],['run',12]]){
    const c=mk(CW*cols,CH*8),g=c.getContext('2d'),clip=CLIP[w][name];
    for(let h=0;h<8;h++){const flip=h>4,m=flip?8-h:h,key=name==='idle'?m:(m===0?0:m===4?4:2);
      for(let i=0;i<cols;i++){const fr=name==='idle'?[...clip[key],[0,0,.5,1,1.4,1,.5,0][i]]:clip[key][i];await put(g,w,fr,i*CW+FX,h*CH+FY,flip);}}
    await save(c,`art/world/${name}${w}.png`);out.push([name+w,c]);}
  return out;
}
