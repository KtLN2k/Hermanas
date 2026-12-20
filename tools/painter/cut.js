// Cutting tools for the supplied paintings.
import {mk,img} from './lib.js';
const cache={};export const ref=async f=>cache[f]??=await img('ref/'+f+'.webp');
export async function crop(f,x,y,w,h,s=1){const c=mk(w*s,h*s),g=c.getContext('2d',{willReadFrequently:true});g.imageSmoothingQuality='high';g.drawImage(await ref(f),x,y,w,h,0,0,w*s,h*s);return c;}
/** Remove the dark panel behind an object: flood in from the border, fade by distance from the panel colour. */
export function unpanel(c,lo=16,hi=62,blank=[]){const g=c.getContext('2d',{willReadFrequently:true}),W=c.width,H=c.height;const I=g.getImageData(0,0,W,H),d=I.data;
 const s=[[],[],[]];for(let x=0;x<W;x++)for(const y of[0,1,H-2,H-1]){const i=(y*W+x)*4;for(let k=0;k<3;k++)s[k].push(d[i+k]);}for(let y=0;y<H;y++)for(const x of[0,1,W-2,W-1]){const i=(y*W+x)*4;for(let k=0;k<3;k++)s[k].push(d[i+k]);}
 const bg=s.map(a=>a.sort((p,q)=>p-q)[a.length>>1]);for(const[x,y,w,h]of blank)for(let j=y;j<y+h;j++)for(let i=x;i<x+w;i++){const o=(j*W+i)*4;d[o]=bg[0];d[o+1]=bg[1];d[o+2]=bg[2];}
 const D=new Float32Array(W*H);for(let i=0;i<W*H;i++)D[i]=Math.max(Math.abs(d[i*4]-bg[0]),Math.abs(d[i*4+1]-bg[1]),Math.abs(d[i*4+2]-bg[2])*.8);
 const seen=new Uint8Array(W*H),q=[];for(let x=0;x<W;x++)q.push(x,(H-1)*W+x);for(let y=0;y<H;y++)q.push(y*W,y*W+W-1);
 while(q.length){const i=q.pop();if(seen[i]||D[i]>hi)continue;seen[i]=1;const x=i%W;if(x)q.push(i-1);if(x<W-1)q.push(i+1);if(i>=W)q.push(i-W);if(i<W*(H-1))q.push(i+W);}
 for(let i=0;i<W*H;i++)if(seen[i]){let a=Math.max(0,Math.min(1,(D[i]-lo)/(hi-lo)));a=a*a;d[i*4+3]=a*255;if(a>0.02)for(let k=0;k<3;k++)d[i*4+k]=Math.max(0,Math.min(255,bg[k]+(d[i*4+k]-bg[k])/Math.max(a,.35)));}
 g.putImageData(I,0,0);return c;}
export function trim(c,pad=2){const g=c.getContext('2d',{willReadFrequently:true}),W=c.width,H=c.height,d=g.getImageData(0,0,W,H).data;let a=W,b=H,e=0,f=0;for(let y=0;y<H;y++)for(let x=0;x<W;x++)if(d[(y*W+x)*4+3]>26){a=Math.min(a,x);b=Math.min(b,y);e=Math.max(e,x);f=Math.max(f,y);}a=Math.max(0,a-pad);b=Math.max(0,b-pad);e=Math.min(W-1,e+pad);f=Math.min(H-1,f+pad);const o=mk(e-a+1,f-b+1);o.getContext('2d').drawImage(c,-a,-b);return o;}
