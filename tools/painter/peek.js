// Zoomed crops with a coordinate grid: ?job=peek&c=file,x,y,w,h,zoom;...
import {mk,img,save} from './lib.js';
export async function main(){const P=new URLSearchParams(location.search),list=P.get('c').split(';');let n=0;
 for(const s of list){const a=s.split(','),[x,y,w,h,z]=a.slice(1).map(Number),im=await img('ref/'+a[0]+'.webp'),c=mk(w*z,h*z),g=c.getContext('2d');g.imageSmoothingQuality='high';g.drawImage(im,x,y,w,h,0,0,w*z,h*z);
  const st=w>700?100:w>300?50:20;g.font='bold 13px sans-serif';g.lineWidth=1;for(let i=Math.ceil(x/st)*st;i<x+w;i+=st){g.strokeStyle='rgba(255,255,255,.35)';g.beginPath();g.moveTo((i-x)*z,0);g.lineTo((i-x)*z,h*z);g.stroke();g.fillStyle='#000';g.fillRect((i-x)*z,0,32,15);g.fillStyle='#ff0';g.fillText(i,(i-x)*z+2,12);}
  for(let i=Math.ceil(y/st)*st;i<y+h;i+=st){g.strokeStyle='rgba(255,255,255,.35)';g.beginPath();g.moveTo(0,(i-y)*z);g.lineTo(w*z,(i-y)*z);g.stroke();g.fillStyle='#000';g.fillRect(0,(i-y)*z,32,15);g.fillStyle='#ff0';g.fillText(i,2,(i-y)*z+12);}
  await save(c,`tools/painter/out/peek${n++}.png`);}}
