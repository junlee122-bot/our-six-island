// Cuts the original drawings into talk portraits on one canvas, feet of the picture on its lower edge; takes the magenta off the rims.
//   node godot-forge/people/portraits.mjs          one row a villager: [id, left, top, width, height] as parts of the drawing
import sharp from 'sharp';
const L='public/assets/lounge/',W=797,H=645;
for(const [id,x0,y0,w,h,from='npc-'+id,pink] of [['lux',0.09,0.018,0.86,0.462],['nasera',0.16,0.008,0.686,0.366],['fortune',0.13,0.025,0.72,0.387,'casino-lender-rose'],['jjajang',0.17,0.03,0.76,0.408,'npc-sinjjajang'],['hyungman',0.17,0.015,0.66,0.355,'npc-shinhyungman'],['beatrice',0.13,0.012,0.68,0.365,'npc-beatrice',true],['shanks',0.14,0.008,0.66,0.355],['frieren',0.09,0.025,0.74,0.397,'npc-frieren',true],['thresh',0.18,0.01,0.66,0.355,'npc-thresh',true],['gwen',0.1,0.035,0.8,0.43,'salon-stylist-gwen'],['muzan',0.13,0.004,0.72,0.387,'npc-muzan',true],['valkyrie',0.1,0.03,0.76,0.408,'npc-valkyrie',true]]){
 const src=sharp(L+'_originals/'+from+'.png'),m=await src.metadata(),small=await sharp(L+from+'.webp').metadata();
 const rgb=await sharp(L+'_originals/'+from+'.png').removeAlpha().raw().toBuffer(),a=await sharp(L+from+'.webp').ensureAlpha().extractChannel(3).resize(m.width,m.height,{fit:'fill',kernel:'cubic'}).raw().toBuffer(),near=await sharp(a,{raw:{width:m.width,height:m.height,channels:1}}).blur(7).toColourspace('b-w').raw().toBuffer();
 const soft=pink&&await sharp(L+from+'.webp').removeAlpha().resize(m.width,m.height,{fit:'fill',kernel:'cubic'}).raw().toBuffer(); // pink or white clothes: near the edge, trust the picture already cut
 const o=Buffer.alloc(m.width*m.height*4);
 for(let i=0;i<m.width*m.height;i++){let r=rgb[i*3],g=rgb[i*3+1],b=rgb[i*3+2],A=a[i];const key=Math.min(r,b)-g;if(pink){if(near[i]<252){r=soft[i*3];g=soft[i*3+1];b=soft[i*3+2]}}else if(near[i]<250){if(key>150)A=0;else if(key>0){A=Math.min(A,255*(1-key/200));if(r>150&&g>90){b=Math.min(b,g*0.62)}else{r=Math.min(r,g+12);b=Math.min(b,g+20)}}}o.set([r,g,b,A],i*4)}
 const cut=await sharp(o,{raw:{width:m.width,height:m.height,channels:4}}).extract({left:Math.round(x0*m.width),top:Math.round(y0*m.height),width:Math.round(w*m.width),height:Math.round(h*m.height)}).resize({width:W,height:H,fit:'inside'}).png().toBuffer({resolveWithObject:true});
 const out=sharp({create:{width:W,height:H,channels:4,background:{r:0,g:0,b:0,alpha:0}}}).composite([{input:cut.data,left:Math.round((W-cut.info.width)/2),top:H-cut.info.height}]);
 await out.webp({quality:92}).toFile(`godot/people/portrait-${id}.webp`);console.log(id,m.width,m.height,small.width,cut.info.width,cut.info.height);
}
