// The sound of places, under the music: birds, sea, wind, crickets, fire and dripping caves.
// node tools/painter/amb.js — writes music/amb_<name>.wav (22 kHz stereo, seamless loops)
const fs=require('fs'),path=require('path'),SR=22050,out=path.resolve(__dirname,'../../music');
let seed=11;const rnd=()=>{seed=seed+0x6D2B79F5|0;let t=Math.imul(seed^seed>>>15,1|seed);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296;};
const S=Math.sin,T=Math.PI*2;
class Mix{constructor(sec){this.n=sec*SR|0;this.L=new Float32Array(this.n);this.R=new Float32Array(this.n);}
 // everything wraps around, so the loop has no seam
 add(t,d,f,pan=0){const a=Math.round(t*SR),n=d*SR|0,l=Math.cos((pan+1)*Math.PI/4),r=Math.sin((pan+1)*Math.PI/4);for(let i=0;i<n;i++){const v=f(i/SR,i),k=(a+i)%this.n;this.L[k]+=v*l;this.R[k]+=v*r;}}
 echo(ms,g){for(const s of[this.L,this.R]){const d=Math.round(ms*SR/1000)+(s===this.R?137:0),c=Float32Array.from(s);for(let pass=0;pass<3;pass++)for(let i=0;i<this.n;i++)s[i]+=c[(i-d*(pass+1)+this.n*4)%this.n]*g**(pass+1);}}
 done(name,peak){let pk=0;for(let i=0;i<this.n;i++)pk=Math.max(pk,Math.abs(this.L[i]),Math.abs(this.R[i]));const g=peak/pk,b=Buffer.alloc(44+this.n*4);
  b.write('RIFF',0);b.writeUInt32LE(36+this.n*4,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(2,22);b.writeUInt32LE(SR,24);b.writeUInt32LE(SR*4,28);b.writeUInt16LE(4,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(this.n*4,40);
  for(let i=0;i<this.n;i++){b.writeInt16LE(Math.round(this.L[i]*g*32767),44+i*4);b.writeInt16LE(Math.round(this.R[i]*g*32767),46+i*4);}
  fs.writeFileSync(path.join(out,'amb_'+name+'.wav'),b);console.log(name,(this.n/SR).toFixed(0)+'s',(b.length/1e6).toFixed(1)+'MB');}}
// a sound that never stops: it runs one second past the end and fades across the seam
const long=(m,f,pan=0)=>{const L=m.n/SR;m.add(0,L+1,(x)=>{const e=x<1?S(Math.PI*.5*x):x>L?Math.cos(Math.PI*.5*(x-L)):1;return f(x)*e;},pan);};
// a slow, breathing bed of filtered noise (leaves, distant air)
const bed=(m,v,k,slow=.07,pan=0)=>{let lp=0,l2=0;const ph=rnd()*T;long(m,(x)=>{const r=rnd()*2-1;lp+=(r-lp)*k;l2+=(lp-l2)*k;const sw=.55+.45*S(T*slow*x+ph)*S(T*slow*.37*x+ph*2);return l2*v*sw;},pan);};
// one songbird: a little phrase of rising and falling whistles
const bird=(m,t,pitch,pan,v=.14)=>{const kind=rnd()*3|0,n=3+(rnd()*5|0);let at=t;for(let i=0;i<n;i++){const d=.05+rnd()*.07,f0=pitch*(1+(rnd()-.5)*.25),f1=f0*(kind===0?1.35:kind===1?.72:1+.4*S(i)),ph={p:0};
  m.add(at,d,x=>{const q=x/d,f=f0+(f1-f0)*q;ph.p+=f/SR;return v*S(T*ph.p)*S(Math.PI*q)**1.5;},pan);at+=d+.02+rnd()*.05;}};
const surf=(m,t,v,d,pan)=>{let lp=0,hp=0;m.add(t,d,x=>{const q=x/d,e=Math.sin(Math.PI*Math.min(1,q*1.3))**2*(q<.77?1:Math.max(0,1-(q-.77)/.23)),r=rnd()*2-1;lp+=(r-lp)*(.04+.18*e);hp+=(lp-hp)*.02;return(lp-hp)*v*e;},pan);};
const chirp=(m,t,f,pan,v)=>{m.add(t,.22,x=>v*S(T*f*x)*(.5+.5*S(T*34*x))*S(Math.PI*x/.22),pan);};
const crack=(m,t,v,pan)=>{const d=.004+rnd()*.012;let lp=0;m.add(t,d,x=>{const r=rnd()*2-1;lp+=(r-lp)*.6;return lp*v*(1-x/d);},pan);};
const drip=(m,t,f,v,pan)=>{const ph={p:0};m.add(t,.35,x=>{ph.p+=f*(1+.9*Math.exp(-x*40))/SR;return v*S(T*ph.p)*Math.exp(-x*14)*Math.min(1,x*2000);},pan);};
const want=process.argv.slice(2),go=n=>!want.length||want.includes(n);
if(go('birds')){const m=new Mix(24);bed(m,.05,.05,.05,-.3);bed(m,.05,.05,.06,.3);for(let t=.3;t<24;t+=.9+rnd()*2.6)bird(m,t,2400+rnd()*1900,(rnd()-.5)*1.6,.06+rnd()*.08);m.echo(170,.22);m.done('birds',.5);}
if(go('sea')){const m=new Mix(28);bed(m,.04,.1,.05);for(let t=0;t<28;t+=5.2+rnd()*2.4)surf(m,t,.9,6.5+rnd()*2,(rnd()-.5)*.8);for(let t=2;t<28;t+=6+rnd()*6)bird(m,t,1300+rnd()*300,(rnd()-.5)*1.4,.025);m.done('sea',.55);}
if(go('wind')){const m=new Mix(28);bed(m,.6,.012,.045,-.4);bed(m,.6,.012,.06,.4);const ph={p:0};long(m,x=>{const f=620+140*S(T*.05*x)+60*S(T*.13*x);ph.p+=f/SR;return .012*S(T*ph.p)*Math.max(0,S(T*.036*x))**2;},.2);m.done('wind',.45);}
if(go('night')){const m=new Mix(20);bed(m,.03,.06,.05);for(const[f,pan,gap]of[[4300,-.6,.95],[4650,.5,1.2],[3900,.1,1.6]])for(let t=rnd();t<20;t+=gap+(rnd()-.5)*.2)chirp(m,t,f,pan,.05);for(let t=3;t<20;t+=7+rnd()*4){bird(m,t,780,(rnd()-.5),.02);}m.echo(240,.25);m.done('night',.42);}
if(go('fire')){const m=new Mix(20);let lp=0;long(m,x=>{const r=rnd()*2-1;lp+=(r-lp)*.012;return lp*.9*(.8+.2*S(T*.3*x));});for(let t=0;t<20;t+=.02+rnd()*rnd()*.5)crack(m,t,.25+rnd()*.6,(rnd()-.5)*1.2);m.done('fire',.45);}
if(go('cave')){const m=new Mix(24);let lp=0;long(m,x=>{const r=rnd()*2-1;lp+=(r-lp)*.006;return lp*1.2;});for(let t=.5;t<24;t+=.8+rnd()*2.2)drip(m,t,900+rnd()*900,.18,(rnd()-.5)*1.4);m.echo(310,.42);m.done('cave',.5);}
