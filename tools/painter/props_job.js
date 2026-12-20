import * as P from './props.js';import {RAMP} from './brush.js';import {mk,save} from './lib.js';
export async function main(){const c=mk(2000,1250),g=c.getContext('2d');g.fillStyle='#6aa54e';g.fillRect(0,0,2000,1250);
 const put=(p,x,y)=>g.drawImage(p.c,x-p.ax,y-p.ay,p.w,p.h);
 put(P.house({seed:3,w:220,d:180,h:165,rise:118,thatch:true,roof:RAMP.straw,flower:'#f38fae',moss:true}),260,400);
 put(P.house({seed:8,w:190,d:170,h:160,rise:112,roof:RAMP.roof,flower:'#f7d46a',door:.12,win:.62,shutter:RAMP.blue,doorRamp:RAMP.wood}),720,390);
 put(P.tree(1,RAMP.green),1150,440);put(P.tree(2,RAMP.pink,350,'puff'),1480,440);put(P.tree(5,RAMP.teal,390),1810,450);
 put(P.pine(3,RAMP.teal),130,960);put(P.pine(4,RAMP.green,280),320,960);put(P.tree(7,RAMP.lilac,330,'puff'),560,980);
 put(P.bush(1,RAMP.green,120,'#f7a3bb'),800,960);put(P.bush(2,RAMP.teal,100),930,960);put(P.rock(1,100),1060,960);put(P.rock(5,60),1150,960);put(P.pillow(1,150),1290,960);put(P.pillow(2,120,RAMP.pink,RAMP.cream),1450,960);put(P.mushroom(1),1570,960);put(P.lamp(),1660,960);put(P.sign(),1760,960);put(P.well(),1890,970);
 put(P.fence(1),100,1150);put(P.stump(),320,1150);put(P.plant(1,24,RAMP.green),420,1150);
 const idle=await (await import('./lib.js')).img('/art/world/idle0.png');g.drawImage(idle,0,0,240,300,480,1150-181,160,200);g.drawImage(idle,0,0,240,300,470,470-181,160,200);
 await save(c,'tools/painter/out/props.png');}
