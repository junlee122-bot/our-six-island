// The new residents' drawings (new-portraits.prompt.txt), taken off their magenta and set on the talk canvas.
//   node godot-forge/people/cutout.mjs <folder with art/charong.png ...> [who ...]
import sharp from 'sharp';
const S=process.argv[2],W=797,H=645;
const who=process.argv.slice(3);
for(const id of who.length?who:['charong','ttukkang','mongeul','naru','danchu','dami']){const f=id;
 const {data:d,info:m}=await sharp(S+'/art/'+f+'.png').removeAlpha().raw().toBuffer({resolveWithObject:true}),n=m.width*m.height;
 const bg=[0,1,2].map(k=>{const v=[];for(let i=0;i<m.width*8;i+=7)v.push(d[i*3+k]);v.sort((a,b)=>a-b);return v[v.length>>1]});
 const full=Math.min(bg[0],bg[2])-bg[1],o=Buffer.alloc(n*4);let x0=m.width,x1=0,y0=m.height;
 for(let i=0;i<n;i++){const c=[d[i*3],d[i*3+1],d[i*3+2]],key=Math.min(c[0],c[2])-c[1];
  let a=1-Math.max(0,key-10)/(full-34);a=Math.max(0,Math.min(1,a));if(a<.06)a=0;
  if(a>0&&a<1)for(let k=0;k<3;k++)c[k]=Math.max(0,Math.min(255,(c[k]-bg[k]*(1-a))/a));
  if(a>0&&key>4){c[0]=Math.min(c[0],Math.max(c[1]+18,c[0]-key*(1-a)));c[2]=Math.min(c[2],c[1]+8)}
  if(a<.75)c[1]=Math.min(c[1],Math.max(c[0],c[2])); // steam and soft rims are never green
  o.set([c[0],c[1],c[2],a*255].map(Math.round),i*4);if(a>.5){const x=i%m.width,y=i/m.width|0;if(x<x0)x0=x;if(x>x1)x1=x;if(y<y0)y0=y}}
 // the head as big as in the other drawings, waist on the lower edge
 const top=Math.max(0,y0-14),h=m.height-top,cut=await sharp(o,{raw:{width:m.width,height:m.height,channels:4}}).extract({left:Math.max(0,x0-10),top,width:Math.min(m.width,x1+11)-Math.max(0,x0-10),height:h}).resize({width:W,height:H,fit:'inside'}).png().toBuffer({resolveWithObject:true});
 await sharp({create:{width:W,height:H,channels:4,background:{r:0,g:0,b:0,alpha:0}}}).composite([{input:cut.data,left:Math.round((W-cut.info.width)/2),top:H-cut.info.height}]).webp({quality:92}).toFile(S+'/art/portrait-'+id+'.webp');
 console.log(id,bg,cut.info.width,cut.info.height);
 for(const [k,b] of [['l','#fbf4e4'],['d','#24434a']])await sharp(S+'/art/portrait-'+id+'.webp').flatten({background:b}).png().toFile(S+'/art/p-'+id+'-'+k+'.png')}
