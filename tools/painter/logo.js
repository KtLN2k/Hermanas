// ?job=logo  the name of the game, forged in gold
const put=async(c,rel,type,q)=>{const b=await c.convertToBlob({type,quality:q});const r=await fetch('/save/'+rel,{method:'POST',body:b});if(!r.ok)throw Error(rel+' '+r.status);};
export async function main(){
 const W=1800,H=600,c=new OffscreenCanvas(W,H),g=c.getContext('2d');g.textAlign='center';g.textBaseline='alphabetic';
 const big='600 300px Luminari, "Apple Chancery", serif',x=W/2,y=350;
 const star=(g,x,y,r,k=.2,n=4,t=0)=>{g.beginPath();for(let i=0;i<n*2;i++){const a=-Math.PI/2+t+i*Math.PI/n,q=i%2?r*k:r;g[i?'lineTo':'moveTo'](x+Math.cos(a)*q,y+Math.sin(a)*q);}g.closePath();};
 // glow and deep outline
 g.font=big;g.lineJoin='round';
 g.save();g.shadowColor='rgba(120,150,255,.75)';g.shadowBlur=70;g.strokeStyle='#0c1240';g.lineWidth=54;g.strokeText('Hermanas',x,y);g.restore();
 g.save();g.shadowColor='rgba(4,5,30,.8)';g.shadowBlur=18;g.shadowOffsetY=14;g.strokeStyle='#0c1240';g.lineWidth=46;g.strokeText('Hermanas',x,y);g.restore();
 g.strokeStyle='#8a5a20';g.lineWidth=26;g.strokeText('Hermanas',x,y+5);
 let l=g.createLinearGradient(0,y-230,0,y+60);l.addColorStop(0,'#fff3c4');l.addColorStop(.5,'#e7ad4b');l.addColorStop(1,'#9a6122');g.strokeStyle=l;g.lineWidth=17;g.strokeText('Hermanas',x,y);
 g.strokeStyle='#1a1f5c';g.lineWidth=6;g.strokeText('Hermanas',x,y);
 l=g.createLinearGradient(0,y-230,0,y+50);l.addColorStop(0,'#fffdf0');l.addColorStop(.42,'#ffe596');l.addColorStop(.55,'#f6bd55');l.addColorStop(.72,'#ffdf8f');l.addColorStop(1,'#d8892f');g.fillStyle=l;g.fillText('Hermanas',x,y);
 // light along the upper side of every stroke
 const t=new OffscreenCanvas(W,H),h=t.getContext('2d');h.font=big;h.textAlign='center';h.fillStyle='#fff';h.fillText('Hermanas',x,y);h.globalCompositeOperation='destination-out';h.fillText('Hermanas',x,y+7);g.globalAlpha=.75;g.drawImage(t,0,0);g.globalAlpha=1;
 // ribbon with the Hebrew name
 const ry=478,rw=520,rh=44;
 g.save();g.shadowColor='rgba(4,5,30,.7)';g.shadowBlur=16;g.shadowOffsetY=8;
 for(const s of[-1,1]){g.fillStyle='#141b55';g.beginPath();g.moveTo(x+s*(rw-70),ry-rh+24);g.lineTo(x+s*(rw+60),ry-rh+24);g.lineTo(x+s*(rw+18),ry+20);g.lineTo(x+s*(rw+60),ry+rh+22);g.lineTo(x+s*(rw-70),ry+rh+22);g.closePath();g.fill();g.strokeStyle='#c98f3c';g.lineWidth=5;g.stroke();}
 l=g.createLinearGradient(0,ry-rh,0,ry+rh);l.addColorStop(0,'#33419c');l.addColorStop(.5,'#232d7a');l.addColorStop(1,'#161d58');g.fillStyle=l;g.beginPath();g.roundRect(x-rw,ry-rh,rw*2,rh*2,14);g.fill();g.restore();
 g.strokeStyle='#efc069';g.lineWidth=6;g.beginPath();g.roundRect(x-rw,ry-rh,rw*2,rh*2,14);g.stroke();g.strokeStyle='rgba(255,236,180,.45)';g.lineWidth=2;g.beginPath();g.roundRect(x-rw+10,ry-rh+9,rw*2-20,rh*2-18,9);g.stroke();
 g.font='800 60px "Noto Sans Hebrew","Arial Hebrew",sans-serif';g.direction='rtl';g.fillStyle='rgba(6,8,40,.8)';g.fillText('מסע האחיות בעולם החלומות',x,ry+24);l=g.createLinearGradient(0,ry-30,0,ry+24);l.addColorStop(0,'#fffbe6');l.addColorStop(1,'#f7cf7c');g.fillStyle=l;g.fillText('מסע האחיות בעולם החלומות',x,ry+20);
 // three stars, one for each sister
 const gem=(x,y,r,a,b)=>{g.save();g.shadowColor=a;g.shadowBlur=34;g.fillStyle='#0c1240';star(g,x,y,r*1.22,.34);g.fill();g.restore();const q=g.createRadialGradient(x-r*.1,y-r*.15,1,x,y,r);q.addColorStop(0,'#fff');q.addColorStop(.35,a);q.addColorStop(1,b);g.fillStyle=q;star(g,x,y,r,.3);g.fill();g.strokeStyle='#ffe9ac';g.lineWidth=3;g.stroke();};
 const w=g.measureText?0:0;g.font=big;g.direction='ltr';const tw=g.measureText('Hermanas').width/2;
 gem(x-tw-62,y-120,46,'#8fd0ff','#2a6fd8');gem(x+tw+62,y-120,46,'#9df0a8','#2c9a55');gem(x,72,56,'#ffb0dc','#d13f92');
 g.fillStyle='#fff6cf';for(const[a,b,r]of[[x-tw-130,y-40,15],[x+tw+128,y-36,15],[x-tw+20,y-268,17],[x+tw-30,y-262,17],[x-150,64,11],[x+150,64,11]]){star(g,a,b,r,.22);g.fill();}
 await put(c,'art/realm/ui/logo.webp','image/webp',.95);document.body.append('logo '+Math.round(tw*2)+' '+document.fonts.check(big));}
