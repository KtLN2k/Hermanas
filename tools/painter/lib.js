// Shared helpers for the art workshop.
export const mk=(w,h)=>{const c=document.createElement('canvas');c.width=Math.ceil(w);c.height=Math.ceil(h);return c;};
export const img=u=>new Promise((ok,no)=>{const i=new Image();i.onload=()=>ok(i);i.onerror=()=>no(new Error('missing '+u));i.src=u;});
export async function save(c,rel){const b=await new Promise(r=>c.toBlob(r,'image/png'));const q=await fetch('/save/'+rel,{method:'POST',body:b});if(!q.ok)throw Error(rel+' '+q.status);}
export const saveJSON=(o,rel)=>fetch('/save/'+rel,{method:'POST',body:JSON.stringify(o)});
export function rng(a){return()=>{a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296;};}
