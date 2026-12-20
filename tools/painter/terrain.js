// Ground, water, cliffs and dungeon floors painted by one shader, so every map shares the same brush.
import {mk} from './lib.js';
export const INK='#2a1712';
export const BIOME={
 meadow:{t:0,g:['#4c8636','#62a03f','#7cb84c','#9ccb5c'],st:['#dcc59a','#c9ab7b','#b3905f'],dirt:'#a9784a',rock:['#b99f78','#94795a','#6a5242'],w:['#1f74b4','#3c9fd6','#86d8ee','#f2fdff']},
 jungle:{t:0,g:['#2c6a41','#3c8249','#549a50','#7bb35a'],st:['#c9c09a','#aaa27d','#8b8465'],dirt:'#7c5f3d',rock:['#9b9a80','#767860','#4f5546'],w:['#1c7a7c','#2fa39b','#7fdcc4','#effff8']},
 desert:{t:1,g:['#d39a52','#e2b268','#efc982','#f8dfa3'],st:['#ecd2a0','#d9b67f','#c0965f'],dirt:'#bb7f43',rock:['#dba566','#b87c45','#835232'],w:['#1b82a8','#35abc4','#8fe2e4','#f7ffff']},
 beach:{t:0,g:['#5a9a3e','#74b34a','#8fc65a','#aed86e'],st:['#f0dcae','#dfc38d','#c7a56d'],dirt:'#d9b274',rock:['#d3b98c','#a98d67','#766049'],w:['#1a6fc0','#2f9fe0','#7fdcf0','#ffffff'],shore:1},
 night:{t:0,g:['#1f4a50','#2b5f5a','#3b7662','#558f6a'],st:['#a8a0bb','#8a819f','#6c6484'],dirt:'#564a5e',rock:['#7c7f9c','#5b5e7c','#3c3d58'],w:['#1b3f86','#2c63ad','#69a6e0','#e0f3ff']},
 snow:{t:2,g:['#b9d0e8','#d0e2f2','#e6f1fa','#ffffff'],st:['#b7c4d8','#98a8c2','#7a8ba8'],dirt:'#90a6c2',rock:['#9fb4d2','#748bb0','#4d628a'],w:['#3f8fcf','#74bdea','#b9e6fb','#ffffff']},
 ember:{t:3,g:['#49302f','#5d3d38','#744c41','#8d5f4c'],st:['#a98571','#8b6959','#6d5046'],dirt:'#3a2526',rock:['#7a5650','#573b39','#371f24'],w:['#b8230c','#f0611a','#ffb63a','#fff3b0'],lava:1},
 cave:{t:4,g:['#43435a','#54556e','#676984','#7c7f9b'],st:['#8d8aa6','#74718e','#5b5874'],dirt:'#393850',rock:['#6b6d8d','#4b4c69','#2e2d45'],w:['#17618c','#2a94b8','#7fe6ee','#eaffff'],void:'#12111f'},
 temple:{t:5,g:['#d9cbab','#e6dabd','#f0e7cf','#faf4e2'],st:['#5c74c4','#4259a6','#2f4286'],dirt:'#c7a04c',rock:['#e9dcbd','#c5b088','#8b7350'],w:['#1f4c9c','#3a78cc','#8cc0f2','#ffffff'],void:'#141033',gold:1},
 grovelair:{t:4,g:['#6d6a4c','#827e5b','#98936b','#b3ad80'],st:['#d8c193','#bda273','#987c55'],dirt:'#57502f',rock:['#a98c62','#7a5f41','#473322'],w:['#1f74b4','#3c9fd6','#86d8ee','#fff'],void:'#17130d',gold:1},
 leaflair:{t:4,g:['#36604f','#467663','#5b8e78','#78a98e'],st:['#b9c69c','#98a67c','#74825c'],dirt:'#254a3a',rock:['#7f9c86','#54705f','#2c4237'],w:['#1c7a7c','#2fa39b','#7fdcc4','#fff'],void:'#0a1915',gold:1},
 sandlair:{t:4,g:['#a67a4a','#bd9059','#d0a66b','#dfba82'],st:['#e9cf9c','#d2b079','#b68f5a'],dirt:'#8a5f36',rock:['#d8a868','#ad7c49','#744a2c'],w:['#1b82a8','#35abc4','#8fe2e4','#fff'],void:'#23140f',gold:1},
 sealair:{t:4,g:['#3b6d87','#4c84a0','#629db6','#7fb6ca'],st:['#a9d4d8','#86b7c0','#6596a3'],dirt:'#2b5068',rock:['#7fb0bd','#55869a','#2f5469'],w:['#1a6fc0','#2f9fe0','#7fdcf0','#fff'],void:'#0b1b2e'},
 nightlair:{t:4,g:['#443a66','#564a7c','#695c92','#7f71a8'],st:['#a195c9','#8276ac','#665a8f'],dirt:'#33294f',rock:['#7d6fae','#57498a','#352a5c'],w:['#1b3f86','#2c63ad','#69a6e0','#fff'],void:'#130d26',gold:1},
 icelair:{t:4,g:['#7fa6cf','#97bbdf','#b1cfec','#cfe4f7'],st:['#e3f1fc','#c4dcf0','#a0c1de'],dirt:'#5f86b2',rock:['#a9cbea','#7ba1cb','#4b6c9c'],w:['#3f8fcf','#74bdea','#b9e6fb','#fff'],void:'#10203f'},
 emberlair:{t:4,g:['#523231','#66403a','#7c5044','#946351'],st:['#b48367','#94664f','#764c3e'],dirt:'#34191a',rock:['#8a5346','#5f3531','#371b1e'],w:['#b8230c','#f0611a','#ffb63a','#fff3b0'],lava:1,void:'#1c0a0c',gold:1},
};
const FS=`#version 300 es
precision highp float; out vec4 o; uniform vec2 S; uniform sampler2D A,B; uniform vec3 g0,g1,g2,g3,s0,s1,s2,dirt,r0,r1,r2,w0,w1,w2,w3,vd; uniform float kind,lava,shore,gold,seed; uniform vec4 persp;
const vec3 INK=vec3(.165,.09,.07);
float h1(vec2 p){p=fract(p*vec2(.1031,.1030)+seed*.013);p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x);}
vec2 h2(vec2 p){return vec2(h1(p),h1(p+71.7));}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h1(i),h1(i+vec2(1,0)),f.x),mix(h1(i+vec2(0,1)),h1(i+1.),f.x),f.y);}
float fbm(vec2 p){return vn(p)*.5+vn(p*2.03+7.)*.27+vn(p*4.1+3.)*.15+vn(p*8.3)*.08;}
// nearest stone: returns centre distance, border distance, id
vec4 stones(vec2 p,out vec2 cen){vec2 i=floor(p),f=fract(p);float d1=9.;vec2 m,mr;for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){vec2 q=vec2(x,y),r=q+.18+.64*h2(i+q)-f;float d=dot(r,r);if(d<d1){d1=d;m=q;mr=r;}}float e=9.;for(int y=-2;y<=2;y++)for(int x=-2;x<=2;x++){vec2 q=m+vec2(x,y),r=q+.18+.64*h2(i+q)-f;if(dot(mr-r,mr-r)>.0001)e=min(e,dot(.5*(mr+r),normalize(r-mr)));}cen=p+mr;return vec4(sqrt(d1),e,h1(i+m+5.),-mr.y);}
float blades(vec2 p,float c,float th){float v=0.;vec2 b=floor(p/c);for(int y=0;y<=1;y++)for(int x=-1;x<=1;x++){vec2 q=b+vec2(x,y),r=h2(q+3.);vec2 base=(q+r)*c;vec2 d=p-base;float L=c*(.5+.6*h1(q+9.));float t=-d.y/L;if(t>0.&&t<1.){float bend=(h1(q+13.)-.5)*c*.7*t*t;float w=th*(1.-t);v=max(v,smoothstep(w+.8,w-.2,abs(d.x-bend))*step(.25,h1(q+17.)));}}return v;}
vec3 ground(vec2 p){float n=fbm(p/230.)*.72+fbm(p/58.+9.)*.34;float a=(n-.28)*2.1;vec3 c=g0;
 float e=(vn(p/7.)-.5)*.07; c=mix(c,g1,smoothstep(.18,.21,a+e));c=mix(c,g2,smoothstep(.50,.53,a+e));c=mix(c,g3,smoothstep(.86,.89,a+e)*.85);
 if(kind<.5){c=mix(c,g0*.86,blades(p,17.,1.5)*.55);c=mix(c,g3*1.04,blades(p+vec2(40.,11.),21.,1.4)*.5);}
 else if(kind<1.5){float r=sin((p.y+fbm(p/90.)*120.+p.x*.12)/11.);c=mix(c,g0,smoothstep(.72,.98,r)*.33);c=mix(c,vec3(1.,.96,.82),smoothstep(.75,.98,-r)*.22);c=mix(c,g0*.85,step(.986,h1(floor(p/3.)))*.5);}
 else if(kind<2.5){float r=smoothstep(.62,.66,fbm(p/vec2(120.,46.)));c=mix(c,vec3(.72,.82,.94),r*.35);c=mix(c,vec3(1.),step(.988,h1(floor(p/3.)))*.9);}
 else if(kind<3.5){vec2 q;vec4 v=stones(p/86.,q);c=mix(c,INK,smoothstep(.055,.02,v.y)*.8);float hot=smoothstep(.56,.72,fbm(p/300.+4.));c=mix(c,vec3(1.,.42,.1),smoothstep(.034,.0,v.y)*hot);c*=.93+.14*v.z;}
 return c;}
vec3 slab(vec2 p,float edge){vec2 c=vec2(74.,62.);float row=floor(p.y/c.y);vec2 q=vec2(p.x+mod(row,2.)*c.x*.5,p.y);vec2 id=floor(q/c),f=fract(q/c)*c;vec2 w=vec2(vn(p/9.)-.5,vn(p/9.+40.)-.5)*3.;f+=w;float e=min(min(f.x,c.x-f.x),min(f.y,c.y-f.y));float r=h1(id);
 vec3 a=r<.3?g1:r<.72?g2:r<.93?g0*1.06:g3;a*=.96+.1*fbm(p/22.);a=mix(a,a*1.16+.02,smoothstep(8.,4.,min(f.x,f.y))*step(2.5,e));a=mix(a,a*.78,smoothstep(9.,4.,min(c.x-f.x,c.y-f.y)));
 if(kind>4.5&&mod(id.x+id.y,5.)<.5){vec2 m=abs(f-c*.5)/c;float d=m.x+m.y;a=mix(a,s1,step(d,.27));a=mix(a,dirt,smoothstep(.02,.0,abs(d-.29)));}
 else if(r>.82){vec2 m;vec4 v=stones(p/30.+id,m);a=mix(a,a*.62,smoothstep(.04,.01,v.y)*.7);}
 a=mix(a,INK*1.2,smoothstep(3.4,1.8,e)*.85);return a;}
vec3 rock(vec2 p,float k){vec2 q;vec4 v=stones(vec2(p.x/46.,p.y/34.)+vec2(0.,h1(vec2(floor(p.x/46.),3.))*.4),q);vec3 c=mix(r0,r1,smoothstep(.1,.95,k+.35*(v.z-.5)));c=mix(c,c*1.22,smoothstep(.1,.34,v.w)*.8);c=mix(c,r2,smoothstep(.12,.03,v.y)*.75);c=mix(c,INK,smoothstep(.045,.015,v.y));return c*(.92+.14*fbm(p/13.));}
vec3 water(vec2 p,float d){vec3 c=mix(w2,w1,smoothstep(.0,.22,d));c=mix(c,w0,smoothstep(.2,.5,d+.1*(fbm(p/60.)-.5)));vec2 q;vec4 v=stones(vec2(p.x/74.,p.y/44.)+fbm(p/50.)*.9,q);float l=smoothstep(.055,.018,v.y)*smoothstep(.36,.62,fbm(p/120.+2.));c=mix(c,lava>.5?w3:w2,l*(lava>.5?.75:.55));
 if(lava>.5){c=mix(c,w3,smoothstep(.62,.78,fbm(p/70.))*.5);}return c;}
void main(){vec2 u=gl_FragCoord.xy;u.y=S.y-u.y;vec2 p=u;float fog=0.;
 if(persp.x>0.){float y=u.y-persp.x;if(y<0.){o=vec4(0.);return;}float z=persp.y/(y+persp.y);p=vec2((u.x-S.x*.5)*mix(1.,z*2.3,.82)+900.,1500.-z*persp.z);fog=smoothstep(.75,1.,z);}
 vec2 uv=persp.x>0.?vec2(u.x/S.x,u.y/S.y):u/S;vec4 a=texture(A,uv),b=texture(B,uv);float wob=(fbm(p/34.)-.5)*.30+(vn(p/8.)-.5)*.06;
 vec3 c;float floorm=b.b;
 bool dungeon=kind>3.5;
 if(dungeon){c=slab(p,0.);float pm=a.r;vec2 q;vec4 s=stones(p/36.,q);float there=texture(A,q*36./S).r;if(persp.x<=0.&&there>.5){vec3 t=mix(s1,s0,s.z);t=mix(t,t*1.18,smoothstep(.05,.3,s.w));c=mix(t,INK,smoothstep(.075,.035,s.y)*.8);if(gold>.5)c=mix(c,dirt,smoothstep(.02,.0,abs(there-.56))*.8);}
 }else{c=ground(p);
  float m=a.r+wob*.5;vec2 q;vec4 s=stones(p/vec2(39.,33.),q);vec2 cu=persp.x>0.?uv:q*vec2(39.,33.)/S;float there=texture(A,cu).r;float pl=texture(A,cu).b;
  float bed=smoothstep(.36,.46,max(m,a.b+wob*.4));c=mix(c,INK*.6+g0*.35,smoothstep(.30,.40,max(m,a.b+wob*.4))*.55);c=mix(c,dirt*(.92+.16*fbm(p/16.)),bed);
  if(max(there,pl)>.47&&h1(q*7.)>.0&&(pl>.47||h1(floor(q*3.)+2.)>(there>.72?.04:.16))){vec3 t=s.z<.34?s1:s.z<.8?s0:mix(s1,s2,.7);if(pl>.47&&fract(s.z*7.)<.16)t=mix(t,w1,.5);t*=.95+.1*fbm(p/9.);t=mix(t,min(t*1.16,1.),smoothstep(.05,.28,s.w));t=mix(t,t*.78,smoothstep(.08,.3,-s.w));c=mix(t,mix(dirt*.62,INK,.35),smoothstep(.10,.055,s.y));}
 }
 // hill tops, cliff faces
 float k=b.r;
 if(!dungeon||persp.x<=0.){
  if(k>.004&&(dungeon||b.g<.5)){if(dungeon){c=rock(p,k*1.1);if(gold>.5){c=mix(c,dirt,smoothstep(.045,.03,abs(k-.86)));c=mix(c,INK,smoothstep(.012,.004,abs(abs(k-.86)-.045)));}c=mix(c,INK,smoothstep(.955,.985,k));c*=mix(1.,.7,smoothstep(.2,.0,k));}
   else{float dr=.13+.16*vn(vec2(p.x/13.,1.))+.05*vn(vec2(p.x/4.,2.));c=rock(p,k);c=mix(c,INK,smoothstep(dr+.05,dr+.01,k)*.75);c=mix(c,mix(g1,g0,k/dr),step(k,dr));c=mix(c,INK,smoothstep(.95,.99,k)*.8);}}
  if(!dungeon){float tp=b.g;c=mix(c,c*1.07+.015,smoothstep(.5,.6,tp));float e=abs(tp-.5);c=mix(c,INK*1.3,smoothstep(.055,.02,e)*step(.02,tp)*.8);c=mix(c,g3,smoothstep(.06,.02,abs(tp-.62))*.55);}
  else if(floorm<.5&&k<=.004){c=vd*(.8+.5*fbm(p/60.));float sh=b.g+(fbm(p/44.)-.5)*.16;if(b.g>.01){vec2 q;vec4 v=stones(p/vec2(64.,54.),q);vec3 t=mix(r1,r2,.35+.4*v.z);t=mix(t,r0,smoothstep(.08,.34,v.w)*.45);t=mix(t,INK*.8,smoothstep(.07,.03,v.y)*.85);t*=.72+.2*fbm(p/18.);c=mix(c,t,smoothstep(.12,.86,sh)*.95);c=mix(c,r0*1.08,smoothstep(.035,.015,abs(b.g-.945))*.75);c=mix(c,INK*.7,smoothstep(.968,.985,b.g));}}
  if(dungeon&&floorm>.5)c*=mix(.62,1.,smoothstep(.5,.80,floorm));
 }
 // water
 float wm=a.g+wob*.34;if(a.g>.02){float sh=shore>.5?.20:.0;
  if(shore>.5&&!dungeon){vec3 sd=mix(vec3(.96,.86,.62),vec3(.90,.75,.48),smoothstep(.25,.75,fbm(p/30.)));c=mix(c,sd,smoothstep(.10,.13,wm));c=mix(c,vec3(.80,.63,.38),smoothstep(.36,.46,wm)*.7);}
  else{c=mix(c,INK*1.5+dirt*.25,smoothstep(.30,.36,wm)*.8);c=mix(c,mix(dirt,r0,.45)*(.9+.2*vn(p/9.)),smoothstep(.35,.39,wm));}
  c=mix(c,mix(w0*.45,INK,.4),smoothstep(.465,.49,wm));float d=(wm-.5)*1.15;if(wm>.505){vec3 w=water(p,d);float f=smoothstep(.035,.015,abs(d-.035-.01*sin(p.x/13.)))+.6*smoothstep(.02,.006,abs(d-.12-.02*vn(p/23.)));c=mix(w,w3,clamp(f,0.,1.)*(lava>.5?.55:.92));}}
 if(persp.x>0.)c=mix(c,mix(g2,w2,.35),fog*.55);
 o=vec4(c,1.);}`;
let gl,prog,loc={};
const hex=h=>[1,3,5].map(i=>parseInt((h.length<7?'#'+[...h.slice(1)].map(c=>c+c).join(''):h).slice(i,i+2),16)/255);
export function shade(w,h,bio,texA,texB,persp=[0,0,0,0],seed=1){
 const B=BIOME[bio];if(!gl){const c=document.createElement('canvas');gl=c.getContext('webgl2',{preserveDrawingBuffer:true,antialias:false});const sh=(t,s)=>{const x=gl.createShader(t);gl.shaderSource(x,s);gl.compileShader(x);if(!gl.getShaderParameter(x,gl.COMPILE_STATUS))throw Error(gl.getShaderInfoLog(x));return x;};prog=gl.createProgram();gl.attachShader(prog,sh(gl.VERTEX_SHADER,'#version 300 es\nin vec2 q;void main(){gl_Position=vec4(q,0,1);}'));gl.attachShader(prog,sh(gl.FRAGMENT_SHADER,FS));gl.linkProgram(prog);if(!gl.getProgramParameter(prog,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(prog));gl.useProgram(prog);const b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b);gl.bufferData(gl.ARRAY_BUFFER,new Float32Array([-1,-1,3,-1,-1,3]),gl.STATIC_DRAW);const q=gl.getAttribLocation(prog,'q');gl.enableVertexAttribArray(q);gl.vertexAttribPointer(q,2,gl.FLOAT,false,0,0);}
 gl.canvas.width=w;gl.canvas.height=h;gl.viewport(0,0,w,h);const U=n=>loc[n]??(loc[n]=gl.getUniformLocation(prog,n));gl.uniform2f(U('S'),w,h);[['g0',B.g[0]],['g1',B.g[1]],['g2',B.g[2]],['g3',B.g[3]],['s0',B.st[0]],['s1',B.st[1]],['s2',B.st[2]],['dirt',B.dirt],['r0',B.rock[0]],['r1',B.rock[1]],['r2',B.rock[2]],['w0',B.w[0]],['w1',B.w[1]],['w2',B.w[2]],['w3',B.w[3]],['vd',B.void||'#000000']].forEach(([n,v])=>gl.uniform3f(U(n),...hex(v)));
 gl.uniform1f(U('kind'),B.t);gl.uniform1f(U('lava'),B.lava||0);gl.uniform1f(U('shore'),B.shore||0);gl.uniform1f(U('gold'),B.gold||0);gl.uniform1f(U('seed'),seed);gl.uniform4f(U('persp'),...persp);
 [texA,texB].forEach((c,i)=>{const t=gl.createTexture();gl.activeTexture(gl.TEXTURE0+i);gl.bindTexture(gl.TEXTURE_2D,t);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,c);for(const[k,v]of[[gl.TEXTURE_MIN_FILTER,gl.LINEAR],[gl.TEXTURE_MAG_FILTER,gl.LINEAR],[gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE],[gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE]])gl.texParameteri(gl.TEXTURE_2D,k,v);gl.uniform1i(U(i?'B':'A'),i);});
 gl.drawArrays(gl.TRIANGLES,0,3);const o=mk(w,h);o.getContext('2d',{willReadFrequently:false}).drawImage(gl.canvas,0,0);return o;}
// three grey canvases packed into red, green and blue
export function pack(w,h,list){const o=mk(w,h),g=o.getContext('2d');g.fillStyle='#000';g.fillRect(0,0,w,h);list.forEach((c,i)=>{if(!c)return;const t=mk(w,h),x=t.getContext('2d');x.drawImage(c,0,0);x.globalCompositeOperation='multiply';x.fillStyle=['#f00','#0f0','#00f'][i];x.fillRect(0,0,w,h);g.globalCompositeOperation='lighter';g.drawImage(t,0,0);});return o;}
export const grey=(w,h,fn,blur=0)=>{const P=blur?blur*4|0:0,c=mk(w+P*2,h+P*2),g=c.getContext('2d');g.fillStyle='#000';g.fillRect(0,0,c.width,c.height);g.translate(P,P);g.fillStyle=g.strokeStyle='#fff';g.lineCap=g.lineJoin='round';fn(g);if(!blur)return c;const d=mk(w,h),e=d.getContext('2d');e.fillStyle='#000';e.fillRect(0,0,w,h);e.filter=`blur(${blur}px)`;e.drawImage(c,-P,-P);return d;};
