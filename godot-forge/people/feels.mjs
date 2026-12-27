// Feelings for the talk portraits. Only the face changes; hair, clothes and hands stay the original drawing.
//   node godot-forge/people/feels.mjs in <folder> [who ...]     squares round each face, 1024 px, to be drawn from (feels.prompt.txt)
//   node godot-forge/people/feels.mjs out <folder> [who ...]    <folder>/sheet-<who>.png (3 by 2) -> godot/people/portrait-<who>-<feeling>.webp
import sharp from 'sharp';import {existsSync} from 'fs';
// the face in the 797x645 portrait: middle x, y, side of the square; how much of the square is the face itself (half width, half height)
export const FACE={beatrice:[418,215,220],bongmison:[376,213,260],fortune:[416,362,250],frieren:[441,171,210],gabung:[404,170,190],gwen:[396,235,300],himmel:[398,157,200],hyungman:[356,175,240],jeong:[396,215,230],jjajang:[370,275,190],lumi:[361,307,380],lux:[398,160,200],makima:[433,175,200],muzan:[376,192,200],nasera:[347,325,220],shanks:[380,155,200],thresh:[384,208,200],valkyrie:[432,162,200],volibas:[386,190,210]};
export const FEELS=['laugh','gasp','shy','sad','angry','think'];
const [,,way,dir,...only]=process.argv,G='godot/people/portrait-';
for(const id of way?(only.length?only:Object.keys(FACE)):[]){const [cx,cy,s]=FACE[id],left=Math.round(cx-s/2),top=Math.max(0,Math.round(cy-s/2)),box={left,top,width:s,height:s};
 if(way==='in'){await sharp(G+id+'.webp').flatten({background:'#ffffff'}).extract(box).resize(1024,1024,{kernel:'lanczos3'}).png().toFile(`${dir}/in-${id}.png`);continue}
 const at=`${dir}/sheet-${id}.png`;if(!existsSync(at)){console.log('no sheet for',id);continue}
 const m=await sharp(at).metadata(),cw=m.width/3,ch=m.height/2,N=s*3; // worked at three times the size, then taken down
 const px=async(img)=>img.resize(N,N,{fit:'fill',kernel:'cubic'}).removeAlpha().raw().toBuffer();
 const base=await sharp(G+id+'.webp').ensureAlpha().raw().toBuffer(),old=await px(sharp(G+id+'.webp').flatten({background:'#ffffff'}).extract(box));
 for(let f=0;f<6;f++){const sq=Math.min(cw,ch),x0=Math.round(f%3*cw+(cw-sq)/2),y0=Math.round((f>2)*ch+(ch-sq)/2),cell=await px(sharp(at).extract({left:x0,top:y0,width:Math.floor(sq),height:Math.floor(sq)}));
  // where the new drawing sits a little off the old one: the ring round the face must agree
  const cost=(dx,dy,z)=>{let c=0,n=0;for(let y=30;y<N-30;y+=9)for(let x=30;x<N-30;x+=9){const r=Math.hypot((x/N-.5)/.36,(y/N-.5)/.36);if(r<1)continue;const u=Math.round((x-N/2)*z+N/2+dx),v=Math.round((y-N/2)*z+N/2+dy);if(u<0||v<0||u>=N||v>=N)continue;const a=(y*N+x)*3,b=(v*N+u)*3;c+=Math.abs(old[a]-cell[b])+Math.abs(old[a+1]-cell[b+1])+Math.abs(old[a+2]-cell[b+2]);n++}return n>400?c/n:1e9};
  let b=[0,0,1,cost(0,0,1)];for(let r=N*.04;r>=1;r/=2)for(let k=0;k<3;k++)for(const [dx,dy,dz] of [[r,0,0],[-r,0,0],[0,r,0],[0,-r,0],[0,0,r/N],[0,0,-r/N],[r,r,0],[-r,-r,0],[r,-r,0],[-r,r,0]]){const c=cost(b[0]+dx,b[1]+dy,b[2]+dz);if(c<b[3])b=[b[0]+dx,b[1]+dy,b[2]+dz,c]}
  const big=Buffer.alloc(N*N*4);for(let y=0;y<N;y++)for(let x=0;x<N;x++){const r=Math.hypot((x/N-.5)/.40,(y/N-.5)/.40),u=Math.min(N-1,Math.max(0,Math.round((x-N/2)*b[2]+N/2+b[0]))),v=Math.min(N-1,Math.max(0,Math.round((y-N/2)*b[2]+N/2+b[1]))),q=(v*N+u)*3;big.set([cell[q],cell[q+1],cell[q+2],Math.round(255*Math.max(0,Math.min(1,(1-r)/.16)))],(y*N+x)*4)}
  const face=await sharp(big,{raw:{width:N,height:N,channels:4}}).resize(s,s,{kernel:'lanczos3'}).raw().toBuffer(),o=Buffer.from(base);
  for(let y=0;y<s;y++)for(let x=0;x<s;x++){const X=x+left,Y=y+top;if(X<0||Y<0||X>=797||Y>=645)continue;const p=(Y*797+X)*4,q=(y*s+x)*4,a=face[q+3]/255;if(base[p+3]<250)continue;for(let k=0;k<3;k++)o[p+k]=Math.round(base[p+k]*(1-a)+face[q+k]*a)}
  await sharp(o,{raw:{width:797,height:645,channels:4}}).webp({quality:92}).toFile(`${G}${id}-${FEELS[f]}.webp`);console.log(id,FEELS[f],'moved',b.map(v=>v.toFixed(2)).join(' '))}}
