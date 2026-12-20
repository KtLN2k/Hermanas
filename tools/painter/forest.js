import {RAMP,ink,poly,board,beam} from './brush.js';import {rng} from './lib.js';import * as P from './props.js';import {land,stairs,bridge} from './land.js';import {points} from './common.js';
const W=2496,H=1560;
export function rail(w,seed=3){const R=rng(seed),[c,g]=board(w+30,74);g.save();g.translate(15,62);const arc=t=>-Math.sin(t*Math.PI)*13,n=Math.round(w/46);for(const y of[-38,-18]){g.beginPath();for(let i=0;i<=20;i++){const t=i/20;g[i?'lineTo':'moveTo'](t*w,y+arc(t));}g.lineWidth=10;g.strokeStyle='#2f1d2b';g.stroke();g.lineWidth=6.4;g.strokeStyle=RAMP.wood[3];g.stroke();g.lineWidth=1.8;g.save();g.translate(0,-1.6);g.strokeStyle=RAMP.wood[5];g.stroke();g.restore();}for(let i=0;i<=n;i++){const t=i/n;beam(g,R,t*w-6,-50+arc(t),12,54);g.beginPath();g.arc(t*w,-52+arc(t),7.5,0,7);g.fillStyle=RAMP.wood[4];g.fill();ink(g,2);}g.restore();return{c,w:w+30,h:74,ax:15,ay:62,noflip:1,flat:1};}
export function waterfall(g,R,x,y,w,h,c=['#1b87a0','#37b3b9','#8fe0d2','#effdf6']){g.save();g.beginPath();g.moveTo(x-w*.46,y-6);g.lineTo(x+w*.46,y-6);g.lineTo(x+w*.54,y+h);g.lineTo(x-w*.54,y+h);g.closePath();g.fillStyle=c[1];g.fill();g.clip();for(let i=0;i<w*1.6;i++){const a=x+(R()-.5)*w*1.05,b=y-10+R()*h,l=18+R()*50;g.strokeStyle=c[R()*4|0];g.globalAlpha=.75;g.lineWidth=1.5+R()*4;g.beginPath();g.moveTo(a,b);g.quadraticCurveTo(a+(a-x)*.05,b+l/2,a+(a-x)*.08,b+l);g.stroke();}g.restore();for(const s of[-1,1]){g.beginPath();g.moveTo(x+s*w*.46,y-6);g.lineTo(x+s*w*.54,y+h);ink(g,2.6);}for(let i=0;i<46;i++){const a=x+(R()-.5)*w*1.25,r=5+R()*11;g.globalAlpha=.85;g.fillStyle=R()<.35?c[2]:c[3];g.beginPath();g.ellipse(a,y+h+(R()-.4)*16,r*1.3,r*.75,0,0,7);g.fill();}g.globalAlpha=1;}
const solid=(p,r,sway=0)=>({...p,solid:r,sway});
export function greens(ex={}){const G=RAMP.green,T=RAMP.teal;return{
 oak1:solid(P.tree(1,G,385),34,1),oak2:solid(P.tree(12,G,340),32,1),teal1:solid(P.tree(5,T,395),34,1),moss1:solid(P.tree(21,RAMP.moss,350),32,1),
 puff1:solid(P.tree(2,RAMP.pink,350,'puff'),32,1),puff2:solid(P.tree(7,RAMP.lilac,335,'puff'),32,1),pine1:solid(P.pine(3,T,330),24,1),pine2:solid(P.pine(4,G,285),22,1),
 bush1:solid(P.bush(1,G,118,'#f7a3bb'),36),bush2:solid(P.bush(2,T,100),32),bush3:solid(P.bush(6,G,84,'#fbe08a'),26),rock1:solid(P.rock(1,104),40),rock2:solid(P.rock(5,62),24),
 pil1:solid(P.pillow(1,150),54),pil2:solid(P.pillow(2,118,RAMP.pink),44),pil3:solid(P.pillow(3,132,RAMP.blue),48),mush1:solid(P.mushroom(1,74),20),mush2:solid(P.mushroom(2,52,RAMP.lilac),14),
 lamp:solid(P.lamp(),12),fence:{...P.fence(1,3),noflip:1},stump:solid(P.stump(),20),sign:solid(P.sign(),10),well:solid(P.well(),62),...ex};}
export async function main(){
 const move={guest:[53,50],trail2:[45,76],memory:[30.5,82.5],sun2:[22,40],friend:[26.5,51.5],store:[17.5,62]};
 const defs=greens({nona:P.house({seed:3,w:225,d:185,h:182,rise:122,thatch:true,roof:RAMP.straw,flower:'#f38fae',moss:true}),shop:P.house({seed:8,w:175,d:165,h:174,rise:106,flower:'#f7d46a',door:.1,win:.6,shutter:RAMP.blue,doorRamp:RAMP.wood}),railA:rail(196),elder:solid(P.tree(31,RAMP.moss,520),52,1)});
 await land({name:'forest',W,H,seed:11,defs,move,points:await points(2,W,H,move),
  grass:['#3f7f4b','#559a4c','#6fb04f','#8cc455'],path:['#8a6146','#c39a63','#d9b677','#ecd298'],bloom:['#f7a6bd','#fff2c4','#bfa3ea','#f9d56e'],flowers:80,lilies:120,
  rivers:[[[[905,345],[892,520],[852,690],[872,860],[972,1000],[988,1130],[945,1300],[895,1640]],122]],
  terraces:[{h:108,p:[[0,0],[W,0],[W,232],[2300,262],[2050,236],[1800,262],[1500,238],[1240,266],[1000,246],[820,250],[600,232],[330,262],[0,240]]},
   {h:64,p:[[1560,0],[1490,585],[1535,668],[1610,704],[1800,712],[1935,656],[2060,606],[2300,598],[W,604],[W,0]]}],
  paths:[[[[1190,1000],[1090,870],[970,795],[760,790],[650,720],[560,570]],62],[[[1190,1000],[1400,935],[1610,905],[1706,810],[1706,690],[1850,580],[2010,505]],58],[[[1400,935],[1560,1060],[1800,1130],[2110,1170]],56],[[[760,790],[620,880],[470,985],[400,1000]],54],[[[1190,1000],[1205,1150],[1330,1260],[1350,1640]],60],[[[1700,810],[1880,812],[1990,835]],48]],
  yards:[[1190,990,120,66],[560,570,95,44],[420,990,80,40],[1985,835,66,36]],
  open:[[[752,742],[972,742],[972,852],[752,852]],[[1640,650],[1772,650],[1772,800],[1640,800]]],
  paint(g,{R}){waterfall(g,R,905,246,96,112);stairs(g,1650,704,112,74,RAMP.stone,5);bridge(g,R,764,738,196,112);
   for(const y of[738]){const r=rail(196,8);g.drawImage(r.c,764-15,y-62+6,r.w,r.h);}},
  props:[['nona',655,418,0],['shop',330,838,0],['railA',764,856,0],['elder',2140,430,0],['lamp',735,745,0],['lamp',1000,742,1],['sign',1268,908,0],['well',520,1135,0],['fence',205,985,0],['pil1',1330,1050,0],['pil2',1035,965,0],['pil3',1500,800,0],['mush1',1100,470,0],['stump',1780,960,0],['rock1',1476,700,0],['bush1',1440,720,0],['rock2',1010,395,0],['rock1',800,392,0],['puff1',1180,405,0],['teal1',1790,418,0],['puff2',1500,405,0]],
  scatter:[{ids:['oak1','pine1','oak2','teal1','pine2','puff1'],n:26,area:[0,110,W,225],gap:78,keep:0,r:8,over:1},{ids:['oak1','teal1','oak2','puff2','pine1'],n:13,area:[10,400,205,1540],gap:105,keep:60,r:20},{ids:['oak2','teal1','pine1','moss1','puff1'],n:13,area:[2290,330,2490,1540],gap:105,keep:60,r:20},
   {ids:['oak1','puff1','teal1','puff2','pine2','moss1'],n:13,area:[270,430,2240,1330],gap:200,keep:88,r:44},{ids:['bush1','bush2','bush3'],n:24,area:[200,1430,2350,1545],gap:70,keep:60,r:24},{ids:['oak1','puff2','teal1'],n:5,area:[180,1600-70,2350,1556],gap:380,keep:40,r:10},
   {ids:['bush1','bush2','bush3','mush1','mush2','rock2','pil2','rock1','stump'],n:17,area:[250,390,2260,1420],gap:190,keep:88,r:40,group:4}],
  stand:[[1190,985],[560,560],[860,800],[1708,640]]});
}
