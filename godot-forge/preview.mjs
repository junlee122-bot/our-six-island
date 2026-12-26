import * as M from './map.js';
import { createRequire } from 'node:module'; const sharp=createRequire(import.meta.url)('sharp');
const S=6,W=M.HX*2*S,H=M.HZ*2*S,b=Buffer.alloc(W*H*3);console.time('t');
const hs=new Float32Array(W*H);for(let j=0;j<H;j+=1)for(let i=0;i<W;i+=1){hs[j*W+i]=M.ground(i/S-M.HX,j/S-M.HZ)}
for(let j=0;j<H;j++)for(let i=0;i<W;i++){const x=i/S-M.HX,z=j/S-M.HZ,k=j*W+i,h=hs[k];const gx=(hs[k+(i<W-1?1:0)]-h)*S,gz=(hs[k+(j<H-1?W:0)]-h)*S;let c=h<M.waterY(x,z)?[90,150,190]:h<1.1&&M.beach(x,z)>.3?[232,212,160]:[140,165,95];const sl=Math.hypot(gx,gz);if(sl>1.1)c=[140,130,120];const r=M.road(x,z);if(r.d<0)c=r.r.kind==='stone'?[205,200,185]:[200,165,115];if(Math.hypot(x,z)<M.PLAZA.r)c=[215,208,192];if(M.padOf(x,z))c=[170,70,50];if(M.FIELDS.some(f=>Math.abs(x-f.x)<f.c/2&&Math.abs(z-f.z)<f.r/2))c=[110,75,45];if(M.span(x,z))c=[120,60,30];const l=Math.max(.45,Math.min(1.35,1+ (-gx*.35-gz*.25)))*(.8+Math.min(.5,Math.max(0,h)/50));b[k*3]=Math.min(255,c[0]*l);b[k*3+1]=Math.min(255,c[1]*l);b[k*3+2]=Math.min(255,c[2]*l)}
console.timeEnd('t');await sharp(b,{raw:{width:W,height:H,channels:3}}).png().toFile(process.argv[2]);
