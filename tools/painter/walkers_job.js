// The sisters' frame-by-frame sheets for the town and the open field.
// Every drawn frame of a stride is used in order, so the walk and the run are
// the hand-drawn cycles themselves. Rows are the 8 facings the game uses
// (0 front, 1 front-right, 2 right, 3 back-right, 4 back, 5-7 mirrored);
// 12 columns hold one whole cycle (two steps).
import {put,CW,CH,FX,FY} from './sisters.js';
import {mk,save} from './lib.js';
const S='side_movements',F='front_movements',B='back_movements',FB='front_and_back_movements';
const seq=(s,r,fs,bob=[])=>fs.map((f,i)=>[s,r,f,bob[i]??0]);
// [front, side, back] frames of each clip, per sister: Abigail, Arbel, Avia
const CLIP=[
 {walk:[seq(F,2,[1,2,3,4]),seq(S,2,[1,2,3,4,5,6]),seq(B,2,[1,2,3,4])],
  run:[seq(F,3,[1,2,3,4],[4,1,4,1]),seq(S,3,[1,2,3,4,5,6],[5,2,0,5,2,0]),seq(B,3,[1,2,3,4],[3,1,3,1])],
  jump:[seq(F,4,[1,2,3,4]),seq(S,4,[1,2,3,4]),seq(B,4,[1,2,3,4])]},
 {walk:[seq(F,2,[1,2,3,4]),seq(S,2,[1,2,3,4,5,6]),seq(FB,2,[5,6,7,8])],
  run:[seq(F,3,[1,2,3,4],[4,1,4,1]),seq(S,3,[1,2,3,4,5,6],[5,2,0,5,2,0]),seq(FB,3,[5,6,7,8],[3,1,3,1])],
  jump:[seq(F,4,[1,2,3,4]),seq(S,4,[1,2,3,4]),seq(FB,4,[5,6,7,8])]},
 {walk:[seq(FB,2,[1,2,3,4]),seq(S,2,[1,2,3,4,5,6]),seq(FB,2,[5,6,7,8])],
  run:[seq(FB,4,[1,2,3,4],[4,1,4,1]),seq(S,3,[1,2,3,4,5,6],[5,2,0,5,2,0]),seq(FB,3,[5,6,7,8],[3,1,3,1])],
  jump:[seq(FB,4,[1,2,3,4]),seq(S,4,[1,2,3,4]),seq(FB,4,[5,6,7,8])]}];
const COLS=12;
export async function main(){
  for(let w=0;w<3;w++)for(const name of['walk','run','jump']){
    const c=mk(CW*COLS,CH*8),g=c.getContext('2d');
    for(let h=0;h<8;h++){
      const flip=h>4,m=flip?8-h:h,cycle=CLIP[w][name][m===0?0:m===4?2:1];
      // stretch the cycle over the 12 columns, so every column is one twelfth of the stride
      for(let i=0;i<COLS;i++)await put(g,w,cycle[Math.floor(i*cycle.length/COLS)],i*CW+FX,h*CH+FY,flip);
    }
    await save(c,`art/realm/sis/${name}${w}.png`);
  }
}
