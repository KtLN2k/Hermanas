import {sheets,CW,CH} from './sisters.js';
export async function main(){const s=await sheets();const c=document.createElement('canvas');c.width=1700;c.height=1500;const g=c.getContext('2d');g.fillStyle='#3f7a4c';g.fillRect(0,0,1700,1500);
 let y=0;for(const[w,cols]of[[0,0],[1,0],[2,0]]){const pick=[['idle',0,[0,1,2,3,4]],['walk',0,[0]],['walk',2,[0]],['walk',4,[0]],['run',2,[0]],['run',0,[0]]];
  let x=0;const idle=s.find(q=>q[0]==='idle'+w)[1];for(const h of[0,1,2,3,4,6]){g.drawImage(idle,0,h*CH,CW,CH,x,y,160,200);x+=100;}
  for(const[n,h]of[['walk',0],['walk',2],['walk',4]]){const sh=s.find(q=>q[0]===n+w)[1];for(const i of[0,4,7]){g.drawImage(sh,i*CW,h*CH,CW,CH,x,y,160,200);x+=100;}}
  x=0;y+=200;for(const h of[0,2,4])for(const i of[0,2,4,7,9]){const sh=s.find(q=>q[0]==='run'+w)[1];g.drawImage(sh,i*CW,h*CH,CW,CH,x,y,160,200);x+=104;}
  y+=210;}
 const{save}=await import('./lib.js');await save(c,'tools/painter/out/sisters.png');}
