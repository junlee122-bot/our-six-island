// The six feelings of everyone in two outfits, cut from the sheets and laid one over the other, so that only the face moves when the feeling changes.
//   node godot-forge/people/cuts.mjs <folder of sheets> [who ...]     <who>-day.png (calm gasp laugh) and <who>-warm.png (flutter shy tender), 3 by 2 squares, everyday clothes above and winter below
//   -> godot/people/face-<who>-<day|winter>-<feeling>.webp            all of one person and one outfit in the same frame
import sharp from 'sharp';import fs from 'fs';
const [,,dir,...only]=process.argv,C=512,NAMES=[['calm','gasp','laugh'],['flutter','shy','tender']],OUT=['day','winter'];
const load=async f=>{const {data,info}=await sharp(f).ensureAlpha().raw().toBuffer({resolveWithObject:true});if(info.width!==3*C||info.height!==2*C)throw f+' '+info.width+'x'+info.height;return data};
const at=(d,x,y)=>x<0||x>=3*C?0:d[(y*3*C+x)*4+3];
const ids=only.length?only:fs.readdirSync(dir).filter(f=>f.endsWith('-day.png')).map(f=>f.slice(0,-8));let bytes=0,n=0;
for(const id of ids){const sheets=[await load(`${dir}/${id}-day.png`),await load(`${dir}/${id}-warm.png`)];
 for(let o=0;o<2;o++){const top=o*C;
  // where the first drawing ends on each side
  let l=C,r=0,t=C,b=0;for(let y=0;y<C;y++)for(let x=0;x<C;x++)if(at(sheets[0],x,top+y)>40){let q=0;for(let k=-2;k<3;k++)q+=at(sheets[0],Math.max(0,x+k),top+y)>40;if(q<3)continue;l=Math.min(l,x);r=Math.max(r,x);t=Math.min(t,y);b=Math.max(b,y)}
  const pts=[];for(let y=t;y<=b;y+=4)for(let x=l;x<=r;x+=4)pts.push([x,y,at(sheets[0],x,top+y)>128?1:-1]);
  const moved=[];
  for(let s=0;s<2;s++)for(let c=0;c<3;c++){const d=sheets[s];let best=-1e9,dx=0,dy=0;
   const score=(u,v)=>{let q=0;for(const [x,y,w] of pts)q+=w*(y+v>=0&&y+v<C&&at(d,c*C+x+u,top+y+v)>128?1:-1);return q};
   if(s+c)for(let v=-8;v<=8;v+=2)for(let u=-72;u<=72;u+=2){const q=score(u,v);if(q>best){best=q;dx=u;dy=v}}
   if(s+c)for(let v=dy-1,V=dy+1,U=dx;v<=V;v++)for(let u=U-1;u<=U+1;u++){const q=score(u,v);if(q>best){best=q;dx=u;dy=v}}
   moved.push([dx,dy]);
   // the same window (her last drawing leans, so hers is wider), and nothing of a neighbour that leaned in: only pieces that are not a sliver at the edge
   const M=4,L=l-M,T=Math.max(0,t-M),W=r-l+2*M+1+(id==='makima'?26:0),H=b-T+1,p=Buffer.alloc(W*H*4);
   for(let y=0;y<H;y++)for(let x=0;x<W;x++){const X=c*C+L+x+dx,Y=T+y+dy;if(X<0||X>=3*C||Y<0||Y>=C)continue;d.copy(p,(y*W+x)*4,((top+Y)*3*C+X)*4,((top+Y)*3*C+X)*4+4)}
   const seen=new Int32Array(W*H);let k=0;const size=[0],edge=[0];
   for(let i=0;i<W*H;i++)if(!seen[i]&&p[i*4+3]>8){k++;size[k]=edge[k]=0;const q=[i];seen[i]=k;while(q.length){const j=q.pop(),x=j%W;size[k]++;if(x<1||x>W-2)edge[k]++;for(const m of [j-1,j+1,j-W,j+W])if(m>=0&&m<W*H&&Math.abs(m%W-x)<2&&!seen[m]&&p[m*4+3]>8){seen[m]=k;q.push(m)}}}
   for(let i=0;i<W*H;i++)if(seen[i]&&edge[seen[i]]&&size[seen[i]]<4000)p.fill(0,i*4,i*4+4);
   // a shoulder that ran off the sheet ends in a straight cut: it fades instead
   for(const e of [0,1]){const hit=Array.from({length:H},(_,y)=>{for(let x=0;x<M+8;x++)if(p[(y*W+(e?W-1-x:x))*4+3]>60)return 1;return 0}),soft=hit.map((_,y)=>{let a=0;for(let k=-14;k<=14;k++)a+=hit[Math.min(H-1,Math.max(0,y+k))]??0;return a/29});
    for(let y=0;y<H;y++)if(soft[y])for(let x=0;x<34;x++){const i=(y*W+(e?W-1-x:x))*4+3,v=Math.min(1,Math.max(0,(x-M-1)/26)),k=v*v*(3-2*v);p[i]=Math.round(p[i]*(1-soft[y]*(1-k)))}}
   const f=`godot/people/face-${id}-${OUT[o]}-${NAMES[s][c]}.webp`;await sharp(p,{raw:{width:W,height:H,channels:4}}).webp({quality:86,alphaQuality:90}).toFile(f);bytes+=fs.statSync(f).size;n++}
  console.log(id,OUT[o],r-l+1,b-t+1,JSON.stringify(moved))}}
console.log(n,'drawings',(bytes/1e6).toFixed(1),'MB')
