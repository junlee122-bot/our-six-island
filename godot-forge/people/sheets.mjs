// A new resident's two sheets on magenta (new-faces.prompt.txt), taken off their backdrop and laid out the way cuts.mjs reads them.
//   node godot-forge/people/sheets.mjs <folder> <who> ...     <who>/day.png and <who>/winter.png, each 3 by 2: calm gasp laugh / flutter shy tender
//   -> <folder>/<who>-day.png, <who>-warm.png                 then: node godot-forge/people/cuts.mjs <folder> <who>
import sharp from 'sharp';
const [,,dir,...who]=process.argv,C=512;
for(const id of who){const rows=[];
 for(const on of ['day','winter']){const {data:d,info:m}=await sharp(`${dir}/${id}/${on}.png`).removeAlpha().raw().toBuffer({resolveWithObject:true}),n=m.width*m.height,o=Buffer.alloc(n*4);
  // the backdrop is not quite one colour: read it along the top of each square
  const bg=[0,1,2].map(k=>{const v=[];for(let i=0;i<m.width*6;i+=7)v.push(d[i*3+k]);v.sort((a,b)=>a-b);return v[v.length>>1]}),full=Math.min(bg[0],bg[2])-bg[1];
  for(let i=0;i<n;i++){const c=[d[i*3],d[i*3+1],d[i*3+2]],key=Math.min(c[0],c[2])-c[1];let a=Math.max(0,Math.min(1,1-Math.max(0,key-10)/(full-40)));if(a<.07)a=0;
   if(a>0&&a<1)for(let k=0;k<3;k++)c[k]=Math.max(0,Math.min(255,(c[k]-bg[k]*(1-a))/a));
   if(a>0&&key>4){c[0]=Math.min(c[0],Math.max(c[1]+18,c[0]-key*(1-a)));c[2]=Math.min(c[2],c[1]*(a<1?.86:1)+8*(a<1?0:1))}
   if(a>0&&a<.97)c[0]=Math.min(c[0],c[1]*1.34+16); // brown strands against magenta are not red
   o.set([c[0],c[1],c[2],a*255].map(Math.round),i*4)}
  rows.push(await sharp(o,{raw:{width:m.width,height:m.height,channels:4}}).resize(3*C,2*C,{fit:'fill',kernel:'lanczos3'}).png().toBuffer())}
 const half=async(b,k)=>sharp(b).extract({left:0,top:k*C,width:3*C,height:C}).png().toBuffer();
 for(const [k,name] of [[0,'day'],[1,'warm']])await sharp({create:{width:3*C,height:2*C,channels:4,background:{r:0,g:0,b:0,alpha:0}}}).composite([{input:await half(rows[0],k),left:0,top:0},{input:await half(rows[1],k),left:0,top:C}]).png().toFile(`${dir}/${id}-${name}.png`);
 console.log(id,'ready for cuts.mjs')}
