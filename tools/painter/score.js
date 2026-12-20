// The second half of the score: places, lairs, guardians, and the small sounds of the world. node tools/painter/score.js [name...]
const {S,T,rnd,hz,Mix,harp,bell,pad,flute,horn,bass,stab,drum,noise,fx}=require('./band.js');
const want=process.argv.slice(2),go=n=>!want.length||want.includes(n);
const up=(n,k)=>n.replace(/-?\d/,d=>+d+k);
// Reads a tune written as "D5:1 B4:.5 -:1 | …" where the number is beats.
const read=s=>{let t=0;const o=[];for(const w of s.replace(/\|/g,' ').trim().split(/\s+/)){const[n,l]=w.split(':');if(n!=='-')o.push([t,n,+l]);t+=+l;}return[o,t];};
// ---------------------------------------------------------------- the village
if(go('town')){const q=60/104,bar=q*4,
 C={G:['G2','D3','G3','B3','D4'],F:['F#2','D3','F#3','A3','D4'],E:['E2','B2','G3','B3','E4'],C:['C3','G3','C4','E4','G4'],B:['B2','F#3','B3','D4','F#4'],D:['D3','A3','D4','F#4','A4'],A:['A2','E3','A3','C4','E4'],X:['A2','E3','A3','C#4','G4']},
 pr='G F E C G B C D  G F E C A D G G  C G A E C G X D  G F E C A D G G'.split(/\s+/),m=new Mix(bar*pr.length,4),
 a='D5:1 B4:.5 D5:.5 G5:1.5 F#5:.5 | F#5:1 E5:.5 D5:.5 A4:2 | G4:.5 A4:.5 B4:1 E5:1 D5:1 | E5:.5 D5:.5 C5:1 G4:2 |',
 z='C5:.5 B4:.5 A4:1 C5:1 E5:1 | D5:1 A4:.5 B4:.5 C5:1 A4:1 | B4:1.5 A4:.5 G4:2 | G4:3 -:1 |',
 [tune]=read(a+' B4:1 D5:.5 E5:.5 D5:1 B4:1 | D5:1 F#5:1 B4:2 | C5:.5 D5:.5 E5:1 G5:1 E5:1 | D5:3 -:1 |'+a+z+'E5:1.5 F#5:.5 G5:2 | D5:1.5 B4:.5 D5:2 | C5:1 B4:.5 C5:.5 E5:1 C5:1 | B4:3 -:1 | E5:1.5 F#5:.5 G5:1 A5:1 | B5:1.5 A5:.5 G5:2 | E5:1 G5:1 C#5:1 E5:1 | D5:3 -:1 |'+a+z);
 pr.forEach((k,i)=>{const t=i*bar,c=C[k],big=i>=16&&i<24;bass(m,t,q*1.4,c[0],.17);bass(m,t+q*2,q*1.2,c[1],.12);
  [0,2,3,4,2,3,4,3].forEach((x,j)=>harp(m,t+j*q/2+(j%2?q*.07:0)+(rnd()-.5)*.01,c[x],j%4?.12:.16,(j-3.5)*.15));
  pad(m,t,bar,c.slice(2),big?.05:.032,.13);for(let j=0;j<4;j++){noise(m,t+(j+.57)*q,.035,.07,.75,.35);if(j%2)noise(m,t+j*q,.05,.1,.6,-.3);}
  if(i>=8){drum(m,t,.2,70,.4);drum(m,t+q*2.57,.12,92,.3,.2);}if(i%4===3)bell(m,t+q*3,c[4],.06,.5);});
 tune.forEach(([t,n,l])=>{const b=t/4;if(b<8||b>=24)flute(m,t*q,l*q*.92,n,.15);else if(b<16){bell(m,t*q,n,.13,-.1);harp(m,t*q,n,.16,.1);}else{flute(m,t*q,l*q*.94,n,.15);horn(m,t*q,l*q*.9,up(n,-1),.07,.3);}});m.done('town');}
// ---------------------------------------------------------------- open country
if(go('field')){const q=60/126,bar=q*4,
 C={D:['D2','A2','D3','F#3','A3'],A:['C#2','A2','C#3','E3','A3'],B:['B1','F#2','D3','F#3','B3'],G:['G1','D2','B2','D3','G3'],F:['F#1','C#2','A2','C#3','F#3'],E:['E2','B2','E3','G3','B3'],V:['A1','E2','A2','C#3','E3']},
 pr='D A B G D A G V  D A B F G D E V  B G D A B G V V  G V F B E G V V'.split(/\s+/),m=new Mix(bar*pr.length,4),
 [tune]=read('A4:1 D5:1 F#5:1.5 E5:.5 | E5:1 C#5:1 A4:2 | B4:1 D5:1 F#5:1 A5:1 | G5:1.5 F#5:.5 D5:2 | F#5:1 A5:1 F#5:.5 E5:.5 D5:1 | E5:1.5 C#5:.5 E5:2 | D5:.5 E5:.5 D5:1 B4:1 G4:1 | A4:3 -:1 | A4:1 D5:1 F#5:1.5 E5:.5 | E5:1 A5:1 C#5:2 | D5:1 F#5:1 B5:1.5 A5:.5 | A5:1 F#5:1 C#5:2 | B4:.5 D5:.5 G5:1 F#5:1 E5:1 | F#5:1.5 E5:.5 D5:2 | E5:1 G5:1 F#5:.5 E5:.5 D5:1 | C#5:1 E5:1 A4:2 | F#5:3 E5:.5 D5:.5 | D5:2 B4:2 | A4:1 D5:1 F#5:2 | E5:3 -:1 | F#5:2 B5:2 | A5:1 G5:1 D5:2 | E5:1 F#5:1 E5:1 C#5:1 | E5:4 | B4:1 D5:1 G5:2 | A5:1.5 G5:.5 E5:2 | F#5:1 A5:1 C#5:2 | D5:1.5 C#5:.5 B4:2 | E5:1 F#5:1 G5:1 B5:1 | A5:1 G5:1 D5:2 | E5:2 C#5:1 D5:1 | E5:3 -:1');
 pr.forEach((k,i)=>{const t=i*bar,c=C[k],soft=i>=16&&i<24;[0,1.5,2,3.5].forEach((x,j)=>bass(m,t+x*q,q*(j%2?.4:1.2),j===3?up(c[1],0):up(c[0],1),.17));
  [0,1,2,3,4,3,2,3].forEach((x,j)=>harp(m,t+j*q/2+(rnd()-.5)*.008,up(c[x],1),j%4?.1:.14,(j-3.5)*.16));pad(m,t,bar,c.slice(2).map(n=>up(n,1)),soft?.055:.042,soft?.12:.17);
  if(!soft){for(const[x,v,f]of[[0,.42,66],[1.5,.2,84],[2,.34,66],[3,.16,104],[3.5,.2,84]])drum(m,t+x*q,v,f,.4,(x-2)*.15);for(let j=0;j<8;j++)noise(m,t+j*q/2,j%2?.028:.045,.06,.78,.3);}else{drum(m,t,.26,58,.7);if(i===23)for(let j=0;j<8;j++)drum(m,t+j*q/2,.12+.03*j,90+j*5,.25,.2);}
  if(i%8===0)noise(m,t,.14,1.8,.3);if(i%4===3)bell(m,t+q*3,up(c[4],1),.05,.5);});
 tune.forEach(([t,n,l])=>{const b=t/4;if(b<8)horn(m,t*q,l*q*.92,n,.17);else if(b<16){horn(m,t*q,l*q*.92,n,.14);flute(m,t*q,l*q*.9,n,.1,.25);}else if(b<24)flute(m,t*q,l*q*.95,n,.16);else{horn(m,t*q,l*q*.92,n,.17);bell(m,t*q,n,.06,.35);}});m.done('field');}
// ---------------------------------------------------------------- sun and sand: a hijaz tune over a hand drum
if(go('desert')){const q=60/98,bar=q*4,
 C={D:['D2','A2','D3','F#3','A3'],E:['D#2','A#2','D#3','G3','A#3'],G:['G1','D2','A#2','D3','G3'],C:['C2','G2','C3','D#3','G3']},
 pr='D D E D G D C D G C E D  D D E D G D C D G C E D'.split(/\s+/),m=new Mix(bar*pr.length,4),
 one='D5:1.5 D#5:.5 F#5:1 D#5:.5 D5:.5 | D#5:.5 D5:.5 C5:.5 A#4:.5 A4:2 | G4:1 A#4:1 C5:.5 D#5:.5 D5:1 | F#5:1 D#5:.5 D5:.5 D5:2 | G5:1.5 A5:.5 A#5:1 A5:1 | G5:.5 F#5:.5 D#5:.5 F#5:.5 D5:2 | C5:1 D#5:1 D5:.5 C5:.5 A#4:1 | A4:1 C5:.5 A#4:.5 A4:2 | A#5:1.5 A5:.5 G5:2 | G5:1 F5:.5 D#5:.5 C5:2 | A#4:.5 D#5:.5 G5:1 F5:1 D#5:1 | F#5:1 G5:.5 F#5:.5 D5:2 |',[tune]=read(one+one);
 pr.forEach((k,i)=>{const t=i*bar,c=C[k];pad(m,t,bar,[up(c[1],0),up(c[2],0),up(c[4],0)],.045,.1);bass(m,t,q*1.4,up(c[0],1),.17);bass(m,t+2*q,q*.8,up(c[1],0),.13);
  for(const[x,dum]of[[0,1],[.5,0],[1.5,0],[2,1],[3,0]]){if(dum)drum(m,t+x*q,.5,78,.45);else{noise(m,t+x*q,.12,.07,.55,.2);drum(m,t+x*q,.12,230,.09,.2);}}if(i>=4)for(let j=0;j<16;j++)if(j%4)noise(m,t+j*q/4,.022,.04,.8,-.35);
  [0,2,3,4,3,2,4,3].forEach((x,j)=>{if(i%12>1||j%2===0)harp(m,t+j*q/2,up(c[x],1),.1,(j-3.5)*.15);});});
 tune.forEach(([t,n,l])=>{const b=t/4;if(b<12)flute(m,t*q,l*q*.95,n,.17);else{harp(m,t*q,n,.24,.1);harp(m,t*q+.03,up(n,1),.07,.3);if(b>=16)flute(m,t*q,l*q*.95,n,.11,-.3);}if(l>=1.5&&b<12)bell(m,(t+l-.5)*q,up(n,0),.025,.6);});m.done('desert');}
// ---------------------------------------------------------------- inside a lair
if(go('boss')){const q=60/84,bar=q*4,
 C={c:['C2','G2','C3','D#3','G3'],a:['G#1','D#2','G#2','C3','D#3'],f:['F1','C2','G#2','C3','F3'],g:['G1','D2','B2','D3','G3'],e:['D#2','A#2','D#3','G3','A#3'],d:['D2','G#2','C3','F3','G#3']},
 pr='c c a a f f g g c e a f d g c g'.split(' '),m=new Mix(bar*pr.length,5),
 [tune]=read('G4:3 G#4:1 | G4:2 D#4:2 | C5:3 D5:1 | D#5:2 C5:2 | G#4:1 C5:1 F5:2 | D#5:1 D5:1 C5:2 | B4:3 C5:1 | D5:4 | G5:2 D#5:2 | G5:1 F5:1 D#5:1 A#4:1 | C5:2 D#5:2 | F5:1 D#5:1 C5:2 | D5:1 F5:1 G#5:2 | G5:1 F5:1 D5:1 B4:1 | C5:4 | B4:3 -:1');
 pr.forEach((k,i)=>{const t=i*bar,c=C[k];pad(m,t,bar,[c[2],c[3],c[4]].map(n=>up(n,1)),.05,.1);for(let j=0;j<8;j++)bass(m,t+j*q/2,q*.4,up(c[0],1),j%4?.1:.18);drum(m,t,.4,54,.9);drum(m,t+q*.5,.2,54,.7);if(i>=8){drum(m,t+q*2,.3,54,.9);drum(m,t+q*2.5,.16,54,.7);}
  [4,3,2,3].forEach((x,j)=>bell(m,t+(j+.5)*q,up(c[x],2),.035,(j%2?.6:-.6)));if(i%4===0)noise(m,t,.1,3,.12);});
 tune.forEach(([t,n,l])=>{const b=t/4;if(b<8){bell(m,t*q,n,.12);flute(m,t*q,l*q*.95,n,.06,.3);}else{horn(m,t*q,l*q*.94,n,.14);bell(m,t*q,up(n,1),.04,.4);}});m.done('boss');}
// ---------------------------------------------------------------- a guardian wakes
if(go('boss2')){const q=60/164,bar=q*4,
 C={D:['D2','A2','D3','F3','A3'],B:['A#1','F2','A#2','D3','F3'],C:['C2','G2','C3','E3','G3'],G:['G1','D2','A#2','D3','G3'],A:['A1','E2','A2','C#3','E3'],F:['F1','C2','A2','C3','F3']},
 pr='D D B C D D G A B C D F G B A A F C G D B F G A B C D F G B A A'.split(' '),m=new Mix(bar*pr.length,3),
 tail='D5:1 F5:1 A#5:2 | C6:1 A#5:1 G5:2 | A5:3 G5:.5 F5:.5 | A5:2 C6:2 | A#5:1.5 A5:.5 G5:1 D5:1 | F5:2 A#5:2 | A5:3 G5:1 | E5:1 C#5:1 A4:2 |',
 [tune]=read('D5:1.5 E5:.5 F5:1 A5:1 | G5:.5 F5:.5 E5:1 D5:2 | F5:1.5 G5:.5 A#5:2 | A5:1 G5:1 E5:2 | D5:1.5 E5:.5 F5:1 A5:1 | D6:2 A5:2 | A#5:1 A5:1 G5:2 | E5:2 C#5:2 |'+tail+'C5:1 F5:1 A5:2 | G5:1.5 F5:.5 E5:2 | A#4:1 D5:1 G5:2 | F5:1.5 E5:.5 D5:2 | D5:1 F5:1 A#5:1 D6:1 | C6:2 A5:2 | A#5:1 G5:1 D5:2 | C#5:1 E5:1 A5:2 |'+tail);
 pr.forEach((k,i)=>{const t=i*bar,c=C[k];for(let j=0;j<16;j++)stab(m,t+j*q/4,up([c[2],c[3],c[4],c[3]][j%4],1),j%4?.06:.11,j%2?.45:-.45);for(let j=0;j<8;j++)bass(m,t+j*q/2,q*.4,up(j%4===3?c[1]:c[0],1),.21);pad(m,t,bar,c.slice(2).map(n=>up(n,1)),.05,.2);
  for(const[x,v,f]of[[0,.6,70],[.75,.3,70],[1.5,.42,70],[2,.55,88],[3,.5,70],[3.5,.36,104]])drum(m,t+x*q,v,f,.4,(x-2)*.12);noise(m,t+q,.2,.18,.5);noise(m,t+3*q,.22,.2,.5);for(let j=0;j<8;j++)noise(m,t+j*q/2,.04,.05,.78,.3);
  if(i%8===0)noise(m,t,.26,2,.22);if(i%8===7)for(let j=0;j<8;j++)drum(m,t+(2+j/4)*q,.26+.04*j,110+j*9,.2,(j%2-.5)*.6);if(i%4===0)bell(m,t,up(c[4],1),.08,0);});
 tune.forEach(([t,n,l])=>{const b=t/4;horn(m,t*q,l*q*.92,up(n,-1),.15,-.3);horn(m,t*q,l*q*.92,n,.14,.15);if(b>=8)flute(m,t*q,l*q*.9,n,.05,.35);});m.done('boss2');}
// ---------------------------------------------------------------- small sounds
const A=(n,...r)=>go(n)&&fx(n,...r);
A('sfx_step',.1,m=>{m.add(0,.09,x=>.5*S(T*(150-500*x)*x)*Math.exp(-x*60),{wet:.02});noise(m,0,.16,.05,.35);},.05);
A('sfx_jump',.25,m=>{let lp=0;m.add(0,.26,x=>{const r=rnd()*2-1;lp+=(r-lp)*(.1+x*1.4);return(r-lp)*.34*Math.sin(Math.PI*x/.26);},{wet:.06});m.add(0,.2,x=>.16*S(T*(260+900*x)*x)*Math.exp(-x*14),{wet:.06});},.15);
A('sfx_spot',.3,m=>{stab(m,0,'D6',.3);stab(m,.09,'A6',.36,0,.2);bell(m,.09,'A5',.16);},.6);
A('sfx_lever',.4,m=>{noise(m,0,.5,.05,.4);m.add(0,.1,x=>.5*S(T*210*x)*Math.exp(-x*40));m.add(.16,.2,x=>.5*S(T*140*x)*Math.exp(-x*26));noise(m,.16,.6,.07,.5);for(const f of[820,1240])m.add(.16,.4,x=>.1*S(T*f*x)*Math.exp(-x*14),{wet:.3});},.5);
A('sfx_gate',1.3,m=>{let lp=0;m.add(0,1.2,x=>{const r=rnd()*2-1;lp+=(r-lp)*.06;return lp*2.2*Math.min(1,x*9)*Math.max(0,1-x/1.2)*(.75+.25*S(T*13*x));},{wet:.3});drum(m,1.12,.8,60,.6);for(const f of[310,466,702])m.add(1.12,.8,x=>.12*S(T*f*x)*Math.exp(-x*7),{wet:.4});},.9);
A('sfx_chest',.9,m=>{let ph=0;m.add(0,.32,x=>{ph+=(120+260*x+30*S(T*21*x))/32000;return .16*((ph%1)*2-1)*Math.sin(Math.PI*x/.32);},{wet:.15});drum(m,.3,.4,110,.2);['G5','B5','D6','G6'].forEach((n,i)=>bell(m,.36+i*.07,n,.16,(i%3-1)*.5));},1.6);
A('sfx_door',.5,m=>{let ph=0;m.add(0,.26,x=>{ph+=(90+150*x)/32000;return .1*((ph%1)*2-1)*Math.sin(Math.PI*x/.26);});drum(m,.26,.7,82,.3);noise(m,.26,.3,.06,.3);},.4);
A('sfx_coin',.25,m=>{bell(m,0,'B5',.2);bell(m,.07,'E6',.26);for(const f of[3140,4710])m.add(0,.2,x=>.06*S(T*f*x)*Math.exp(-x*22),{wet:.2});},.9);
A('sfx_rest',2.2,m=>{['D5','A4','F#4','A4','D5','F#5','A5'].forEach((n,i)=>{harp(m,i*.28,n,.2,(i%3-1)*.4);bell(m,i*.28,n,.06);});pad(m,0,2,['D3','A3','F#4'],.06,.12);},2.2);
A('sfx_equip',.35,m=>{let lp=0;m.add(0,.18,x=>{const r=rnd()*2-1;lp+=(r-lp)*.3;return(r-lp)*.3*Math.sin(Math.PI*x/.18);},{wet:.05});for(const f of[1180,1770,2630])m.add(.13,.35,x=>.14*S(T*f*x)*Math.exp(-x*15),{wet:.25});},.5);
A('sfx_forge',1.2,m=>{[0,.34,.68].forEach((t,i)=>{for(const f of[740,1109,1663,2490])m.add(t,.7,x=>.16*S(T*f*(1+i*.02)*x)*Math.exp(-x*8),{wet:.35});noise(m,t,.5,.05,.6);});bell(m,.9,'D6',.16);bell(m,.98,'A6',.16);},1.4);
A('sfx_battle',.9,m=>{let lp=0;m.add(0,.6,x=>{const r=rnd()*2-1;lp+=(r-lp)*(.05+x*.8);return(r-lp*.6)*.4*Math.sin(Math.PI*x/.6);},{wet:.3});drum(m,.42,.9,66,.7);['A3','C4','E4','A4'].forEach((n,i)=>horn(m,.42,.4,n,.16,(i-1.5)*.3));},1.1);
A('sfx_beam',.9,m=>{let ph=0;m.add(0,.85,x=>{ph+=(420+60*S(T*17*x)+260*x)/32000;const e=Math.min(1,x*16)*Math.max(0,1-x/.85);return .2*e*(S(T*ph)+.5*S(T*ph*2.01)+.3*S(T*ph*3.02));},{wet:.4});bell(m,.05,'D6',.14);},1);
A('sfx_burst',.7,m=>{drum(m,0,.95,58,.7);noise(m,0,.5,.6,.12);noise(m,.02,.2,.5,.5);['D5','A5','F#6'].forEach((n,i)=>bell(m,.06+i*.05,n,.12,(i-1)*.6));},1.4);
