// The glowing ring under the heroine's feet.
import {mk,save} from './lib.js';
export async function main(){const c=mk(320,320),g=c.getContext('2d');g.translate(160,160);g.strokeStyle=g.fillStyle='#fff';const ring=(r,w,a,b)=>{g.save();g.globalAlpha=a;if(b)g.filter='blur('+b+'px)';g.beginPath();g.arc(0,0,r,0,7);g.lineWidth=w;g.stroke();g.restore();};
 const z=g.createRadialGradient(0,0,20,0,0,130);z.addColorStop(0,'rgba(255,255,255,.28)');z.addColorStop(1,'rgba(255,255,255,0)');g.fillStyle=z;g.fillRect(-160,-160,320,320);g.fillStyle='#fff';ring(122,22,.4,9);ring(122,8,1);ring(96,4,.75);
 for(let i=0;i<8;i++){g.save();g.rotate(i*Math.PI/4);g.beginPath();g.moveTo(0,-152);g.lineTo(i%2?8:13,-122);g.lineTo(0,i%2?-104:-78);g.lineTo(i%2?-8:-13,-122);g.closePath();g.fill();g.restore();}
 for(let i=0;i<24;i++){g.save();g.rotate(i*Math.PI/12+.13);g.globalAlpha=.7;g.fillRect(-2,-112,4,9);g.restore();}
 await save(c,'art/ui/fx_ring.png');document.body.append(Object.assign(document.createElement('pre'),{textContent:'LOG ok'}));}
