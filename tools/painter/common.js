// Story points shared by every dream, in percent; `move` nudges a tag for one region.
import {img} from './lib.js';
export const TAGS={trail1:[70,43],trail2:[40,74],guest:[40,48],store:[16,59],save:[85,73],pen0:[19,40],pen1:[64,29],pen2:[85,55],pen3:[56,80],pen4:[26,74],sun0:[28,60],sun1:[74,78],sun2:[31,31],sun3:[69,58],chest:[42,28],gift:[78,48],friend:[25,49],rare:[56,36],memory:[35,82],race:[72,68],flag0:[24,66],flag1:[75,35],flag2:[54,47],start0:[44,63],start1:[50,62],start2:[56,63]};
export async function points(area,W,H,move={}){const q=(await(await fetch('points.json')).json())[area],t={...TAGS,...move};return[...q.map(p=>[p[0]*W/100,p[1]*H/100,p[2]]),...Object.entries(t).map(([k,p])=>[p[0]*W/100,p[1]*H/100,k])];}
