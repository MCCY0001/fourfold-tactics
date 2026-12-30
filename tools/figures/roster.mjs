// +Z faces forward, +X is the wielder's left. Each socket is authored separately.
// All joints use Leon sculpt units. The root node converts them to board scale.
import {regalia} from './regalia.mjs'
import {drake} from './drakes.mjs'
import fs from 'node:fs'
import {expansion} from './expansion.mjs'
import {infantry,gloves,lion} from './field.mjs'
import {portrait} from './portrait.mjs'
import {studyPacks,heroToe,signatures,hairDetails,baseSet,alternateBack,vambrace,gripHand,signatureWeapon,catapult,legs,field,atDistance,tailor,keepsake,drape} from './atelier.mjs'
import {channels,targets,eyeRig,morph,mouth} from './expressions.mjs'
import {fileURLToPath} from 'node:url'
import {X,Y,Z,O,add,sub,mul,mix,cross,dot,norm,place,at,bead,pipe,plaque,lathe,slab,loft,block,rod,piece,shell,diamond,pieces,bake,swordSpace} from '../leon_preview/sculpt.mjs'
process.chdir(fileURLToPath(new URL('../../',import.meta.url)))
const {sin,cos,PI,abs,min,max,sqrt}=Math,rad=PI/180,ss=[-1,1]
const base=pieces.splice(0)
// Gate by output resource, never by the parent rig of an expansion troop.
let study=false
const gold='ffb51a/g',honey='ffdc59/g',bronze='a74b0e/g',dark='261828',iron='43394a/m',smoke='796981/m',steel='b1a6b8/m',ivory='ffebca',silver='e2daeb/m',hide='713922',strap='a85322',oak='8b491f',pearl='f8edff',jade='7dce25',fire='f52b28',ice='49cfff/c',frost='1081df/m',violet='b334f6',turq='0ca69c'
const parseTable=key=>JSON.parse(fs.readFileSync('data/wardrobe.gd','utf8').split('const '+key+' = ')[1].split(/\r?\n\]/)[0]+']')
const fabric=parseTable('FABRIC'),trim=parseTable('EDGE')
const role={4:0,5:0,8:0,30:0,31:0,42:0,46:0,47:1,55:2,58:2,60:3,66:4,67:4,73:5,76:5,78:6,84:7,87:7}
const skins=['ffa977','ed8852','ffc199','d02d2e','91af16','ffb27b','2a86d2','180d29']
const gem=['178cff','ff9622','59de33','ff2013','e2441c','10e2ff','10bdff','e16aff']
const cloth=['2251d6','73371b','205c20','a81425','642e23','157980','1a47c8','772395']
const plate=['8e839f/m','644444/m','3a7324','403039/m','904723','894228','347ccc/m','562074']
const hair=['712814','d04409','f1eded','551522','311828','f5eaff','206fd4','4e1a75']
const line=['12225c','361f24','133a1c','2c1927','402420','40212b','102758','281138']
const hipLift=[13,10,15,13,12,14,12,8]
const specs=[ // shoulder span, belt width, head height, shoulder height, ankle stance
 [72,51,235,149,54],[79,61,217,141,62],[53,35,234,152,39],[72,48,224,148,53],
 [87,61,222,147,68],[50,37,221,141,46],[76,53,222,148,55],[61,41,234,150,47]]
function tint(c,f){return c.slice(0,6).match(/../g).map(n=>min(255,Math.round(parseInt(n,16)*f)).toString(16).padStart(2,'0')).join('')+c.slice(6)}
function scale(x,y,z,draw){place(p=>[x*p[0],y*p[1],z*p[2]],draw)}
function sphere(p,w,h,d,c,n=10){bead(p,w,h,d,c,n,6)}
function spike(a,b,w,c,n=8){let v=mix(a,b,.32);pipe([a,v,b],[w,w*.91,.16],c,n)}
function ring(p,rr,t,c,tilt=0){
 at(p,()=>{let a=Array.from({length:21},(_,i)=>[rr*cos(i*PI/10),rr*sin(i*PI/10),0]);pipe(a,t,c,7)},tilt)
}
function brooch(p,w,c,edge=gold,turn=0,ratio=1.17){
 at(p,()=>{
  plaque(diamond(w,w*ratio),2.4,6,edge,min(w*.23,2.7),bronze)
  plaque(diamond(w*.72,w*ratio*.72),3.2,2,ivory,.7)
  let d=diamond(.61*w,w*ratio*.61)
  loft([d.map(([x,y])=>[x,y,3.4]),d.map(([x,y])=>[x*.08,y*.08,3.4+w*.32])],(j,i)=>tint(c,[1.35,.91,.57,1][i])+'/c')
 },turn)
}
function leaf(a,b,w,c,front=Z){
 let d=sub(b,a),side=norm(cross(d,front)),n=norm(cross(side,d))
 loft([[.0,.18],[.22,.74],[.48,1],[.72,.75],[1,.015]].map(([t,h])=>[[1,0],[0,.52],[-1,0],[0,-.23]].map(([u,v])=>add(mix(a,b,t),add(mul(side,u*w*h),mul(n,v*w*h))))),(j,i)=>i===0?tint(c,1.14):i===1?c:tint(c,.69))
}
function feather(a,b,w,c,front=Z){pipe([a,mix(a,b,.25),mix(a,b,.65),b],[w*.55,w,w*.84,.3],c,8,front,.64)}
function horn(points,r,c,band=gold){
 pipe(points,r,c,12)
 for(let i=0;i<points.length-2;i++){
  let a=points[i],b=points[i+1],v=norm(sub(b,a))
  rod(a,add(a,mul(v,i?1.1:5)),r[i]+1.1,!i?band:tint(c,.66),12)
 }
}
function clone(name,id,transform=p=>p,recolor=c=>c){
 for(let child of base.filter(p=>typeof id==='function'?id(p):p.group.startsWith(id))){
  let faces=child.faces.map(f=>{
   let vs=f.vs.map(transform),n=norm(cross(sub(vs[1],vs[0]),sub(vs[2],vs[0])))
   return {vs,n,color:recolor(f.color)}
  })
  pieces.push({name,faces})
 }
}
const part=name=>piece(name)
// Dragon sockets and spectral eyes sit on angled pads, with a continuous
// iris across the facet edges. +X of each pad points to its outer canthus.
function spiritEye(s,dragon){
 let env=dragon?'112545/i':'290d50/i'
 let mid=dragon?'1865ae/i':'6a20b7/i'
 let glow=dragon?'53f6ff/i':'fe78ff/i'
 let halo=dragon?'0987ed/i':'c534ff/i'
 let ink=dragon?'062243/i':'57108b/i'
 let path=[[-16,-1],[-9,3],[1,8],[9,9],[16,8],[11,0],[6,-5],[0,-7],[-9,-5]]
 scale(s,1,1,()=>{
  if(!dragon)sphere([0,0,-1],19,12,4,env)
  const eye=eyeRig(dragon?6:7,1,0,0,()=>0,s)
  eye('white',()=>{
  plaque(path.map(([x,y])=>[x*1.16,y*1.24]),4,6,mid,.7)
  plaque(path,5,3,dragon?env:halo,.6)
  plaque(path.map(([x,y])=>[x*.89,y*.81]),5.7,2,dragon?'58bbff/i':'ffbeff/i',.6)
  })
  eye('iris',()=>{
  sphere([-.8,1,5.8],8.4,8.2,2,halo)
  sphere([-.8,.1,6.7],6.5,6.9,2,glow)
  sphere([-.8,.5,7.7],dragon?1.54:1.4,6.61,1.42,ink)
  sphere([-.8-3*s,2.1,9.1],dragon?1.1:2.35,dragon?1.05:2.05,1.1,'ffffff/i')
  if(!dragon)sphere([-.8+3*s,-2.5,9.1],1.46,1.27,.9,'fffdcf/i')
  })
  eye('lash',()=>pipe([[-16,1,7],[-6,5,8],[3,9,8],[11,9,7],[19,13,6]],[.65,2,2.84,2.1,.3],dragon?env:'e456ff/i',8))
  if(!dragon)for(let i=0;i<2;i++)pipe([[6+i*5,-9,5],[4+i*5,-14,4],[3+i*5,-18+i*3,3]],[1.2,.9,.1],i?'991eff/i':'f57bff/i')
 })
}
function hood(r,c,edge){
 // A flared lip around the aperture, backed by a solid cowl.
 let path=[[-47,-39],[-55,-12],[-55,15],[-39,38],[-8,57],[11,55],[41,36],[55,12],[51,-21],[42,-42],[26,-52],[-24,-52]]
 let rim=(factor,z,y=0)=>path.map(([a,b])=>[a*factor,b*factor+y,z])
 loft([rim(.41,-69,3),rim(.83,-58,6),rim(1.13,-26,5),rim(1.17,7,2),rim(1.02,36,0),rim(.93,44),rim(.84,43),rim(.81,28)],(j,i)=>j>5?line[r]:j===5?edge:j===4?tint(c,1.21):tint(c,(i%4)*.06+.82))
}
// Peaked cloth. The crown sweeps back from the brow into a folded tail.
// Keep the rim proud of the temples and carry the lining inside the hood.
function rangerHood(k){
 const frostMage=k===8,shade=k===84||k===87
 const c=({5:'245739',55:'1d663d',8:'1a459a',84:'33223c',87:'26334b'})[k]
 const edge=frostMage?'e1efff':shade?(k===84?'de9a45':'71d5cf'):'e9b754'
 const seam=tint(c,.44)
 const half=[[0,77,76],[12,59,66],[26,41,61],[39,25,57],[46,8,53],[49,-12,49],[48,-30,46],[39,-51,47],[20,-55,48],[0,-57,49]]
 const rim=half.concat(half.slice(1,-1).reverse().map(([x,y,z])=>[-x,y,z]))
 const section=(w,h,cy,z,skew=0)=>rim.map(([x,y,d])=>[x*w,cy+h*y,z+skew*(d-52)])
 loft([[[0,64,44],[38,19,40],[0,23,43],[-38,19,40]],[[0,66,31],[38,19,29],[0,23,28],[-38,19,29]]],seam)
 const shell=[section(.025,.012,-12,-112),section(.44,.3,6,-79),section(.92,.68,8,-61),
  section(1.21,.8,5,-34),section(1.27,.9,5,-3),section(1.18,.93,5,21,.32),
  section(1.09,.96,1,40,.72),section(1.04,1,0,54,1.06),section(.97,.94,0,54,1.06),
  section(.94,.915,-1,49,1.04),section(.87,.87,-1,24,.5)]
 loft(shell,(j,i)=>j===7?edge:j>7?seam:tint(c,[1.13,.98,.89,.72,.62,.7,.56,.42,.49][min(i,17-i)]*(j===6?1.18:1)))
 pipe([[0,78,80],[0,75,56],[0,74,29],[0,71,-3],[0,64,-34],[0,60,-61],[0,29,-79],[0,-12,-112]],[1,3.5,4,4,3,2,1,.2],tint(c,1.42),6)
 for(const s of ss){
  pipe([[0,76,80],[s*13,58,69],[s*26,41,64],[s*40,24,59],[s*47,6,54],[s*49,-14,49],[s*45,-35,47],[s*30,-54,49]],[1.9,2.2,2.2,2,1.9,1.7,1.4,.25],edge,7)
  for(let i=0;i<3;i++){
   let y=4-15*i
   pipe([[s*49,y-12,46],[s*58,y,14],[s*60,y+8,-19],[s*51,y+11,-48],[s*31,y+18,-72]],[.7,4,5,4,.4],i%2?c:tint(c,.77))
  }
  pipe([[s*39,-20,47],[s*47,-44,46],[s*40,-55,52],[s*15,-65,55],[-s*28,-73,54]],[3,11,15,12,2],c)
  pipe([[s*43,-36,51],[s*32,-50,59],[s*15,-56,64],[-s*25,-67,57]],[.6,2.7,2.6,.2],edge)
  if(frostMage)for(let i=0;i<6;i++)feather([s*(11+6*i),52-i*6,65-i],[s*(17+6*i),49-i*7,66-i],4,ivory)
 }
 if(!shade)brooch([-36,-50,60],8,frostMage?ice:'8ebb46',gold,-26)
}

function fieldHair(k){
 const beard=k===8||k===30
 const blond=[31,42,46].includes(k)
 const color=k===8?'e3eeff':k===58?'cec3e6':k===30?'b83e0d':k===42?'91502f':k===31?'e2ad52':blond?'d38b32':k===55?'66311a':'683321'
 const shade=tint(color,.61),light=tint(color,1.19)
 for(const s of ss){
  for(let j=0;j<([5,8,55].includes(k)?1:3);j++){
   const x=30+6*j,z=51-j*13
   pipe([[s*(x-14),38,z-13],[s*x,23+2*j,z-5],[s*(x+5),10,z],[s*(x+5),-9-j*2,z-2],[s*(x-1),-21-j*4,z+1]],[5,10,8,6,.2],j===0?color:shade,7)
  }
  if(beard){
   for(let j=0;j<5;j++){
    const x=4+j*8,z=54-j*2
    pipe([[s*x,-21,z],[s*x,-38,z+5],[s*(x-2),-53,z+6],[s*(x*.68),-83+6*j,z+9],[s*(x*.48),-113+10*j,z+6]],[5,9,12,9,.2],j%2?color:tint(color,.78),8)
   }
   pipe([[0,-21,61],[s*12,-24,64],[s*24,-30,63],[s*33,-28,57]],[4,7,6,.2],light)
  }
 }
 for(let j=0;j<5;j++){
  const x=-22+j*10
  pipe([[x+6,35,23],[x+9,32,44],[x+7,25,51],[x-1,18,54],[x-9,11+abs(x)*.33,55-abs(x)*.18]],[4,10,9,6,.1],j%2?color:tint(color,.79),8)
 }
 if(k===31){
  for(const s of ss){
   for(let i=0;i<6;i++){
    const x=45+3*(i%2)
    pipe([[s*x,7-i*12,13],[s*(x+6),-1-i*12,22],[s*(x+1),-11-i*12,28]],[5,10,5],i%2?color:light,8)
   }
   rod([s*48,-62,24],[s*48,-70,25],9,gold)
   spike([s*48,-70,25],[s*45,-91,31],9,color)
  }
 }
 if(blond||k===58||k===30){
  const long=k===31||k===58
  sphere([0,19,-9],54,43,52,shade)
  for(let j=-3;j<=3;j++){
   let x=j*12
   pipe([[x*.91,14,50-abs(j)*5],[x,35,49-abs(j)*6],[x+7,51-abs(j)*4,23],[x+10,59-abs(j)*4,-7],[x+8,48-abs(j)*6,-36],[x*.83,24+abs(j)*3,-61]],[1,11,14,15,12,.2],j%2?color:light,8)
  }
  for(let s of ss)for(let j=0;j<6;j++){
   let x=s*(46-j*6)
   pipe([[x,22,12],[x+s*7,8,-23],[x+s*4,-2,-44],[x+s*5,-15,-56],[x+s*10,long?-76:-34,long?-92:-56]],[10,16,15,10,1],j%2?color:shade)
  }
 }
}

// Frostwing's portrait has an unbroken pale bridge and a dark, closed
// seam. Loft across the muzzle so the bevel can narrow toward the nostrils.
function frostwing(){
 const snow='e2eeff/a',pale='b2d3ff/a',blue='729ee5/a',slate='4566ac/a',night='1c335e/a'
 lathe([[-54,30,33],[-41,45,45],[-22,53,53],[5,54,53],[25,52,48],[40,39,39],[48,17,22],[49,5,9]],
  [night,slate,blue,'315a9a/a',blue,pale,snow],14)
 // Segmented throat plates rise out of the collar, below the hinge.
 for(let i=0;i<3;i++)lathe([[-64+i*9,22,19,0,19],[-58+i*9,27,22,0,19],[-53+i*9,28,21,0,18]],[slate,i===0?blue:pale],10)
 const section=([z,w,b,t])=>{
  const h=t-b
  return [[0,1],[-.69,.92],[-.94,.73],[-1,.22],[-.91,0],[.91,0],[1,.22],[.94,.73],[.69,.92]].map(([x,y])=>[w*x,b+h*y,z])
 }
 const muzzle=[[20,46,-21,12],[42,43,-20,7],[67,37,-19,4],[96,32,-20,2],[108,29,-21,0],[111,26,-20,-3]]
 loft(muzzle.map(section),(j,i)=>j===4?blue:i===4?night:[3,5].includes(i)?slate:[2,6].includes(i)?(j%2?pale:blue):[1,7].includes(i)?pale:snow)
 // The upper and lower edges of the mouth stay on their respective jaws.
 const hinge=([x,y,z],key)=>{
  const a=key==='Strike'?.30:key==='Focus'?.018:key==='Hurt'?.06:0
  return [x,-21+(y+21)*cos(a)-(z-18)*sin(a),18+(z-18)*cos(a)+(y+21)*sin(a)]
 }
 const mandible=[[20,42,-45,-16],[45,42,-44,-17],[69,37,-42,-17],[93,32,-39,-18],[106,29,-37,-19],[109,26,-34,-21]]
 morph(hinge,()=>{
  loft(mandible.map(section),(j,i)=>j===4?pale:i===4?slate:[3,5].includes(i)?blue:'e7ecff/a')
  for(const s of ss)for(let j=0;j<3;j++){
   const z=47+j*16
   pipe([[s*(41-j*3),-23,z+12],[s*(40-j*3),-29,z+5],[s*(36-j*3),-39,z-5]],[.45,1.15,.24],blue,6)
  }
 })
 morph((p,key)=>p[1]<-20?hinge(p,key):p,()=>{
  loft([[28,41,-24,-18],[61,35,-25,-17],[94,29,-26,-18],[107,26,-27,-19]].map(section),'1a203c/i')
 })
 for(const s of ss){
  // Ice rim around the inset at the outer end of the nose.
  at([s*28.7,-6,105.3],()=>{
   plaque([[-5,1],[-2,3],[4,1],[5,-3],[1,-2]],1.9,3,'122752/i',.45)
   pipe([[-5,1,1],[-2,4,2],[4,2,1]],[.25,.8,.2],snow)
  },s*70,-s*17,-21)
  for(let j=0;j<3;j++){
   const x=s*(29-j*3),z=66+j*13
   spike([x,-15,z],[x,-26+(j%2),z+2],3.3,snow)
  }
  at([s*30,14,44],()=>{
   scale(1.12,1.16,1,()=>spiritEye(s,true))
   morph(([x,y,z],key)=>[x,y+(key==='Strike'?-2:key==='Focus'?-1.6:key==='Hurt'?2:0)*max(0,.65-s*x/30),z],()=>{
    pipe([[-s*20,0,12],[-s*8,5,15],[s*10,13,10],[s*27,19,-1],[s*44,26,-23]],[2,5.7,8,6,.18],[slate,blue,pale,blue],7)
    pipe([[-s*18,3,14],[-s*8,9,18],[s*10,17,16],[s*27,23,5],[s*44,26,-22]],[.3,2.1,3.6,2.7,.12],snow,7)
   })
  },s*34)
  // Layer long swept fins below the horns and shorten toward the jaw.
  for(let j=0;j<5;j++){
   const p=[s*(42-j),19-11*j,27-j*4]
   const q=[s*(82-j*6),34-23*j,-102+j*12]
   const crest=add(mix(p,q,.54),[s*8,8-j*2,0])
   pipe([p,mix(p,crest,.48),crest,mix(crest,q,.49),q],[6,14,15,9,.18],
    [slate,blue,j%2?'76caff/a':pale,'8adfff/c'],7,Y,.46)
   pipe([add(p,[s*6,3,1]),add(crest,[s*5,12,1]),q],[1.5,3.5,.16],snow,6)
   leaf([s*32,4-8*j,47-j*4],[s*(62-j*3),9-12*j,-12],10,j%2?blue:pale,X)
  }
  for(let j=0;j<3;j++){
   const p=[s*(5+j*12),15+j*5,52-j*5]
   pipe([p,[s*(10+j*11),33,42-j*3],[s*(15+j*11),48,18-j*6],[s*(18+j*12),60-j*5,-25-j*10]],[4,12,12,.2],[blue,pale,j===1?blue:pale],7,Y,.64)
  }
 }
 // A low ridge leaves the swept gold horns as the high point of the silhouette.
 pipe([[0,4,62],[0,16,55],[0,32,45],[0,48,31],[0,65,-12]],[6,12,14,13,.18],[blue,pale,snow,pale],7,Y,.67)
 for(let j=1;j<4;j++)leaf([0,30+j*4,54-j*19],[0,67-j*4,-18-j*19],16,j%2?blue:pale,Y)
 for(let i=-2;i<=2;i++)for(let j=0;j<3;j++){
  const p=[17*i,33-j*20,-39+i*i*3]
  leaf(p,add(p,[i*6,-34,-26]),14,j%2?slate:blue)
 }
}

// Fit the dark underlayer against the nape. The outer locks divide below
// the tied crown and the two side plaits fall forward over the fur.
function gronMane(){
 lathe([[-52,15,13,0,-32],[-35,36,27,0,-31],[-9,49,34,0,-25],[18,50,36,0,-23],[40,42,31,0,-15],[55,25,20,0,-12]],
  ['281722/h','301c29/h','36202d/h','432532/h','3a202e/h'],16)
 for(let i=-4;i<=4;i++){
  const t=i*.34,x=sin(t),z=-cos(t),length=63-abs(i)*5+8*sin(i*1.9)
  const path=[[x*14,53,-16],[x*37-4,40,z*42-12],[x*49-8,19,z*56-8],
   [x*52-6,-6,z*58-7],[x*50+2,-31,z*56-5],[x*39+11,-length,z*53-6]]
  const c=i%2?'3d2431/h':'2a1927/h'
  pipe(path,[10,14,14,13,10,.32],[c,'412735/h',c,'321c29/h',c],8,[x,0,z],.84)
 }
 // Three cords cross in turn before disappearing into the bronze binding.
 for(const s of ss){
  const cord=t=>[s*(16+14*sin(t*PI*.8))-6,46-86*t,-43-13*sin(t*PI)+t*2]
  for(let j=0;j<3;j++){
   const points=Array.from({length:20},(_,i)=>{
    const t=i/19,a=t*PI*4+j*2*PI/3
    return add(cord(t),[6*sin(a),0,6*cos(a)-11])
   })
   pipe(points,6.1,['241623/h','321c28/h','452835/h'][j],6)
  }
  const p=add(cord(1),[0,0,-11])
  rod(add(p,[1,6,-2]),add(p,[-1,-3,1]),12,gold,9)
  feather(p,add(p,[-s*4,-23,11]),10,'2e1a29/h')
 }
 for(const s of ss)for(let i=0;i<5;i++){
  const p=[s*(14+i*7),40-i*4,-44+i*5]
  feather(p,add(p,[s*11,-32,-10]),7,i%2?'412330/h':'281a27/h')
 }
}

function head(r,job=0){
 let [,,y]=specs[r]
 part('body.skull')
 at([0,y,0],()=>{
 if(r===7){
  sphere([0,1,14],47,52,37,'100927/i',16)
  for(let s of ss){
   at([s*18,-4,47],()=>scale(.85,.88,1,()=>spiritEye(s,false)),s*22,6*s)
   morph(([x,y,z],key)=>[x,y+(key==='Focus'?-3:key==='Hurt'?5:key==='Strike'?2:0)*(1-abs(x)/31),z],()=>{
    pipe([[s*7,10,51],[s*19,17,49],[s*30,17,41],[s*35,21,37]],[.25,1.33,.85,.2],'a23bcc/i',7)
   })
   for(let i=0;i<3;i++)sphere([s*(13+i*6),-21+(i%2)*5,47-i*3],1.4,1.6,1,'933bdd/i')
  }
  morph(([x,y,z],key)=>{
   const k=key==='Strike'?1.6:key==='Focus'?1.27:key==='Hurt'?.42:1
   return [x*k,23+(y-23)*k,z]
  },()=>at([0,23,48],()=>{plaque(diamond(4,9),1,2,'b85aff/i');plaque(diamond(1.5,5),2,2,'fce9ff/i')}))
  return
 }
 if(r===6){
  if(!job)return frostwing()
  lathe([[-52,33,37],[-40,50,51],[-12,57,59],[19,58,54],[35,50,47],[46,33,30],[49,11,12]],['20284e','2b5798','2279cc','379fe4','2662a5','438fea'],12)
  const jaw=([x,y,z],key)=>{
   let a=key==='Strike'?.32:key==='Focus'?.052:key==='Hurt'?.026:0
   return [x,-23+(y+23)*cos(a)-(z-14)*sin(a),14+(z-14)*cos(a)+(y+23)*sin(a)]
  }
  morph(jaw,()=>{
   lathe([[-46,10,16,0,42],[-40,28,32,0,49],[-32,40,42,0,50],[-24,41,45,0,50],[-20,33,42,0,50]],['6587af','aac1dd','e3edf4','143059'],20)
   for(let s of ss)for(let j=0;j<3;j++){
    let a=.54+j*.37
    spike([s*39*cos(a),-28,53+42*sin(a)],[s*43*cos(a),-17-(j%2)*3,53+47*sin(a)],5,ivory)
   }
   for(let j=-2;j<=2;j++)leaf([j*12,-31,86-abs(j)*4],[j*10,-47+abs(j)*3,69],8,'6e92b8')
  })
  morph(([x,y,z],key)=>y<-22?jaw([x,y,z],key):[x,y,z],()=>{
   lathe([[-27,36,41,0,50],[-22,36,42,0,50],[-18,34,41,0,50]],['111b43/i','171a34/i'],22)
   for(let s of ss)pipe([[s*26,-21,76],[s*14,-25,85],[0,-26,90]],[.5,2,3],'4cefff/e')
  })
  lathe([[-23,31,37,0,52],[-19,42,45,0,51],[-10,41,45,0,52],[-2,33,39,0,53],[5,22,23,0,48],[14,16,18,0,43]],['17427e','317ed4','49a8ee','3892ea','2162b0'],18)
  for(let s of ss){
   at([s*31,9,46],()=>{
    scale(1.13,1.14,1,()=>spiritEye(s,true))
    morph(([x,y,z],key)=>[x,y+(key==='Strike'?-3:key==='Focus'?-2:key==='Hurt'?2.4:0)*max(0,.65-s*x/30),z],()=>{
     pipe([[-s*19,1,12],[-s*6,7,14],[s*10,14,9],[s*28,23,-5],[s*43,36,-24]],[3,6.4,9,8,.2],['0d4083','1653aa','2788dc','55c6f9'],9)
     pipe([[-s*12,4,16],[s*6,12,17],[s*27,24,2]],[.5,2,.3],'8eefff')
     leaf([s*3,17,8],[s*30,37,-13],9,'49caff')
    })
   },s*32)
   at([s*17,-8,92],()=>{sphere(O,6,3,2,'133d77');pipe([[-6,0,0],[-2,4,1],[5,1,0]],[.2,1.6,.2],'86daff')},s*24,s*20)
   for(let j=0;j<3;j++)leaf([s*29,26-j*15,36],[s*56,40-j*16,18],10,j===1?'3785ce':'85deff')
   for(let i=0;i<4;i++){
    let p=[s*(42-i*2),10-i*12,14-i*10]
    leaf(p,[s*(89-i*6),p[1]+13,p[2]-41],17,['52ccff','248fee','1e64ac','23528e'][i])
   }
   spike([s*23,-16,89],[s*22,-36,96],6,ivory)
   spike([s*9,-18,94],[s*9,-26,97],4,ivory)
   horn([[s*39,-8,18],[s*60,-15,13],[s*81,-12,-11],[s*93,1,-42]],[10,9,6,.2],'458ce5',gold)
   for(let j=0;j<3;j++){
    let p=[s*45,17-j*13,17-j*8]
    leaf(p,[s*(100-j*6),41-j*25,-56-j*6],19,j%2?'2276d1':'63cfff')
   }
  }
  // Tall swept central crest and a gold-edged keel frame the downturned gaze.
  leaf([0,9,56],[0,76,1],19,'269dea')
  for(let s of ss)pipe([[0,9,57],[s*17,27,50],[s*35,37,31],[s*47,46,6]],[2,4,3,1],gold)
  brooch([0,25,55],12,'46fcff',gold)
  for(let i=0;i<4;i++)leaf([0,22+i*5,51-i*20],[0,57-i*3,-5-i*20],24,'399bf2',Y)
  for(let s of ss)for(let j=0;j<3;j++){
   let a=[s*(5+j*13),19+j*3,50-j*7]
   leaf(a,[s*(19+j*10),45+j*4,27-j*6],9,j%2?'72ddff':'2689e7')
  }
  return
 }
 if(r===2||r===5)portrait(r,job,study)
 else scale(r===4?1.17:r===1?1.09:1,1,1,()=>portrait(r,job,study,field))
 if(study)hairDetails(r,job===4)
 if([5,8,30,31,42,46,55,58].includes(job))fieldHair(job)
 if(r===0&&job===4){
  for(let s of ss)for(let i=0;i<3;i++){
   pipe([[s*26,17,31-i*19],[s*(40+i*3),8,29-i*19],[s*(41+i*4),-17-i*3,27-i*17]],[10,10,.2],i?'592620':'74331e')
  }
 }
 if(r===1){
  for(let s of ss){
   for(let i=0;i<3;i++){
    let x=s*(34+i*9)
    pipe([[x,3,31],[x,-23,45],[x*.95,-39,51],[x*.87,-55,46]],[11,14,14,5],i%2?'a23208':'ce480c')
   }
   morph(([x,y,z],key)=>[x,y+(key==='Strike'?3:key==='Hurt'?-2:key==='Focus'?1:0)*abs(x/29),z],()=>{
    pipe([[0,-21,62],[s*12,-21,69],[s*24,-25,71],[s*37,-31,65],[s*49,-35,56]],[8,9,9,8,.4],'d85311',9)
   })
   pipe([[s*11,-16,74],[s*23,-19,77],[s*34,-26,71],[s*42,-24,62]],[.2,1.8,1.6,.2],'ffac4a')
   pipe([[s*19,-29,49],[s*21,-45,64],[s*24,-61,62],[s*22,-74,56],[s*23,-87,51]],[19,20,15,14,13],['a92b06','de4709','b33704','e05711'])
   rod([s*23,-67,59],[s*23,-78,56],17,gold,10,15,2)
   for(let j=0;j<3;j++)pipe([[s*(34+j*6),-5,32-j*3],[s*(38+j*5),-16,43-j*5],[s*(44+j*6),-30,45-j*6],[s*(43+j*4),-52+j*3,39-j*6]],[7,10,10,.5],j===1?'ee5911':'b33407')
   spike([s*23,-79,56],[s*19,-105,44],14,'ce450d')
  }
  mouth(1,(x,y)=>81.2-.011*x*x)
  sphere([0,-17,61],11,7,10,'f28341/f')
  sphere([-3,-14,70],3.4,1.8,1,'ffdec2/i')
  sphere([0,-48,42],43,34,26,'b33808')
  morph(([x,y,z],key)=>[x,y-(key==='Strike'?7:key==='Hurt'?3:0),z],()=>{
   for(let j=-3;j<=3;j++){
    let x=j*9
    pipe([[x,-28,64],[x*1.23,-36,73],[x*1.18,-46,78],[x*1.05,-57,73]],[7,9,7,2],j%2?'ea530e':'bf3304',7)
   }
  })
 }
 if(r===2&&!job)for(let s of ss){
  pipe([[s*15,40,38],[s*31,31,47],[s*42,11,42],[s*44,-17,41],[s*44,-39,49],[s*39,-64,57]],[14,13,11,10,11,7],hair[r])
  pipe([[s*5,34,48],[s*17,32,53],[s*30,26,53],[s*37,15,49],[s*38,-8,50]],[6,10,9,6,.4],['f8edff','fff8ea','e5dbe2','d1bed9'],9)
  pipe([[s*5,36,52],[s*25,31,57],[s*35,22,56]],[1,3,.2],'fffdf2/e')
  for(let j=0;j<5;j++)feather([s*(40+(-1)**j*6),-12-j*10,47+j*2],[s*(40-(-1)**j*7),-33-j*10,48+j*2],10,hair[r])
  rod([s*40,-61,57],[s*40,-68,57],9,gold)
  feather([s*40,-65,57],[s*40,-96,54],11,silver)
 }
 if(!job&&r===3){
  for(let i=-4;i<=4;i++){
   const x=i*11,z=-43+1.15*i*i
   pipe([[x*.56,42,-17],[x,19,z],[x,-19,z-6],[x*1.29,-52,z-10],[x*1.33,-72+abs(i)*6,z-19]],
    [10,14,15,11,1],i%2?'361930/h':'491b2a/h',8)
  }
  for(const s of ss){
   pipe([[s*41,20,21],[s*45,0,28],[s*42,-19,26],[s*34,-41,25]],[10,9,7,.3],'361930/h')
   spike([s*5,-38,41],[s*8,-63,47],7,'321725/h')
  }
 }
 if(!job&&r===4)for(const s of ss){
  pipe([[s*34,23,7],[s*48,5,3],[s*51,-26,17],[s*49,-54,30],[s*58,-80,23]],[12,13,11,9,2],'38202b/h')
  rod([s*50,-43,25],[s*49,-52,29],11,bronze,9)
 }
 if(r===3)for(let s of ss){
  for(let j=0;j<3;j++){
   let x=s*(5+j*13)
   pipe([[x*.49,14+j*3,55-5*j],[x,28,49-4*j],[x*1.08,41,32-4*j],[x*1.15,55-j*6,9],[x*1.05,64-j*8,-27]],
     [1.4,12,16,12,.26],['bb1830','f63a31','db1d2b','9e1326'],9)
   pipe([[x*.65,23,58-4*j],[x,34,54-5*j],[x,47,41-6*j]],[.2,2.5,.1],'ff6553')
  }
  for(let i=0;i<3;i++)feather([s*36,26-i*8,19],[s*58,44-i*8,-19],15,'a41c29')
  feather([s*37,5,31],[s*42,21,34],6,'92162b')
  horn([[s*39,21,4],[s*54,44,0],[s*76,51,2],[s*94,46,8],[s*108,31,14],[s*113,13,21],[s*110,0,29],[s*101,-8,41],[s*89,-5,46]],[21,23,22,20,18,15,11,7,.2],'4c2225/m','311929')
  for(let i=0;i<4;i++)feather([s*(5+i*10),30,7],[s*(10+i*12),54-i*5,-24],12,'a32321')
 }
 if(r===4){
  if(!job)gronMane()
  lathe([[-53,14,14,0,33],[-48,31,29,0,32],[-35,43,32,0,33],[-26,42,32,0,33],[-17,27,24,0,33]],['6f941d/f','98b927/f','acc83b/f','94bb26/f'],20)
  sphere([0,-18,60],15,7,8,'9eb925/f')
  for(let s of ss){
   for(let j=0;j<4;j++){
    let x=s*(5+11*j)
    pipe([[x,20+j*3,54-j*5],[x*.88,31+j*2,46-j*5],[x,45,28-j*4],[x*.61,55,6],[x*.4,58,-16]],
     [.25,6,13,13,9],j%2?'372034':'4b2939',9)
    feather([x,37,48-j*5],[x,52,30-j*4],1.8,'794754')
   }
   for(let i=0;i<3;i++)feather([s*43,25-i*6,15],[s*62,34-i*11,-23],14,'281b2d')
   sphere([s*7,-19,67],3,1.9,1.4,'546211/i')
   pipe([[s*39,31,1],[s*36,42,-7],[s*19,53,-14],[0,54,-23]],[12,16,17,18],'3d2434')
  }
  mouth(4,(x,y)=>65.53-.009*x*x-.014*max(0,-y-35)**2)
  for(let s of ss){
   pipe([[s*15,-12,57],[s*22,-17,54],[s*27,-22,54]],[.3,1.25,.2],'72831a/i')
   pipe([[s*27,-11,47],[s*39,-4,42],[s*47,0,31]],[.4,2.7,1.1],'6f8914/i')
  }
  for(let s of ss){
   pipe([[s*24,-35,57],[s*27,-29,61],[s*29,-19,64],[s*28,-10,63]],[7,7,4,.2],ivory)
   ring([s*72,-14,18],10,3.2,gold)
  }
  if(job===67)return
  if(job===66){
   rod([0,43,-15],[0,63,-24],17,'3c2526')
   rod([0,61,-24],[0,69,-28],17,'962326')
   for(let j=-2;j<=2;j++)pipe([[0,62,-23],[j*7,77,-31],[j*9,74,-51],[j*6,57,-68]],[8,11,12,2],'241d25')
   return
  }
  pipe([[0,29,-4],[-7,52,-20],[-23,63,-36],[-39,61,-57]],[24,21,17,15],dark)
  rod([-15,60,-27],[-26,62,-42],21,gold)
  if(!job){
   for(let i=-2;i<=2;i++){
    const p=[[-29,61,-44],[-42+i*6,71,-62],[-49+i*11,67,-86],[-40+i*13,46,-105],[-20+i*14,17+5*sin(i*2),-111],[-8+i*13,-4+6*i,-105]]
    pipe(p,[9,14,13,11,8,.27],i%2?'39202b/h':'281727/h')
   }
   return
  }
  for(let i=-2;i<=2;i++)pipe([[-29,61,-44],[-44+i*7,71,-63],[-54+i*17,65,-88],[-52+i*18,47,-115],[-45+i*17,34,-133]],[9,14,13,10,3],'39202b')
 }
 if(r===5){
  sphere([0,3,-12],55,55,49,'d4bfdf')
  if(!study)for(let i=-3;i<=3;i++){
   let a=i*.39,dx=sin(a),dz=-cos(a)
   pipe([[dx*26,41,dz*32-10],[dx*49,25,dz*51-10],[dx*51,3,dz*54-10],[dx*59,-13,dz*59-12],[dx*72,-21,dz*66-13]],[10,18,17,11,.16],i%2?'e5d7ee':pearl,8,Y)
   pipe([[dx*43,10,dz*39-7],[dx*53,-18,dz*49-9],[dx*61,-32,dz*52-14],[dx*66,-44,dz*64-14]],[12,17,13,.2],i%2?'d0bfdc':'e6ddf6',8,Y)
  }
  for(let s of ss){
   at([s*34,37,0],()=>{
    // A tapered ear with a recessed warm bowl and a fluffy inner edge.
    loft([[-9,24,14],[6,23,14],[29,15,11],[48,7,6],[62,.3,.4]].map(([h,w,d])=>
      [[-1,0],[-.82,.72],[-.69,.89],[0,.51],[.69,.89],[.82,.72],[1,0],[.51,-.78],[0,-1],[-.51,-.78]].map(([x,z])=>[x*w,h,z*d+4])),
      (j,i)=>[2,3].includes(i)?(j===0?'db6570':j===1?'ff9a97':'f6bac1'):[1,4].includes(i)?'fff9fc':i>5?'dbc5e0':'f9eafa')
    for(let j=-1;j<=1;j++)feather([j*7,0,15],[j*9,26-abs(j)*4,14],7,'fff1e7')
   },s*14,-s*19)
   if(!study)for(let j=0;j<4;j++)feather([s*28,24-j*13,4],[s*(65+j*3),-12-j*13,-12],18,silver)
   for(let i=0;i<3;i++){
    pipe([[s*34,30,13],[s*(43+i*4),11,29-i*11],[s*(45+i*6),-17,34-i*14],[s*(45+i*9),-29,29-i*17],[s*(38+i*14),-53+i*9,40-i*21]],[9,14,13,10,.1],i%2?'dfd2e7':pearl)
   }
   if(!job){
    // Sweep the long lock along the cheek and curl the tip clear of the collar.
    const curl=[[s*26,29,48],[s*39,20,44],[s*43,0,43],[s*42,-20,46],[s*37,-35,52],[s*35,-43+s*6,52],[s*40,-49+s*7,48]]
    pipe(curl,[11,12,9,7.5,5.5,3,.18],['fff7fc','f7ecff','e8d6f0','ead8fb','fff4ff','fff9ff'],10)
    pipe(curl.slice(1).map(([x,y,z],i)=>[x-3*s,y+1,z+[10,8,6,5,2,0][i]]),[.22,1.6,1.1,.95,.66,.1],'fffaff/h',6)
   }else pipe([[s*26,29,48],[s*39,20,44],[s*42,2,45],[s*42,-21,42],[s*35,-42,55]],[12,13,9,7,.3],['fff7fc','f7ecff','e8d6f0','fff4ff'],10)
   for(let i=0;i<3;i++)feather([s*30,44+i*3,10],[s*(42+i*4),56+i*4,14],7,'fff5ff')
   pipe([[s*45,1,44],[s*49,-11,37],[s*55,-24,26],[s*66,-29,6]],[3,9,7,.2],pearl)
   if(s===-1&&!study)brooch([-45,22,52],8,ice,gold,-32)
  }
  for(let i=0;i<5;i++){
   let x=24-i*9
   let path=[[x+3,47,4],[x,46,28],[x-7,35,45],[x-14,22,55-i*2],[x-22,12-i*2,62-i*3]]
   if(i>1)path[4]=[x-28,10-i*2,59-3*i]
   pipe(path,[12,15,14,9,.24],i%2?['e1d7ec','faf1ff','fff3fa','ddcde5']:['c8b6d3','e9e1ed','f1ecff','fcf7ff'],9)
  }
  pipe([[17,45,17],[24,42,35],[29,31,44],[31,22,54],[37,5,53]],[10,14,13,9,.1],'f8f2ff')
  pipe([[22,38,44],[11,32,57],[3,20,64],[-5,5,63]],[4,7,6,.1],'fffaff')
  pipe([[14,43,46],[4,42,49],[-13,35,49],[-32,26,46],[-49,11,43]],[7,9,8,7,.13],pearl)
 }
 },r===6?0:7)
}


// Replaceable equipment. Authored independently for each of the six original slots.
const tailoring=regalia({tint,ring,leaf,feather,spike,brooch})
function crown(r,n,c,e,k){
 let [,,h]=specs[r]
 part('0'+n+'.skull')
 at([0,h,0],()=>{
  if([5,8,55,84,87].includes(k)){
   rangerHood(k)
   return
  }
  if(k===4){
   lathe([[6,67,68],[11,68,70],[16,61,63],[21,55,55],[45,46,46],[57,28,29],[60,8,8]],[iron,steel,tint(steel,1.17),iron,smoke,steel],12)
   for(let s of ss){
    pipe([[s*47,11,16],[s*44,-15,19],[s*39,-37,22],[s*31,-49,25]],[10,14,13,6],iron)
    for(let j=0;j<3;j++)rod([s*45,5-j*13,29],[s*41,-9-j*13,33],5,steelD)
   }
   return
  }
  if(r===7||r===2&&!k){
   hood(r,c,e)
   if(r===2||n>0||k)brooch([0,35,r===2?65:49],11,gem[r],e)
   if(r===7)for(let s of ss){
    pipe([[s*33,-35,43],[s*47,-14,44],[s*49,4,45],[s*35,28,47],[s*18,39,47],[s*6,49,44]],[3,4,6,4,5,4],n?e:gold)
    feather([s*21,37,45],[s*54,23,36],12,'a238df')
    for(let j=0;j<3;j++)pipe([[s*36,30-j*12,27],[s*55,20-j*9,8],[s*69,14-j*7,-25],[s*51,7-j*6,-67]],[6,10,13,1],j===1?'742391':'9532c7')
   }
   if(r===2)for(let s of ss){
    pipe([[0,33,63],[s*17,34,61],[s*31,29,57],[s*43,20,40]],4,e)
    leaf([s*29,27,49],[s*55,41,26],9,jade)
    leaf([s*33,26,50],[s*59,26,31],7,jade)
   }
  }else if(r===6){
   for(let s of ss){
    if(k)horn([[s*34,32,6],[s*53,49,-16],[s*65,61,-41],[s*73,74,-66],[s*76,91,-77]],[15,16,12,8,.35],n?e:gold,n?c:bronze)
    else horn([[s*34,30,3],[s*48,43,-23],[s*59,51,-55],[s*65,54,-81],[s*67,63,-95],[s*64,76,-92],[s*59,83,-75]],[15,16,14,11,8,4,.12],n?e:gold,n?c:bronze)
   }
  }else if(r===1&&!k&&[1,4].includes(n)){
   lathe([[26,51,47],[35,53,48],[48,42,38],[56,19,22]],[hide,e,c],12)
  }else if(r===1||r===0&&[1,3,4].includes(n)){
   lathe([[9,56,56],[13,60,58],[23,60,58],[45,50,46],[59,31,31],[64,8,8]],[bronze,e,smoke,tint(c,1.3),c],14)
   pipe([[0,16,56],[0,39,49],[0,59,28],[0,63,0],[0,56,-32],[0,17,-55]],7,e)
   block([0,17,57],25,21,11,e,5)
   if(k||n)brooch([0,18,63],9,gem[r],e)
   if(!k&&r===0)for(const s of ss)pipe([[s*49,22,10],[s*53,4,12],[s*51,-21,19],[s*46,-32,28]],[10,11,9,3],[c,c,e],8)
   for(let s of ss){
    block([s*49,4,7],16,53,31,c,6)
    if(r===1&&!k)for(let i=0;i<3;i++)at([s*50,12+i*12,11],()=>{
     pipe([O,[s*16,2,0],[s*(26+i*6),13,0],[s*(34+i*8),23+i*4,0]],[4,8,7,1],ivory,6)
    },s*17)
   }
  }else if(r===4||r===3||r===5){
   for(let s of ss){
    if(r===4)pipe([[s*22,53,-7],[s*20,63,-15],[s*14,67,-29]],[3,5,2],e)
    if(r===3)feather([s*35,43,4],[s*17,60,-21],8,'85202a')
    if(r===5||n)brooch([s*46,15,31],7+n,gem[r],e,s*44)
   }
  }else{
   lathe([[12,54,53],[16,57,56],[24,56,54],[26,54,52]],[bronze,e,c])
   brooch([0,19,55],17,gem[r],e)
  }
  if(!n)return
  if(!k)return tailoring.headdress(r,n,c,e)
  for(let s of ss){
   let root=[s*42,20,25]
   if(r===3||r===6){
    for(let j=0;j<n%3+1;j++)spike([s*(29-j*8),35,8-j*18],[s*(36-j*8),54+n*4,-9-j*20],10,e)
    brooch([s*46,15,38],8+n,gem[r],e,s*36)
   }else if(n===1||n===4){
    for(let j=0;j<n%3+2;j++)leaf(add(root,[0,-j*6,0]),[s*(61+j*6),38+n*5-j*12,3],9,j%2?c:e)
   }else for(let j=0;j<n;j++)feather(add(root,[s*j*2,-j*5,0]),[s*(61+j*5),69-j*12,-9-j*4],9,j%2?e:c)
  }
  if(n===4&&r!==6)pipe([[0,46,-2],[0,75,0],[0,78,-36],[0,58,-58]],[9,17,16,3],c)
  if(n===3)brooch([0,35,r===6?40:55],15,gem[r],e)
  if(n===5)for(let j=-2;j<=2;j++)spike([j*14,36,29],[j*16,70-abs(j)*7,18],8,e)
 },r===6?0:7)
}
const steelD='68566c/m'
function body(r,k){
 let [a,w,h,y,f]=specs[r]
 part('body.torso')
 lathe([[65,w-2,31],[108,w*.97,34],[y,a*.8,37],[y+12,w*.82,33],[h-36,25,23]],line[r],12)
 if(study)return legs(r)
 if(r!==7||k===84)for(let s of ss){
  part('body.shin'+(-s))
  if(!k){
   // One-piece hero legs share the runtime hip and ankle pivots. Place
   // the kneecap on that axis, forward of the shin rather than outside it.
   const hip=s*f*.68,ankle=s*f,radius=w*.39+2
   const ring=(t,width,depth,z)=>[24+(62+hipLift[r])*(1-t),width,depth,hip+(ankle-hip)*t,z]
   // Continuous rings keep the lower rim of the knee inside the boot cuff.
   lathe([ring(0,radius,21,0),ring(.3,radius*1.04,21,2),ring(.44,radius*.96,20,4),
    ring(.5,radius,21,5),ring(.56,radius*.98,21,6),ring(.62,radius*.93,20,4),
    ring(.7,radius*.88,18,2),ring(1,17,16,0)],
    (j,i)=>j>=2&&j<=4&&(i<=1||i>=9)?iron:line[r],12,.5)
   continue
  }
  rod([s*w*.55,84,0],[s*f,20,1],w*.39+2,line[r],10,19)
  sphere([s*f*.87,51,0],w*.4,21,20,iron)
 }
}
function chest(r,n,c,e,k){
 let [a,w,h,y]=specs[r],d=r===4?51:r===2||r===5?33:42
 part('1'+n+'.torso')
 if(!k&&n&&(r===5||r===2)){
  // Same fitted waist and rib sections. The fox wears a wrap jacket;
  // the archer has an overlapping leaf yoke and a single quiver strap.
  const fox=r===5,fabric=c+'/t',lining=tint(fabric,.53)
  lathe([[82,35,32],[96,35,34],[111,35,34],[132,42,38],[153,45,41],[165,35,33],[177,27,26]],
   [lining,fabric,tint(fabric,.82),fabric,fabric,lining],18)
  lathe([[88,40,38],[92,42,40],[101,42,40],[105,39,37]],[e,fox?lining:'69422e/l',e],16)
  if(fox){
   lathe([[145,36,36],[152,42,42],[159,43,41],[166,39,38],[173,32,33]], [lining,fabric,tint(fabric,1.3),lining],16)
   pipe([[35,161,22],[19,147,40],[-4,130,41],[-25,111,30],[-32,102,22]],[6,6,5,4,3],e,7,Z,.43)
   for(const s of ss)leaf([19,98,37],[19+s*19,108,34-s*9],8,fabric)
   brooch([19,98,39],7,gem[r],e)
   if(n===2)ring([-17,139,39],9,2,e,-24)
   if(n===4)pipe([[-36,154,19],[-22,163,38],[0,159,43],[27,151,36]],[6,8,7,3],tint(c,1.36)+'/t')
   if(n===3||n===5)for(let i=0;i<5;i++)leaf([-18,139,37],[-18+12*sin(i*1.257),139+12*cos(i*1.257),40],4,e)
  }else{
   for(const s of ss)for(let i=0;i<3;i++)leaf([s*(35-i*8),162-i*6,24+i*6],[s*(19-i*8),133-i*6,40+i*2],11,i===1?e:fabric)
   pipe([[-40,162,-15],[-38,153,29],[-19,134,44],[4,117,40],[29,96,28]],5,'664332/l',8,Z,.5)
   brooch([0,97,42],10,gem[r],e)
   if(n===3||n===5)for(const s of ss)for(let i=0;i<3;i++)leaf([s*25,141-i*7,35],[s*13,120-i*6,40],7,i===1?e:tint(c,1.3)+'/t')
  }
  return
 }
 lathe([[87,w,34],[95,w+1,36],[117,w+3,d],[y,w+11,d],[y+16,w+3,34],[y+20,w-7,31]], [line[r],c,c,tint(c,1.2),line[r]],14)
 for(let i=0;i<3;i++){
  let h0=110+i*13
  shell(-102,102,12,[[h0,w+i*3,d+1+i],[h0+3,w+4+i*3,d+3+i],[h0+14,w+5+i*3,d+4+i]],[line[r],n||r===2||r===4?c:plate[r]],t=>-7*cos(t))
 }
 if(r===1&&!k){
  shell(-51,51,10,[[103,w+9,d+5],[134,w+12,d+11],[154,w+9,d+10]],['643325/l',tint(c,.72)],t=>-6*cos(t))
  for(const s of ss){
   pipe([[s*31,137,48],[s*35,157,39],[s*36,168,4],[s*35,148,-31]],[9,8,8,7],hide,7,Z,.55)
   block([s*31,141,49],17,11,7,e,2)
   block([s*29,113,46],29,24,12,strap,4)
  }
 }else if(r===4||r===5||[5,30,55].includes(k)){
  for(let s of ss)at([0,133,d+8],()=>{
   block([0,0,0],w*2+41,14,8,hide,3)
   for(let j of [-1,1])block([j*32,0,4],6,16,4,e,1)
  },0,s*35)
 }else{
  for(let s of ss)pipe([[0,y-3,d+6],[s*w*.57,y+4,d+2],[s*w,y+15,20],[s*a,y+13,2]],[10,9,9,7],n?e:c)
 }
 if(r===5||r===7||k===55)for(let j=0;j<3;j++)lathe([[y+6+j*8,40,36],[y+13+j*8,42,40],[y+18+j*8,38,37]],tint(c,1-j*.1))
 lathe([[91,w+3,d],[94,w+6,d+3],[105,w+6,d+3],[108,w+4,d]],[dark,hide,strap])
 brooch([0,99,d+4],r===1?15:12,gem[r],e)
 if(r!==5&&r!==1)brooch([0,y-3,d+19],k?11:19,gem[r],e)
 if(r===2||r===3||r===6||r===0){
  shell(-125,125,18,[[y+2,w+1,45],[y+13,w+5,46],[y+20,w-1,39],[y+27,w-6,35]], [line[r],n?c:plate[r],n?e:cloth[r]],t=>-10*cos(t))
 }
 if(r===4)for(let s of ss){
  sphere([s*35,142,15],39,36,29,'869f17')
  pipe([[s*57,157,-5],[s*46,179,3],[s*20,176,10]],[21,21,26],'81a019')
 }
 if(!k&&!n)for(const s of ss){
  if(r===3){
   for(let i=0;i<3;i++)pipe([[s*5,111+11*i,47],[s*27,118+11*i,46],[s*48,120+11*i,30]],[3,6,3],'301f30/a',6)
   pipe([[s*5,111,49],[s*20,116,48],[s*17,124,49],[s*35,133,42]],[.6,2,1.6,.3],'ff5521/e',5)
  }
  if(r===6)for(let i=0;i<3;i++)leaf([s*35,154-11*i,36],[s*9,127-10*i,55],13,i%2?'6390c1/a':'acd5f3/a')
  if(r===7)pipe([[s*47,164,23],[s*32,142,51],[s*7,130,56],[s*30,111,47]],[7,8,7,3],'aa60cc/t',8)
  if(r===4)pipe([[s*21,95,53],[s*48,94,46],[s*61,94,14],[s*57,94,-28]],[7,9,9,7],'5d3424/l')
 }
 if(n&&!k){
  if(n===4){
   for(const s of ss){
    block([s*(w-9),110,d-5],23,19,12,hide,4)
    block([s*(w-9),114,d+1],23,6,5,strap,1)
   }
  }else if(r===4||r===1){
   const y0=r===4?132:120
   ring([0,y0,d+14],n===3?21:14,3,e)
   for(const s of ss)leaf([s*15,y0+13,d+12],[s*19,y0-14,d+18],6,n===5?ivory:bronze)
  }else for(const s of ss)for(let i=0;i<(n===3?3:2);i++){
   const p=[s*(w-11),y-12*i,d]
   if(r===7)pipe([p,[s*24,127-10*i,d+9],[0,117-10*i,d+7]],[6,5,3],i===0?e:c+'/t',7)
   else leaf(p,[s*6,121-9*i,d+12],12,i===0?e:tint(c,1.15))
  }
  return
 }
 if(n)for(let s of ss)for(let j=0;j<1+n%3;j++){
  let p=[s*(13+j*9),116+3*j,d+5-j]
  if(n%2)leaf(p,add(p,[s*(9+n),21,0]),6,e)
  else brooch(p,5,e.slice(0,6),n===2?silver:bronze)
 }
}
function shoulders(r,n,c,e,k){
 let [a,w,h,y]=specs[r]
 part('2'+n+'.torso')
 if(!k&&n&&r===5){
  for(const s of ss)at([s*a,y,0],()=>{
   const drop=[0,28,18,36,24,32][n]
   // Bell sleeves: the hem opens toward the outer arm. Keep the inner
   // edge up beside the obi and ease the shoulder into the neckline.
   loft([[-drop,26,30],[4-drop,27,31],[-5,23,27],[10,24,27],[17,17,19],[20,9,10]].map(([h,w,d],i)=>
    Array.from({length:16},(_,j)=>{
     const a=j*PI/8,fold=1+.046*cos(5*a)
     return [w*sin(a)*fold,h-(i<2?7:2)*s*sin(a),d*cos(a)*fold]
    })),[e,c+'/t',c+'/t',tint(c,1.12)+'/t',c+'/t'])
   if(n===1)for(let i=-1;i<=1;i++)leaf([s*6,-17,25],[s*(26+7*i),14+8*i,15-i*6],7,i===0?e:'ff7f53/t')
   if(n===2)for(let i=-3;i<=3;i++)feather([s*7,12,i*6],[s*(31-abs(i)*2),-13+abs(i)*4,i*10],10,i%2?'dbbde6/h':'f4e5fc/h')
   if(n===3||n===5){
    for(const t of ss){
     leaf([0,3,28],[t*24,19,23],10,n===3?c+'/t':e)
     leaf([0,3,28],[t*17,-12,31],6,n===3?e:c+'/t')
    }
    brooch([0,3,29],5,gem[r],e)
   }
   if(n===4)for(let j=0;j<2;j++)leaf([s*14,13,14],[s*(45-j*8),-18,-12+j*13],10,tint(c,1+j*.26)+'/t')
  })
  return
 }
 if(!k&&n){
  for(const s of ss)at([s*a,y,0],()=>tailoring.pauldron(r,n,s,c,e),0,-s*7)
  return
 }
 if(!k&&!n&&r===3){
  for(const s of ss)at([s*a,y,0],()=>{
   lathe([[-14,42,47],[-9,45,49],[10,40,46],[18,38,42],[33,24,28],[37,9,16]],
    [bronze,'3f2e40/a',gold,'49364b/a','281c32/a'],9)
   for(let i=-1;i<=1;i++)spike([s*23,15,i*21],[s*(54-8*abs(i)),38-5*abs(i),i*34],13,'352437/a',5)
   brooch([s*9,3,46],9,'ef3619',bronze)
  })
  return
 }
 if(!n&&[0,1,3,6].includes(r)){
  let width=r===1?1.06:1
  clone('20.torso','07',([x,cy,z])=>[x*width+(a-73*width)*Math.sign(x),cy+y-149,z],
    t=>t.endsWith('/g')?(k&&!([46,47,60,78].includes(k))?e:t):t.endsWith('/c')?gem[r]+'/c':tint(c,.58+parseInt(t.slice(0,2),16)/290))
  if(r===6){
   part('20.torso')
   for(let s of ss)for(let i=0;i<2;i++)for(let j=-2;j<=2;j++){
    let p=[s*(a+28+j*5),y+21-i*10,j*12]
    leaf(p,add(p,[s*21,-27,6]),10,i?'2476cc':'4eb1f5',X)
   }
  }
  return
 }
 for(let s of ss)at([s*a,y,0],()=>{
  if(r===4||r===5||r===2){
   let fur=r===2?(n?e:jade):n?e:ivory
   sphere(O,r===4?47:34,25,38,r===4?skins[r]:c)
   if(r===4)for(let i=-3;i<=3;i++){
    let t=i*.42
    feather([s*-6,36,12*sin(t)],[s*58*cos(t),10-abs(i)*5,61*sin(t)],23,i%2?ivory:'fff2dc',Y)
   }
   for(let i=-3;i<=3;i++)for(let j=0;j<2;j++){
    let t=i*.48+j*.16,p=[s*(7+j*13)*cos(t),21-j*12,(10+8*j)*sin(t)]
    let b=[s*(37+j*8)*cos(t),-3-j*16,(43+j*7)*sin(t)]
    if(r===2)leaf(p,b,13,i%2?tint(fur,.76):fur,Y)
    else feather(p,b,14,i%2?tint(fur,.86):fur,Y)
   }
  }else{
   lathe([[-16,37,39],[-13,42,44],[-4,43,45],[-2,42,44],[14,37,39],[27,25,27],[31,10,10]],[bronze,e,honey,c,c,e],14)
   shell(-100,100,10,[[-6,43,45],[1,45,46],[15,39,40],[19,36,37]],[e,r===6?frost:c,e])
   if(r===6)for(let j=-2;j<=2;j++)feather([j*10,10,38],[j*13+s*6,-19,49-abs(j)*3],9,'46a1f8')
   if(!k&&r!==7)brooch([s*12,5,42],9,gem[r],e,s*15)
  }
  if(n||[66,67,78,60].includes(k))for(let j=0;j<1+n%3;j++){
   let p=[s*(17+8*j),17,16-11*j]
   if(n===1||n===4)sphere(p,10+n,10+n,10+n,e)
   else spike(p,add(p,[s*(13+n*3),17+4*j,-9]),10,e)
  }
 },0,-s*7)
}
function skirt(r,n,c,e,k){
 let [a,w]=specs[r],robe=r===7||[8,87,84].includes(k),low=robe?32:61-(n%3)*4
 part('3'+n+'.skirt')
 if(!k&&n&&r===5){
  lathe([[65,44,36],[82,40,35],[94,36,33]],tint(c,.62)+'/t')
  for(const s of ss)for(let i=0;i<4;i++){
   const end=[0,55,61,49,63,58][n]-i*[0,4,10,2,3,8][n]
   shell(s*(18+i*40),s*(61+i*40),6,[[end,57,50],[end+3,57,50],[89,40,38]],[e,i%2?c+'/t':tint(c,.8)+'/t'],(v,t)=>8*sin(t*PI))
  }
  return
 }
 if(!k&&n){
  // Soft cloth hangs in wide overlapping panels. Armour uses individual
  // lames, with the centre split exposing the leg as it lifts.
  const soft=r===2||r===7||n===4||r===4
  const bottom=(robe?30:55)+[0,3,-4,-6,9,-3][n]
  const cuts=[0,8,10,6,4,7][n]
  const mat=soft?c+'/t':c+'/a'
  lathe([[bottom+8,w+12,45],[82,w+5,41],[99,w,37]],tint(mat,.62))
  for(let i=0;i<cuts;i++){
   const start=i*360/cuts,end=(i+1)*360/cuts
   const angle=(start+end)*PI/360
   const long=(n===3?9:5)*(1-abs(sin(angle)))
   const flare=robe?25:soft?20:14
   const b=bottom-long+(i%2)*3
   const row=[[b,w+flare,robe?60:51],[b+4,w+flare+1,robe?61:52],[83,w+7,43],[94,w+3,39]]
   shell(start+.8,end-.8,6,row,[n===4?hide:e,i%2?tint(mat,.87):mat,mat],(a,u,y)=>y>=83?0:-[0,2,8,12,2,7][n]*sin(PI*u))
  }
  if(r===1||n===3&&!robe){
   const end=r===1?bottom-9:bottom-6
   plaque([[-21,91],[-17,end+7],[0,end],[17,end+7],[21,91]],53,6,n===4?hide:mat,3,e)
   if(r===1&&n===4)block([0,70,56],31,19,8,strap,3)
   else brooch([0,71,54],8,gem[r],e)
  }else if(r===2||r===4){
   for(const s of ss)for(let j=0;j<3;j++)leaf([s*(17+j*8),85,43-4*j],[s*(25+11*j),bottom-10+4*j,50-7*j],9,j===1?e:mat)
  }
  return
 }
 lathe([[low+1,w+13,47],[80,w+7,41],[99,w,37]],tint(c,.68))
 for(let i=0;i<8;i++){
  let lo=low+3*(i%2)
  shell(i*45+2,i*45+44,4,[[lo,w+16,50],[lo+3,w+19,51],[lo+9,w+16,49],[91,w+4,39]],(j,k)=>j===0?line[r]:j===1?e:(n===1||n===3)&&!k?e:c,(t,u)=>n%2||robe?-7*sin(u*PI):2*sin(t*2))
 }
 if(r===1||r===4||n===3)plaque([[-25,91],[-21,62],[0,52],[21,62],[25,91]],53,8,r===1?hide:c,3)
 if(n===4||n===5||r===2)for(let j=-2;j<=2;j++)leaf([j*12,86,44],[j*15,low-5-j%2*6,55],7,e)
}
function feet(r,n,c,e,k){
 let [,,,,f]=specs[r]
 if(r===7&&k!==84){
  part('4'+n+'.wisps')
  for(let j=0;j<9+n;j++){
   let t=2*j*PI/(9+n),p=[sin(t)*(k?57+n:51+n),20+sin(4*t)*10,42*cos(t)]
   at(p,()=>lathe([[-9,1],[0,9+j%4],[8,4]],j%2?c:e,5),0,j*31)
  }
  return
 }
 for(let s of ss){
  part('4'+n+'.leg'+(-s))
  at([s*f,0,0],()=>{
   let big=r===4||r===6||r===1
   let w=big?34:r===2||r===5?22:27
   slab([[0,w,31,9,0,6],[4,w+1,35,8,0,7],[10,w+1,35,8,0,7],[22,w-1,31,9,0,6],[30,w-7,23,8]], [dark,iron,c,c])
   lathe([[18,w-6,w-7],[22,w-4,w-4],[39,w-2,w-3],[46,w-1,w-3],[48,w-3,w-5]], [line[r],c,e,tint(c,.7)],10)
   if(!k&&r===3&&n>0){
    for(const t of ss)slab([[0,12,18,4,t*14,32],[8,13,19,5,t*14,32],[23,11,13,4,t*11,27]],['261523/a',tint(c,.66)])
   }
   if(r===6||r===4||n===2&&r!==5&&r!==3&&r!==2)for(let i=-1;i<=1;i++){
    let x=i*(w*.61)
    sphere([x,17,29],12,13,18,c)
    pipe([[x,19,36],[x,16,48],[x,6,56]],[9,8,.4],r===6?ivory:steel,7)
   }
   if(r===3)for(let side of ss)leaf([side*16,9,25],[side*28,42,22],8,n?e:fire)
   if(r===5&&n){
    if(n===1||n===3)for(const z of [-13,23])block([0,4,z],43,8,12,'603428/w',2)
    if(n===3)for(const t of ss)sphere([t*17,34,16],6,6,6,gold)
   }
   if(r===5)for(let j of [-1,1])pipe([[j*18,38,1],[j*8,33,22],[-j*12,21,33],[-j*20,14,29]],4,n?e:turq)
   if(r===1)for(let j of ss)sphere([j*19,16,45],4,4,4,gold)
   if(r===3)for(let j of ss)pipe([[0,26,33],[j*9,23,37],[j*22,10,38]],3,n?e:fire)
   if(r===1||n===1||n===3)block([0,17,38],w*1.5,15,12,e,5)
   if(r===2||n>=3)brooch([0,37,w-2],8,gem[r],e)
   if(!k&&r===2&&n===2)for(const t of ss)leaf([t*13,12,35],[t*20,36,14],6,e,X)
   if(r===4||n===5&&![2,5].includes(r))for(let i=0;i<10;i++){
    let t=PI*i/5
    feather([sin(t)*(w-5),51,cos(t)*(w-5)],[sin(t)*(w+6),28,cos(t)*(w+6)],10,n?e:ivory)
   }
   if(n===4&&r!==5)spike([0,19,-20],[0,15,-46],8,e)
   if(!k&&n){
    if(n===2||n===5)for(let j=0;j<2;j++)shell(-47,47,5,[[24+11*j,w-2,w],[33+11*j,w,w+2],[37+11*j,w-1,w+1]],[c,e],t=>-6*cos(t))
    if(n===3)for(const t of ss)leaf([t*(w-6),26,14],[t*(w+4),52,-9],7,e,X)
    if(n===4)pipe([[s*w,19,4],[s*(w-7),25,19],[0,28,28],[-s*(w-8),35,20]],4,hide,6)
   }
  },s*(k?24:heroToe[r]))
 }
}


// Back pieces are authored against the shoulder blades, not at the cape hem.
// Put hardware on the torso and reserve the cloth channel for flexible spans.
function houseBack(r,n,c,e){
 const rigid=()=>part('5'+n+'.torso')
 const moving=()=>part('5'+n+'.cape')
 const ash='342433/a', bone='f2d4a3/b', leather='653128/l'
 rigid()
 for(const s of ss){
  pipe([[s*28,157,-19],[s*34,147,-37],[s*29,121,-44],[s*20,103,-38]],[7,8,7,6],leather,7)
  rod([s*29,134,-35],[s*29,134,-53],9,n?e:bronze,8)
 }
 if(r===3&&n===4){
  at([0,127,-67],()=>{
   lathe([[-48,19],[-39,32],[-29,34],[18,34],[28,32],[38,17],[47,16],[51,20]],
    [ash,e,'72351d/a',e,ash,bronze,e],12)
   for(const s of ss)pipe([[s*15,39,0],[s*36,31,0],[s*41,6,0],[s*31,-8,0]],5,iron)
   lathe([[48,16],[55,14],[57,8]],'ffb335/c',8)
   brooch([0,0,-34],13,'ff9727',gold,180)
  })
  return
 }
 if(r===3||r===6){
  const dragon=r===6
  const rib=dragon?(n?e:'b9ebff/a'):n===5?bone:ash
  const web=dragon?(n?c+'/c':'3477cd/c'):n?c+'/t':'8e152f/t'
  const height=[0,14,-9,23,18,5][n]
  const flare=[0,-7,12,5,-10,15][n]
  moving()
  for(const s of ss){
   const root=[s*21,130,-35],joint=[s*60,158,-64],peak=[s*(99+flare),188+height,-87]
   pipe([root,joint,peak],[13,11,7],rib,8)
   if(dragon){
    for(let j=0;j<6;j++){
     const a=mix(root,peak,.16+j*.157)
     const b=[s*(42+j*18+flare),36+height*.4+j*(13+n*.5),-116-j*3]
     const edge=n===4?'c9edff/c':j%2?tint(web,1.28):web
     leaf(a,b,17,edge)
     pipe([a,mix(a,b,.45),b],[4,3,.3],j%2?rib:'94eaff/c',5)
     feather(add(a,[0,2,4]),add(a,[s*18,-31,-23]),12,rib)
    }
    spike(joint,add(peak,[s*23,19,-12]),9,rib)
   }else{
    const top=[root,joint,peak,[s*(131+flare),151+height,-100]]
    const tips=[[s*13,78,-76],[s*42,37,-117],[s*88,67,-127],[s*(139+flare),103,-120]]
    for(let i=0;i<4;i++){
     const a=top[i],b=tips[i]
     if(i<3){
      const bend=add(mix(b,tips[i+1],.52),[0,20,-6])
      if(n!==5)loft([[a,mix(a,top[i+1],.5),top[i+1]],[b,bend,tips[i+1]]],i%2?tint(web,.73):web,false,false)
      pipe([a,top[i+1]],[8,6],rib,7)
      pipe([b,bend,tips[i+1]],[1.6,2,1.6],n?e:'d54a29/t',5)
     }
     pipe([a,mix(a,b,.53),b],[6,4,.7],rib,7)
     if(n===5)leaf(a,b,10,'51d4ff/c')
    }
    spike(peak,add(peak,[s*8,19,-3]),6,bone)
   }
  }
  return
 }
 if(r===4&&n){
  if(n===1||n===3){
   at([0,133,-70],()=>{
    lathe([[-34,44],[-29,47],[-23,45],[23,45],[29,47],[34,44]],[bone,e,c+'/w',e,bone],14)
    for(let j=0;j<10;j++){
     const p=(a,y)=>[47*cos(a*PI/5),y,47*sin(a*PI/5)]
     pipe([p(j,-28),p(j+.5,28),p(j+1,-28)],2.1,leather,5)
    }
   },0,0,90)
   for(const s of ss){
    rod([s*22,84,-108],[s*57,172,-95],4,oak)
    sphere([s*57,172,-95],9,9,9,bone)
    if(n===3)spike([s*39,158,-108],[s*62,182,-122],9,bone)
   }
  }else if(n===2){
   lathe([[55,16,16,0,-61],[69,23,22,0,-61],[156,24,25,0,-61],[183,17,17,0,-61]],[bronze,c+'/w',e],8)
   for(const s of ss){
    pipe([[s*12,159,-66],[s*43,165,-72],[s*56,197,-74]],[15,10,1],bone)
    rod([0,129,-87],[s*21,143,-77],5,e)
    rod([0,112,-87],[s*21,126,-77],5,e)
   }
   brooch([0,155,-85],11,'ff5221',bronze,180)
  }else{
   for(const s of ss)rod([s*36,97,-51],[-s*36,140,-51],7,leather)
   if(n===4)for(const j of [-1,0,1]){
    const t=[j*57,228-abs(j)*22,-69]
    rod([-j*20,62,-48],t,5,oak)
    spike(t,add(t,[j*11,51,-4]),12,steel)
   }else{
    rod([0,78,-58],[0,258,-74],6,oak)
    rod([-54,232,-74],[54,232,-74],5,bone)
    moving()
    for(const s of ss){
     loft([[[0,229,-74],[s*47,229,-74],[s*47,229,-78],[0,229,-78]],
      [[0,167,-91],[s*43,153,-98],[s*43,153,-102],[0,167,-95]],
      [[s*14,116,-111],[s*36,90,-132],[s*36,90,-136],[s*14,116,-115]]],c+'/t')
     spike([s*16,240,-78],[s*28,277,-85],10,bone)
    }
    sphere([0,234,-82],24,23,16,bone)
    for(const s of ss)sphere([s*9,236,-96],6,5,3,ash)
   }
  }
  return
 }
 if(r===7&&n){
  const lamp=(p,size)=>at(p,()=>scale(size,size,size,()=>{
   lathe([[-47,6],[-38,26],[-31,23],[19,24],[23,31],[39,10],[42,6]],[e,ash,n===4?'ffa23d/c':'6bead9/c',e,c+'/a',e],8)
   for(let i=0;i<4;i++)at(O,()=>rod([0,-33,24],[0,21,24],3,ash),i*90)
   ring([0,49,0],9,2,e)
   spike([0,-40,0],[0,-69,0],6,e)
  }))
  if(n===1||n===4){
   pipe([[0,131,-36],[0,194,-64],[0,192,-99],[0,175,-100]],[8,5,5,3],n===4?'744529/w':e)
   lamp([0,120,-100],1)
  }else{
   ring([0,152,-78],94,4,e)
   for(const s of ss){
    pipe([[s*26,136,-40],[s*53,104,-66],[s*76,96,-78]],5,c+'/a')
    if(n===3)lamp([s*94,132,-78],.46)
    if(n===5)spike([s*89,155,-78],[s*122,155,-78],11,e)
   }
   for(let j=0;j<8;j++)brooch([94*sin(j*PI/4),152+94*cos(j*PI/4),-78],9,c.slice(0,6),e,180)
  }
  return
 }
 moving()
 for(let j=-4;j<=4;j++){
  const fur=r===4,x=j*13,fall=fur?60+abs(j)*6+(j%2)*7:24+abs(j)*10
  const path=[[x*.58,152,-34],[x*.96,132,-59],[x*1.25,104,-77],[x*1.63,fall,-113+cos(j*3)*8]]
  pipe(path,[9,15,16,fur?4:8],fur?(j%2?'57382a/t':'714731/t'):j%2?'622682/t':'9836be/t',7,Z,.36)
  if(fur)feather(path[0],add(path[1],[x*.23,-23,-25]),15,j%2?'c59b73/t':'e3c39d/t')
  else pipe(path.map(p=>add(p,[4,0,-5])),[1,2,1,.3],j%2?'d786f4/t':gold,5)
 }
}

const slots=[crown,chest,shoulders,skirt,feet,houseBack]
function outfit(r,n,k=0){
 if(study&&!n&&!k)return baseSet(r,clone)
 const color=cloth[r]
 for(let slot=0;slot<6;slot++){
  if(r===0&&!k&&!n){
   let id=['02','03','07','04','06','05'][slot]
   if(slot===4)for(let s of ss)clone('40.leg'+(-s),p=>p.group.startsWith('06')&&p.name.endsWith('.'+s))
   else clone(slot+'0.'+['skull','torso','torso','skirt','','cape'][slot],id)
   continue
  }
  let c=n?fabric[r][n]:(slot===2||slot===4||slot===3)&&!k?plate[r]:color
  if(!n&&r===6&&slot===5)c='1642bb'
  if(!n&&r===3&&slot===1)c=plate[r]
  if(!n&&r===7)c=slot===0?'8026ab':'6a218f'
  if(!n&&r===5&&slot===1)c='127f81'
  if(!n&&r===5&&slot===4)c='25313b'
  if(!n&&r===7&&slot===4)c='a720e5/c'
  if(!n&&r===4&&slot===1)c='678518'
  if(!n&&r===4&&slot===5)c='69401f'
  let e=n?trim[r][n]+'/g':r===2?'c3db27':r===5?'d28a50/m':r===4?'d79237/g':gold
  if(k&&!([46,47,78].includes(k)))e=k===8?ice:k===87?turq:steel
  if(study&&!k&&slot===5)alternateBack(r,n,c,e)
  else slots[slot](r,n,c,e,k)
 }
}
// Limb meshes in rest space. The longitudinal axis of both arm links is +Y,
// and the handle runs down the centre of the closed fingers at local X=Z=0.
function arms(r,k=0){
 let c=k?gloves(k):[steel,'915540',hide,'c82722','84a523','86503a','498ad6','622c69'][r]
 let w=[23,24,17,22,27,18,24,21][r]
 if(study){
  vambrace(r,k===4)
  gripHand(r,k===4)
  if(field)return
 }else{
 part('body.upper')
 lathe([[0,.72*w],[8,w],[41,w*.94],[54,.9*w],[60,.71*w]],r===4?skins[r]:line[r])
 sphere([0,9,0],w*1.11,w*1.01,w*1.1,r===4?skins[r]:line[r])
 if(r===4)sphere([0,28,0],w*1.47,37,w*1.38,skins[r])
 part('body.lower')
 lathe([[-6,.69*w],[3,1.13*w],[9,1.18*w],[14,1.12*w],[43,w],[49,w],[53,.9*w],[61,.76*w]], [iron,gold,bronze,k?c:r===4||r===2?hide:c,iron,k?steel:gold,iron],12)
 if(r===0||r===1||r===6||r===3)for(let j=0;j<3;j++){
  let y=14+j*9,t=w*(1.14-.044*j)
  lathe([[y,t],[y+2,t+1],[y+8,t],[y+9,t-2]], [tint(c,1.24),tint(c,1-j*.12),iron],12,.5)
 }
 if(r===2||r===4)for(let i=0;i<8;i++){
  let t=i*PI/4
  sphere([w*1.08*sin(t),23,w*1.08*cos(t)],3,3,3,gold)
 }
 if(r===7&&!k)lathe([[0,31],[6,37],[10,36],[19,27],[49,21]], [gold,gold,cloth[r],violet])
 part('body.fist')
 scale(w/22,w/22,w/22,()=>{
  // A C-shaped palm around a 14-unit shaft, with individual folded knuckles.
  block([-12,0,-6],17,39,26,tint(c,.71),7,4)
  block([1,0,-13],26,39,12,tint(c,.8),4)
  for(let j=0;j<4;j++){
   let y=14-j*9.65
   pipe([[3,y,-13],[12,y,-10],[16,y,0],[13,y,11],[4,y,15],[-5,y,13],[-10,y,9]],[5,5.2,5.4,5.6,5.5,4.8,3.5],[iron,c,tint(c,1.1),c,tint(c,.87),tint(c,.7)],8,Y)
  }
  pipe([[-15,-1,-5],[-19,8,3],[-16,17,13],[-10,15,18],[-5,9,19]],[8,9,8,8,5],c,8)
 })
 }
 part('body.closed')
 sphere(O,w*.85,w*.78,w*.8,tint(c,.78))
 scale(w/22,w/22,w/22,()=>{
  for(let j=0;j<4;j++){
   let x=(j-1.5)*9.8,top=11-abs(j-1.5)*1.8
   pipe([[x,top,-9],[x,top+3,7],[x,top-2,15],[x,-9,16],[x,-17,9],[x,-14,-4]],[5.4,5.7,6,5.8,5.2,3.5],[c,c,tint(c,.95),tint(c,.75),iron],8)
  }
  pipe([[-19,7,0],[-22,2,10],[-17,-3,16],[-13,-8,15]],[8,8,7,4],c,8)
 })
 // Palm faces the thigh. Index finger lies toward +Z, pinky trails
 // behind. Bend successively farther in toward the heel of the hand.
 part('body.relaxed')
 scale(w/24,w/25,w/24,()=>{
  const leather=tint(c,.74)
  sphere([0,3,0],11.8,15.4,17.5,leather)
  sphere([5,4,0],8,12.6,17.6,c)
  if([0,1,3,6].includes(r)){
   pipe([[9,10,0],[11,4,0],[11,-2,0],[10,-5,0]],[8,10,10,8], [tint(c,1.08),c,leather],8,Z)
  }
  for(let i=0;i<4;i++){
   const z=13.5-i*9,len=[17,19,17.6,13][i],rad=[4.72,4.82,4.58,4.18][i]
   const curl=i*1.65
   const path=[[6,2,z*.88],[8,-6,z],[7-curl*.36,-6-len*.5,z*1.04],[3-curl,-6-len*.87,z*1.06],[-2-curl,-6-len+curl*.42,z*1.03],[-4-curl,-6-len+curl*.42,z*1.02]]
   morph(([x,y,z],key)=>{
    if(key==='Rest')return [x,y,z]
    const t=max(0,min(1,(-y-6)/len))
    if(key==='Point'&&i===0)return [x+12*t*t,y-10*t,z+2*t]
    if(key==='Spread')return [x+8*t*t,y-3*t,z*(1+.34*t)]
    const a=t*2.14
    return [x-14*(1-cos(a))*.82,y+18*t*t*t,z]
   },()=>pipe(path,[rad*.86,rad*1.07,rad,rad*.92,rad*.77,rad*.43],[leather,tint(c,1.08),c,tint(c,.88),leather],8,Z),['Clench','Point','Spread'])
  }
  pipe([[-3,10,8],[-7,6,15],[-10,0,19],[-12,-6,18],[-12,-9,16]],[6.2,6.6,5.7,4.7,3.1],[leather,c,tint(c,1.06),tint(c,.87)],8,X)
 })
 part('body.open')
 sphere(O,w,w*.68,w*.93,c)
 for(let i=-1.5;i<2;i++)pipe([[i*8,3,6],[i*10,6,w*.9],[i*11,15,w+5],[i*10,24,w+4]],[4.4,5,4,2],c)
 pipe([[w-5,-2,-3],[w+5,6,0],[w+6,17,6]],[6,6,3],c)
 if(r===7){sphere([0,44,6],10,13,10,'d177ff/e');for(let i=0;i<4;i++)at([0,44,6],()=>spike(O,[0,23,0],5,'ffdaff/e',4),0,i*90)}
}
// Small mementos sit on the front hip, in the torso batch. They follow
// the original gait and stay clear of both wrist and sheathed item sockets.
function memento(r){
 part('body.torso')
 const x=specs[r][1]*.58
 at([x,97,41],()=>{
  rod([0,8,0],[0,-13,5],3,hide,6)
  ring([0,1,5],6,2.3,gold)
  switch(r){
   case 0: // two ribbons torn from the evacuation banner
    for(const s of ss)pipe([[0,0,4],[s*8,-22,9],[s*10,-44+s*4,14]],[5,8,2],s>0?cloth[0]:ivory,5,Z,.35)
    break
   case 1: // the bakery brick, scored in three courses
    block([0,-15,7],32,26,11,bronze,3)
    for(let i=0;i<3;i++)block([0,-6-i*8,14],27,3,3,honey,1)
    for(let i=0;i<2;i++)block([i?6:-5,-10-i*8,14],3,7,3,honey,1)
    break
   case 2: // route leaf and the tip of a white falcon feather
    leaf([0,0,7],[-8,-36,16],10,jade)
    feather([1,0,10],[13,-29,18],8,ivory)
    break
   case 3: // sealed copy of the contract
    block([0,-13,9],25,32,6,'ffcc87',3)
    rod([-14,0,10],[14,0,10],5,ivory)
    sphere([0,-15,15],8,8,4,'dc2315')
    break
   case 4: // child's crooked arrowhead
    pipe([[-6,0,4],[5,-16,11],[0,-29,15]],[4,4,3],ivory)
    for(const s of ss)spike([s*11,-20,13],[0,-38,16],6,honey)
    break
   case 5: // black and white stones of the unfinished game
    for(const s of ss){
     rod([0,0,5],[s*9,-16-s*5,13],2,'ce2820')
     sphere([s*9,-19-s*5,14],9,10,5,s>0?pearl:dark)
    }
    break
   case 6: // a blue chart scale on gold cord
    brooch([0,-16,9],14,'58d8ff',honey)
    for(let i=-1;i<=1;i++)rod([i*5,-20,14],[i*5,-27,14],1.5,silver,5)
    break
   case 7: // sewn name slips
    for(const s of ss){
     block([s*6,-13-s*4,9],11,26,5,'f1d2fb',2)
     for(let i=0;i<3;i++)block([s*6,i*5-19-s*4,13],6,1.8,2,violet,.4)
    }
    break
  }
 },18)
}

function actor(r,k=0,replaceBow=false,foxMuzzle=null,expanded=false){
 if(k)return infantry(k,r,{study,replaceBow,foxMuzzle,expanded,head,body,arms,crown,ring,sphere,leaf,feather,brooch,spike,horn,tint,specs,scale,pieces})
 if(!k&&r===0){
  clone('body.hair',p=>p.group.startsWith('01')&&p.name.startsWith('Hair'))
  // Short nape and temples fit inside the helmet rim. Full curls stay on
  // the open crowns only. Both variants follow the same head joint.
  part('body.cropped')
  at([0,235,0],()=>{
   shell(71,289,18,[[-42,30,35],[-27,43,47],[0,49,53],[14,49,50]],['46202a/h','673022/h','773422/h'])
   for(let i=-5;i<=5;i++){
    const t=i*.32,x=sin(t),z=-cos(t)
    const p=[[x*44,12,z*45],[x*50,-4,z*50],[x*47+4,-21,z*47],[x*38+6,-35,z*40],[x*31+1,-48+5*sin(i*2),z*36]]
    pipe(p,[6,10,11,8,.28],i%2?'753020/h':'5c271e/h',7,[x,0,z],.66)
   }
  },7)
  part('body.skull')
  at([-4,235,1],()=>portrait(0,0,study),8.5)
  clone('body.torso',p=>/^(Neck|Gambeson)/.test(p.name))
  if(study)legs(r)
  else for(let s of ss)clone('body.shin'+(-s),p=>p.name==='Breeches.'+s)
 }else{body(r,k);head(r,k)}
 if(study)keepsake(r)
 else memento(r)
 arms(r,k)
 outfit(r,0,k)
}
function haft(lo,hi,c=hide,w=7){
 rod([0,lo,0],[0,hi,0],w,c,10,w)
 for(let h of [lo+6,hi-7])rod([0,h-5,0],[0,h+5,0],w+4,gold,10)
}
function axeBlade(s,c,e){
 let rows=[]
 for(let [y,x,w] of [[-69,34,.2],[-59,41,9],[-43,42,20],[-24,40,30],[0,36,39],[24,40,30],[43,42,20],[59,41,9],[69,34,.2]]){
  let a=x-w,b=x+w
  rows.push([[a,1],[a+min(3,w*.4),9],[x+w*.53,8],[b,0],[x+w*.53,-8],[a+min(3,w*.4),-9],[a,-1]].map(([v,z])=>[s*v,y,z]))
 }
 loft(rows,(j,i)=>i===2||i===3?e:c)
}
function weapon(k){
 if(study&&signatures.includes(k)){
  const grip=swordSpace([0,-50,0]),xx=norm(sub(swordSpace(X),swordSpace(O))),yy=norm(sub(swordSpace(Y),swordSpace(O))),zz=cross(xx,yy)
  return signatureWeapon(k,clone,v=>[xx,yy,zz].map(a=>dot(a,sub(v,grip))))
 }
 part('weapon.grip')
 if(k===33){
  const grip=swordSpace([0,-50,0]),xx=norm(sub(swordSpace(X),swordSpace(O))),yy=norm(sub(swordSpace(Y),swordSpace(O))),zz=cross(xx,yy)
  clone('weapon.grip','08',v=>[xx,yy,zz].map(a=>dot(a,sub(v,grip))))
 }else if(k===1||k===35||k===20){
  let crossbow=k===20
  for(let s of ss) {
   let path=[[0,0,0],[8,s*38,0],[9,s*71,0],[-4,s*105,0],[-31,s*133,0],[-62,s*148,0]]
   if(crossbow)path=path.map(([x,y,z])=>[y*.6,14,-x])
   pipe(path,[9,8,7,6,5,3],k===35?'ae5b21':oak,10)
   let end=path.at(-1)
   sphere(end,9,9,9,gold)
   if(!crossbow)brooch(add(end,[0,0,5]),9,jade)
   if(k===35)for(let j=0;j<3;j++)leaf(path[1],add(path[1],[-14-j*14,s*(38-j*9),1]),9,jade)
  }
  haft(-22,22,hide,8)
  if(!crossbow)rod([3,20,2],[3,20,16],2.2,bronze,7)
  if(crossbow){block([0,13,8],19,22,116,oak,5);block([0,15,12],25,26,23,steel,4)}
  part('weapon.string')
  rod(O,[0,1,0],1.15,ivory,6,1.15,0)
  part('weapon.ammo')
  rod([-65,0,0],[94,0,0],2.4,oak)
  spike([89,0,0],[114,0,0],7,silver)
  for(let s of ss)leaf([-38,0,0],[-62,10*s,0],4,jade)
 }else if(k===34){
  haft(-126,128,oak,10)
  block([0,104,0],156,92,84,iron,8)
  for(let s of ss){
   block([s*62,104,0],23,99,91,bronze,5)
   block([s*78,104,0],12,76,71,'ff7930/e',4)
   for(let d of ss)rod([s*41,74,d*44],[-s*41,134,d*44],4,gold)
  }
  brooch([0,104,48],16,'ff6c0a/e')
  return
 }else if(k===19){
  haft(-141,110,hide,10)
  for(let y=-131;y<92;y+=17)rod([0,y,0],[0,y+5,0],11.5,y%2?bronze:gold,10)
  at([0,117,0],()=>{
   lathe([[-79,37],[-73,49],[-56,50],[-50,43],[-43,40],[-39,42],[39,42],[43,40],[50,43],[56,50],[73,49],[79,37]],[steel,iron,smoke,gold,gold,bronze,gold,gold,smoke,iron,steel],10,.5)
   for(let s of ss){
    rod([0,s*79,0],[0,s*81,0],28,k===34?'ff6c0a/e':ice,8)
    for(let j=0;j<6;j++)at([0,s*31,0],()=>block([0,0,41],27,7,5,gold,2),j*60)
   }
  },-14,90)
  brooch([0,117,44],24,k===34?'ffd222':'32bbff',gold)
 }else if(k===39){
  haft(-133,116,'26365a/l',9)
  lathe([[57,10],[70,15],[89,13],[101,25],[113,21],[127,13]],[gold,'355688/a',gold,bronze,silver],8)
  // The long hooked cutting edge follows the card, the two short spurs
  // keep the forked silhouette seen on Frostwing's portrait.
  const blade=[[-7,116,8],[-34,133,20],[-63,134,24],[-93,118,19],[-121,86,11],[-135,52,.1]]
  loft(blade.map(([x,h,w],j)=>{
   const dx=w*j/5,dy=w*(1-j/6)
   return [[x-dx,h+dy,0],[x,h,w*.42],[x+dx,h-dy,0],[x,h,-w*.42]]
  }),(j,i)=>['d8ffff/c','4099d7/c','3478ad/a','b7eeff/c'][i])
  for(let j=0;j<3;j++)spike([-46-23*j,112-j*5,0],[-43-25*j,89-j*9,0],4,'8cdaff/c')
  for(const s of [0,1]){
   const tip=s?155:218
   const section=[[0,87,9],[s*29,110,13],[s*41,130,9],[s*45,149,15],[s*47,tip,.12]]
   loft(section.map(([x,y,w])=>[[x-w,y,0],[x,y,w*.62],[x+w,y,0],[x,y,-w*.62]]),
    (j,i)=>['c4faff/c','358eee/c','79cfff/c','e3faff/a'][i])
   if(s)brooch([0,106,s*23],16,'2ebfff',gold,s>0?0:180)
  }
  return
 }else if([3,37].includes(k)){
  haft(-133,144,k===37?'77382b':hide,10)
  for(let y of [-105,42,58,72])rod([0,y-4,0],[0,y+4,0],13,gold)
  at([0,112,0],()=>{
   // The siege axe has a poll. The orc's stone blade has a bound heel.
   if(k===3){
    axeBlade(1,steel,silver)
    block([-23,0,0],35,46,26,iron,5)
    block([-42,0,0],13,56,32,smoke,4)
   }else{
    const section=[[-64,22,.2],[-42,42,27],[-21,39,36],[6,38,43],[34,39,38],[56,33,32],[61,23,.2]]
    loft(section.map(([y,x,w])=>[[x-w,y,0],[x-w*.87,y,13],[x+w*.5,y,9],[x+w,y,0],[x+w*.5,y,-9],[x-w*.87,y,-13]]),
     (j,i)=>i===2||i===3?steel:j%2?iron:smoke)
    for(const z of ss)pipe([[24,37,z*11],[51,20,z*11],[33,18,z*12],[46,-8,z*11]],[2,4,4,1],fire)
    for(let i=-2;i<=2;i++)rod([0,11*i-3,0],[0,11*i+5,0],21,strap)
   }
   block(O,32,75,26,iron,6)
   for(let y of [-32,32])block([0,y,0],37,10,33,gold,3)
   brooch([0,0,14],19,gold.slice(0,6))
  })
 }else if(k===36){
  haft(-104,42,'51212a/l',9)
  const spine=[[34,19,0],[69,26,0],[89,24,2],[115,30,-2],[130,24,1],[171,27,4],[208,18,6],[235,.3,11]]
  loft(spine.map(([y,w,x])=>[[-w+x,y,0],[-w*.65+x,y,7],[x,y,11],[x+w*.8,y,6],[x+w,y,0],[x+w*.8,y,-6],[x,y,-11],[x-w*.65,y,-7]]),
   (j,i)=>['ffab32/e','ec411a/e','492a37/a','20172a/a','3c2334/a','582637/a','f44c1b/e','ffc547/e'][i])
  for(const s of ss){
   pipe([[0,39,0],[s*32,47,0],[s*54,67,0],[s*60,88,0]],[14,12,8,1],'2e2031/a',7)
   pipe([[s*31,49,0],[s*49,42,0],[s*57,26,0]],[11,8,.3],iron)
   for(let i=0;i<3;i++)spike([19,80+40*i,0],[34-i*3,103+40*i,s*2],7,'38253a/a',5)
   brooch([0,44,s*13],16,'ff5011',gold,s===1?0:180)
  }
  return
 }else if(k===18){
  haft(-118,126,iron,8)
  let arc=[]
  for(let j=0;j<=20;j++){
   let a=(-24+j*8.6)*rad,w=.2+sin(j*PI/20)*23
   arc.push([[w,0],[w*.53,6],[-w*.7,6],[-w,0],[-w*.7,-6],[w*.53,-6]].map(([u,z])=>[10+(83+u)*cos(a),79+(83+u)*sin(a),z]))
  }
  loft(arc,(j,i)=>[0,5].includes(i)?'ff5570/m':'b50932/m')
  rod([0,66,0],[0,137,0],13,bronze)
  for(let y of [62,83,116])rod([0,y-5,0],[0,y+5,0],15,gold)
  for(let s of ss)feather([0,101,0],[s*46,130,0],13,gold)
  brooch([0,129,12],23,'e51428')
 }else if(k===40){
  haft(-119,112,iron)
  at([0,118,0],()=>{
   let c='dd54ff'
   for(let s of ss){
    const arc=s===1?[[0,-32,0],[31,-23,0],[49,-5,0],[52,16,0],[48,28,0]]:[[0,-32,0],[-32,-24,0],[-49,-3,0],[-52,28,0],[-37,54,0],[-10,66,0],[13,65,0],[32,54,0]]
    horn(arc,arc.map((_,i)=>i===arc.length-1?.5:13-7*i/arc.length),gold)
   }
   at([0,12,0],()=>lathe([[-34,.1],[0,27],[13,22],[37,.1]],[c+'/c',tint(c,.72)+'/c',tint(c,1.27)+'/c'],5),20,-19)
   brooch([0,-35,10],16,c)
  })
 }else if(k===17){
  haft(-127,145,oak)
 }else{
  let twin=[2,38].includes(k)
  haft(-35,36)
  let shape=twin?[[31,10,0],[54,15,1],[97,14,5],[122,17,4],[143,10,-6],[162,.2,-25]]:[[34,13,0],[59,17,0],[162,13,0],[192,.1,0]]
  loft(shape.map(([y,w,x])=>[[x-w,y,0],[x,y,6],[x+w,y,0],[x,y,-6]]),(j,i)=>i%2?(k===38?'c1ffff/e':silver):(k===38?'27cfff/c':steel))
  if(k===38)for(let s of ss){
   pipe([[s*9,43,1],[s*14,97,1],[s*13,122,1],[-6+s*9,143,1],[-25,162,0]],1.6,'d5feff/e')
   for(let i=0;i<3;i++)rod([-9,65+i*21,3],[16,75+i*21,3],1.1,'c4faff/e')
   pipe([[0,29,0],[s*20,32,0],[s*28,43,0]],[8,6,3],gold)
  }
  block([0,32,0],twin?49:65,13,19,gold,4)
  brooch([0,32,10],11,k===38?ice:'c64534')
 }
 fittings(k)
}

// Decorative parts use the same shaft space as the hand sockets and string.
function fittings(k){
 part('weapon.grip')
 const ember='ff8117/e',arc='76efff/e'
 const wrap=(a,b,w,c)=>{
  const n=Math.round((b-a)*.68)
  pipe(Array.from({length:n+1},(_,j)=>[w*cos(j*.68),a+(b-a)*j/n,w*sin(j*.68)]),1.35,c,5)
 }
 if(k===33){
  for(const d of [0,180])at(O,()=>{
   for(let j=0;j<3;j++)at([0,86+j*16,7.8],()=>plaque(diamond(3.8-j*.6,7-j),0,2,j===0?gold:'51baff/c',.4))
  },d)
 }else if([0,2,38].includes(k)){
  wrap(-25,24,7,k===38?turq:strap)
  lathe([[-49,3],[-44,10],[-37,12],[-32,9]],[bronze,gold,honey],8)
  const hue=k===38?'00cfff':k===2?'ed551b':'348bff'
  for(const d of [0,180])at(O,()=>{
   brooch([0,-40,10],6,hue)
   if(k===0){
    plaque([[-4,49],[0,41],[4,49],[0,155]],6.6,3,iron,.6)
    leaf([0,51,6.8],[0,135,6.4],1.75,honey)
    for(const s of ss)for(let j=0;j<3;j++)leaf([s*(8+j*6),31,7],[s*(26+j*6),55-j*7,4],5,j%2?honey:gold)
   }else if(k===2){
    pipe([[0,40,6],[0,54,6],[5,97,6],[4,122,6],[-6,143,6],[-24,161,6]],[2,3,2,2,1,.1],bronze)
    for(const s of ss)spike([s*16,32,0],[s*32,18,0],8,steel)
   }else for(let i=0;i<3;i++)leaf([0,42+i*8,7],[6,49+i*8,5],2,arc)
   if(d===180)brooch([0,32,10],11,hue)
  },d)
 }else if(k===1||k===35||k===20){
  wrap(-15,15,8,k===1?strap:bronze)
  for(const s of ss){
   const limb=[ [8,38*s,0],[9,71*s,0],[-4,105*s,0],[-31,133*s,0],[-62,148*s,0] ]
   const path=k===20?limb.map(([x,y])=>[.6*y,14,-x]):limb
   for(let j=0;j<4;j++){
    const a=path[j],b=path[j+1]
    rod(a,mix(a,b,.2),10-j,k===20?steel:j===1?bronze:gold,8)
    rod(mix(a,b,.25),mix(a,b,.31),9-j,honey,8)
   }
   if(k===20){
    block([s*9,25,9],5,7,106,iron,1.5)
    block([s*9,29,7],2,2,93,silver,.6)
    rod([s*33,4,-5],[s*33,23,-5],10,bronze)
    rod([s*33,22,-5],[s*33,26,-5],7,gold)
    rod([s*33,25,-5],[s*33,27,-5],4,steelD,6)
    rod([s*14,12,56],[s*6,12,78],4,steel)
    rod([s*6,12,78],[0,12,78],4,steel)
   }else{
    pipe(path.map(([x,y,z],i)=>[x,y,z+7-i]),1.7,k===35?honey:strap)
    spike([-25,128*s,0],[-25,154*s,0],7,k===35?jade:steel)
    brooch([8,s*40,9],9,k===35?'a6ec28':'36ac9f')
    if(k===35)for(let j=0;j<2;j++)leaf([-18,119*s,0],[j*15-14,s*(155-j*9),-1],7,j?honey:jade)
   }
  }
  if(k===20)block([0,7,-48],24,42,24,hide,7)
 }else if(k===17){
  wrap(-108,101,7,hide)
  lathe([[-145,1],[-128,11],[-122,12],[-116,7]],[steel,gold,bronze])
  lathe([[90,8],[99,13],[112,10],[123,18],[137,15],[147,10]],[gold,iron,turq,gold,steel])
  const section=[[0,1],[.58,.53],[1,0],[.58,-.53],[0,-1],[-.58,-.53],[-1,0],[-.58,.53]]
  loft([[126,9,8],[150,22,11],[164,20,9],[215,.2,.1]].map(([y,w,t])=>section.map(([x,z])=>[x*w,y,z*t])),(j,i)=>[ice,silver,steel,frost,ice,silver,ivory,turq][i])
  for(const s of ss){
   pipe([[0,133,s*9],[0,151,s*11],[0,164,s*9],[0,207,s*1.7]],[3,3,2,.2],honey)
   for(let i=0;i<2;i++)leaf([s*4,114,0],[s*(27+13*i),169-22*i,-2],10,i?gold:turq)
   pipe([[s*11,123,-2],[s*25,137,-2],[s*35,165,-3],[s*37,181,-4]],[6,7,4,.1],silver)
   brooch([0,124,s*16],12,'16e5ea',gold,s===1?0:180)
   pipe([[0,108,0],[s*16,103,-7],[s*24,86,-10],[s*39,81,-8],[s*51,83,-9]],[3,8,7,5,.1],s===1?turq:'54dbea',6,Z,.23)
  }
 }else if(k===19||k===34){
  const forge=k===34,light=forge?ember:arc
  lathe([[-153,6],[-144,15],[-139,14],[-134,10]],[iron,light,gold],8)
  at([0,117,0],()=>{
   for(let i=0;i<10;i++)at(O,()=>{
    block([0,0,41],21,54,7,forge?iron:frost,2)
    if(forge)for(let j=-1;j<=1;j++)block([0,13*j,45],15,6,2,light,1)
    else pipe([[5,24,45],[-6,0,45],[5,4,45],[-5,-24,45]],[.5,3,3,.5],light,6)
    for(const s of ss){
     block([0,64*s,48],15,16,5,forge?bronze:steel,2)
     rod([0,64*s,49],[0,64*s,54],4,forge?gold:iron,6)
    }
   },36*i)
   for(const s of ss)at([0,s*81,0],()=>{
    ring(O,31,4,forge?gold:silver)
    ring(O,25,2,light)
    if(forge){
     for(let i=-1;i<=1;i++)block([i*13,0,2],6,42-abs(i)*9,6,iron,2)
    }else{
     plaque([[-1,22],[12,22],[3,5],[14,5],[-10,-24],[-3,-4],[-14,-4]],4,5,ivory,1)
    }
   },0,0,-s*90)
  },-14,90)
 }else if([3,37].includes(k)){
  wrap(-121,28,10,strap)
  if(k===3)for(const z of ss){
   pipe([[37,167,z*8],[49,146,z*8],[54,112,z*8],[49,78,z*8],[37,57,z*8]],[.5,2,2.5,2,.5],iron)
  }
 }else if(k===36||k===18){
  wrap(-102,54,8,k===36?bronze:'9e2241')
  for(const s of ss){
   const p=Array.from({length:19},(_,i)=>{
    const a=(-16+8.6*i)*rad
    return [10+84*cos(a),79+84*sin(a),s*6.5]
   })
   pipe(p,p.map((_,i)=>.25+sin(PI*i/18)*2.4),k===36?ember:'ff979a/e')
   if(k===36)for(let j=0;j<4;j++)leaf(p[6+j*2],add(p[6+j*2],[20-6*j,27+j*3,0]),7,j%2?fire:ember)
   spike([s*6,80,0],[s*26,58,0],8,k===36?gold:iron)
  }
  if(k===18)ring([0,-125,0],12,3,gold)
 }else if(k===40){
  const c='d477fa/c'
  wrap(-106,69,7,violet)
  for(const s of ss){
   for(let j=0;j<3;j++)leaf([0,55+j*8,0],[s*(16+j*8),78+j*5,0],6,j%2?gold:c)
   at([s*37,158,0],()=>lathe([[-15,.1],[0,9],[10,.1]],c,5),0,23)
  }
  at([0,130,0],()=>scale(1,.43,1,()=>ring(O,44,2,honey)),0,29,57)
  brooch([0,-119,4],12,c.slice(0,6))

 }
}

function special(k,design=k){
 if(k===82)return drake(design,{sphere,spike,leaf,scale,tint})
 if(study&&k===32)return catapult()
 part('body.torso')
 if(k===32){
  block([0,82,0],171,24,245,hide,8)
  for(let s of ss){
   block([s*72,81,0],18,37,267,strap,4)
   for(let d of ss){
    rod([s*60,84,d*85],[s*51,161,0],12,oak,8)
    let p=[s*88.5,52,d*89.5]
    part('body.wheel'+d+'_'+(-s))
    at(p,()=>{
     ring(O,43,9,steel);ring(O,39,8,oak)
     for(let j=0;j<4;j++)at(O,()=>block(O,8,84,15,strap,2),0,45*j)
     rod([0,0,-18],[0,0,18],16,gold)
     rod([0,0,-22],[0,0,22],10,iron,6)
     for(let j=0;j<8;j++)at(O,()=>rod([0,38,-10],[0,38,10],4,gold,6),0,45*j)
    },90)
    part('body.torso')
   }
  }
  for(const s of ss)for(const d of ss){
   const a=[s*60,84,d*85],b=[s*51,161,0]
   for(const t of [.09,.69,.86])rod(mix(a,b,t),mix(a,b,t+.09),15,iron,8)
  }
  for(let i=-5;i<=5;i++)rod([i*5-2,155,0],[i*5+2,155,0],23,'ac753e',10)
  rod([-80,155,0],[80,155,0],13,steel)
  for(const s of ss){
   for(const d of ss)block([s*72,82,d*120],24,44,15,iron,3)
   rod([s*54,155,0],[s*66,155,0],21,bronze)
   rod([s*69,155,0],[s*83,155,0],16,gold,8)
   rod([s*37,99,-58],[s*37,99,45],6,iron)
  }
  part('body.arm')
  rod([0,125,60],[0,225.5,-107.5],15,oak)
  for(const j of [0,1,2,8,9])rod([0,125+10*j,60-16.7*j],[0,129+10*j,53-16.7*j],18,j<3?strap:gold)
  at([0,225.5,-107.5],()=>lathe([[-12,23],[0,40],[9,43],[14,44]],[hide,strap,gold]))
  part('body.stone')
  const rock=[0,264.5,-107.5]
  sphere(rock,36,36,36,iron)
  for(const d of [0,90])at(rock,()=>ring(O,36,3,'ba874a'),d)
  at(rock,()=>ring(O,36,3,'ba874a'),0,0,90)
 }else if(k===50){
  const brass='b76a37/m',charcoal='302e3a/m'
  lathe([[55,45],[85,67],[165,88],[200,76],[216,53]],[charcoal,iron,brass,charcoal],10)
  for(const y of [83,166,194])lathe([[y,77],[y+7,81],[y+12,77]],brass,10)
  block([0,129,72],93,93,43,brass,11)
  block([0,129,93],76,72,18,'148afd/e',5)
  for(let j=-1;j<=1;j++){
   block([j*22,129,103],5,74,5,iron,1)
   block([0,129+j*23,104],78,4,6,iron,1)
  }
  for(const s of ss){
   pipe([[s*47,91,45],[s*74,103,57],[s*76,137,68],[s*65,164,63],[s*38,184,60]],[10,10,9,11,8],charcoal)
   for(let j=0;j<3;j++)rod([s*71,108+j*16,63],[s*73,114+j*16,63],12,brass)
  }
  part('body.skull')
  at([0,224,28],()=>{
   block(O,72,54,66,charcoal,10)
   block([0,14,21],76,23,46,brass,6)
   block([0,1,35],52,9,8,ice,2)
   for(let j=-2;j<=2;j++)block([j*9,-14,33],5,16,5,brass,1)
  })
  for(let s of ss){
   part('body.piston'+s)
   rod([s*49,122,-42],[s*71,261,-59],16,bronze)
   rod([s*69,246,-57],[s*72,267,-60],21,iron)
   for(let j=0;j<3;j++)rod([s*(63+j*2),211+j*11,-53-j],[s*(64+j*2),217+j*11,-54-j],18,steel)
   rod([s*72,265,-60],[s*72,270,-60],14,'ff7c22/e')
   part('body.hand'+s)
   const hub=[-s*97,178,6]
   at(hub,()=>{
    rod([0,0,-45],[0,0,45],48,brass,12)
    ring([0,0,46],33,6,charcoal)
    for(let i=0;i<8;i++)at(O,()=>{
     block([0,19,46],6,27,5,iron,1)
     rod([0,39,43],[0,39,50],3.5,gold,6)
    },0,45*i)
    rod([0,0,44],[0,0,52],14,brass,8)
   },-s*32)
   rod([-s*91,162,10],[-s*124,76,41],24,charcoal,10,32)
   rod([-s*111,119,25],[-s*121,82,39],32,brass,10,37)
   rod([-s*118,91,35],[-s*121,84,39],38,iron)
   for(let i=-1;i<=1;i++)pipe([[-s*122+i*19,83,58],[-s*123+i*19,60,72],[-s*122+i*19,40,60],[-s*117+i*17,37,47]],[10,11,9,4],[iron,brass,iron],7)
   part('body.shin'+s)
   rod([-s*52,89,0],[-s*56,21,0],23,iron)
   block([-s*54,63,16],52,39,37,brass,8)
   rod([-s*72,96,-13],[-s*72,29,-1],7,steel)
   rod([-s*72,63,-7],[-s*72,28,-1],10,charcoal)
   rod([-s*76,67,12],[-s*85,67,12],13,iron)
   part('body.leg'+s)
   block([-s*55,23,14],74,42,83,brass,8)
   block([-s*55,11,19],80,17,93,charcoal,7)
   for(let j=-1;j<=1;j++)block([-s*55+20*j,22,49],16,19,28,iron,4)
  }
 }else if(k===61){
  for(let i=1;i<=3;i++){
   let p=[[0,194,14],[-79,100,6],[76,109,-10]][i-1]
   part('body.torso')
   sphere(p,24,29,24,'301a37')
   for(let s of ss){
    part('body.torso')
    spike(add(p,[s*13,16,2]),add(p,[s*28,48,0]),11,'4f2130')
    sphere(add(p,[s*9,4,20]),6,4,4,'ff2613/e')
    spike(add(p,[s*7,-6,20]),add(p,[s*5,-18,21]),3,ivory)
    part('body.wing'+(-s*i))
    at(p,()=>{
     const top=[[16,4,2],[38,36,0],[60,44,-4],[79,39,-8],[98,18,-9]]
     const tip=[[18,-19,1],[39,-34,-6],[56,-23,-12],[77,-8,-11],[98,18,-9]]
     const mirror=([x,y,z])=>[s*x,y,z]
     for(let j=0;j<4;j++){
      const a=top[j],b=top[j+1],v=tip[j],w=tip[j+1]
      const lower=add(mix(v,w,.5),[0,13,-3])
      loft([[a,mix(a,b,.5),b],[v,lower,w]].map(row=>row.map(mirror)),j%2?'721634':'9e2343',false,false)
      pipe([a,v].map(mirror),[3,1.5],'28172f')
      pipe([v,lower,w].map(mirror),1.6,'33192e')
     }
     pipe(top.map(mirror),[5,5,4,3,.3],'231329')
     spike(mirror(top[1]),mirror([41,47,2]),4,ivory)
    })
   }
  }
 }else if(k===88){
  sphere([0,151,0],51,56,40,'138e87')
  part('body.skull')
  sphere([0,205,0],68,68,58,'41c3a5')
  sphere([0,199,23],56,45,41,'123b45')
  for(let s of ss){
   at([s*20,203,61],()=>sphere(O,13,5,5,'adfff3/e'),0,s*19)
   pipe([[0,274,41],[s*25,248,54],[s*48,221,50],[s*54,186,37],[s*42,157,40]],[3,7,8,9,2],'76f7cf')
   for(let j=0;j<3;j++)feather([s*(42+j*7),217-j*13,8],[s*(83+j*5),229-j*24,-49],14,'24d6b7')
  }
  brooch([0,236,58],10,'80ffdc',turq)
  part('body.tail')
  pipe([[0,152,0],[-22,105,-11],[-41,76,-71],[-44,66,-123],[-29,98,-153]],[44,38,25,13,.5],'21b8a0')
  part('body.wisps')
  for(let j=0;j<9;j++)at([sin(j*.698)*65,44+sin(j*2)*15,cos(j*.698)*65],()=>lathe([[-14,.1],[1,10],[15,.1]],'70ffde/e',5))
 }else{
  let bird=k===7,horse=k===6,c=horse?'f1e9e0':bird?'bc7439':'3d639c'
  sphere([0,119,-13],59,64,104,c,12)
  if(horse)for(const s of ss)at([s*56,116,-38],()=>{
   plaque([[-63,44],[64,42],[61,-24],[0,-53],[-55,-26]],5,9,gold,3)
   plaque([[-59,40],[60,38],[57,-21],[0,-47],[-52,-23]],7,7,'174a9c',2)
   lion([0,1,9],1.63)
  },s*90)
  for(let s of ss)for(let i of ss){
   part('body.hoof'+i+'_'+s)
   let a=[-s*31,107,i*63],b=[-s*39,60,i*68-13],p=[-s*39,21,i*74+2]
   rod(a,b,23,c,9,16);rod(b,p,13,c)
   if(bird&&i<0){
    sphere(p,22,20,25,c)
    for(let j=-1;j<=1;j++)sphere(add(p,[j*12,-7,16]),9,11,16,'d89451')
    continue
   }
   block(p,34,36,41,horse?iron:bird?gold:'355689/m',7)
   if(horse)rod(add(p,[0,12,0]),add(p,[0,21,0]),19,steel)
   if(!horse)rod(add(p,[0,12,0]),add(p,[0,24,0]),19,bird?bronze:ice)
   if(!horse)for(let j=-1;j<=1;j++)spike(add(p,[j*10,0,10]),add(p,[j*15,-14,38]),8,bird?iron:'d3e8ff')
  }
  part('body.tail')
  pipe([[0,152,-83],[0,125,-134],[0,69,-158],[0,46,-203],[0,70,-241]],[26,25,23,14,1],horse?'eee1d3':c)
  if(bird)for(let j=-1;j<=1;j++)feather([0,62,-216],[j*12,93,-259],8,hide)
  part('body.skull')
  for(const s of ss){
   if(horse){
    ring([s*38,177,157],10,3,gold,s*70)
    for(let j=0;j<3;j++)leaf([s*16,250-17*j,86],[s*10,265-23*j,22],13,j?hide:strap,X)
   }else for(let j=0;j<4;j++){
    feather([s*(17+5*j),235-4*j,113],[s*(38+10*j),264-8*j,61-9*j],11,bird?(j%2?honey:ivory):ice)
    leaf([s*(7+8*j),184,137],[s*(9+10*j),139+j*4,102],13,bird?ivory:ice)
   }
  }
  rod([0,125,66],[0,207,101],42,bird?ivory:c,10,32)
  sphere([0,210,105],46,51,54,bird?ivory:c)
  for(let s of ss){
   sphere([s*29,220,143],9,9,9,dark)
   sphere([s*30,221,148],5,5,5,bird?gold:ice)
   if(!horse){leaf([s*21,218,154],[s*41,229,143],5,bird?gold:ice);sphere([s*28,221,154],1.7,4,1.7,dark)}
   if(horse)spike([s*25,242,102],[s*36,281,72],15,c)
   if(!horse)for(let j=0;j<4;j++)feather([s*32,212-j*12,97],[s*60,221-j*11,37],15,bird?ivory:frost)
  }
  if(bird)pipe([[0,201,130],[0,197,163],[0,183,185],[0,168,185]],[23,19,11,1],gold)
  else if(horse)lathe([[162,19,28,0,144],[169,33,42,0,147],[179,38,47,0,146],[196,36,46,0,143],[211,29,37,0,133]],[hide,'e5bfaa','f5dccc',c],14)
  if(!horse){
   for(let s of ss){
    pipe([[s*11,227,146],[s*27,232,151],[s*42,243,119]],[5,9,5],bird?'ce802a':'1562ac')
    for(let j=0;j<4;j++)feather([s*14,192-j*12,104],[s*46,163-j*12,88],19,bird?'fff0d8':'449efe')
   }
  }else{
   for(let s of ss){
    pipe([[s*29,238,115],[s*43,217,122],[s*36,180,174]],[5,4,6],hide)
    sphere([s*31,191,172],6,4,7,iron)
    pipe([[s*35,177,153],[s*43,154,61],[s*48,203,24]],3,strap)
    for(let j=0;j<4;j++)feather([s*14,246-j*21,91],[s*31,220-j*20,33],16,hide)
   }
   rod([-34,189,181],[34,189,181],6,hide)
   brooch([0,222,155],10,ice)
  }
  if(horse){
   part('body.carry')
   rod([63,141,39],[63,349,39],5,oak)
   spike([63,348,39],[63,373,39],9,gold)
   at([63,0,39],()=>{
    for(let j=0;j<8;j++){
     let q=i=>[7*sin(i),i*2,-i*17]
     const rows=[268,272,336,340].map(y=>[add(q(j),[0,y,0]),add(q(j+1),[0,y,0]),add(q(j+1),[-3,y,0]),add(q(j),[-3,y,0])])
     loft(rows,[gold,'186bb2',gold])
    }
    lion([-11,305,-68],1.67,-90)
   },17)
   block([0,169,-15],105,35,99,'1641b8',9)
   sphere([0,214,-17],47,51,37,steel)
   at([0,273,-13],()=>{
    lathe([[-39,18,25,0,8],[-31,32,35,0,4],[-12,42,43],[8,44,43],[29,36,38],[41,18,21],[44,4,5]],[steelD,steel,iron,steelD,steel,silver],12)
    for(const s of ss){
     const brow=[[0,8,53],[s*24,14,43],[s*45,12,16],[s*42,10,-19],[s*22,9,-37]]
     pipe(brow,[6,5,5,4,3],gold)
     pipe(brow.map(v=>add(v,[0,5,0])),[5,6,4,3,2],silver)
     pipe([[0,0,51],[s*22,4,42],[s*38,3,23]],[7,9,8],'110f23')
     pipe([[s*6,0,57],[s*20,4,49],[s*29,5,42]],[1,2,1],ice)
     loft([[[0,-4,56],[s*29,-1,40],[s*43,-5,18],[s*37,-26,15],[0,-39,39]],[[0,-3,41],[s*24,-1,32],[s*34,-5,15],[s*32,-24,11],[0,-33,27]]],steel)
     for(let j=0;j<4;j++)rod([s*(6+6*j),-10,55-j*3.4],[s*(6+5*j),-28+j*2,47-j*2.5],2,iron)
     for(let j=0;j<3;j++)feather([s*39,3-j*5,3],[s*(44+j*3),35-j*15,-37],9,j===0?gold:silver)
    }
    brooch([0,15,55],8,'208aff',gold)
    rod([0,38,-6],[0,51,-6],10,gold)
    for(let j=0;j<4;j++)pipe([[0,50,-5],[0,68-j*3,-22],[0,63-j*4,-56],[0,46-j*5,-79],[0,22-j*8,-101]],[5,10,12,10,.5],j%2?'1745b7':'2782f4')
   },-10,0,-10)
   for(let s of ss){
    rod([s*38,231,-23],[s*63,194,6],17,iron)
    rod([s*63,194,6],[s*63,209,39],16,steel)
    sphere([s*63,209,39],17,18,18,iron)
    sphere([s*42,230,-21],24,19,25,gold)
    rod([s*34,185,-6],[s*59,136,21],19,iron)
    block([s*59,125,28],32,26,39,steel,5)
    pipe([[s*62,175,8],[s*76,139,4],[s*76,112,7],[s*76,111,47],[s*76,139,42],[s*62,175,8]],4,bronze)
   }
   brooch([0,221,21],13,'127fea')
   part('body.grip')
   rod([-63,165,-73],[-63,266,184],7,oak)
   rod([-63,252,148],[-63,260,169],12,gold)
   spike([-63,261,171],[-63,287,236],15,silver)
  }else for(let s of ss){
   part('body.wing'+(-s))
   for(let j=0;j<8;j++){
    let a=[s*42,152,36-11*j],b=[s*(152-j*6),267-j*18,-43-j*14]
    feather(a,b,21,bird?(j%2?ivory:'e8b787'):(j%2?ice:'418efb'),Y)
   }
   for(let j=0;j<6;j++){
    let a=[s*(41+j*6),164+j*7,29-10*j],b=[s*(112-j*5),231-j*17,-24-j*13]
    feather(a,b,14,bird?(j%2?gold:'b86b32'):(j%2?frost:'1753ac'),Y)
   }
   pipe([[s*29,149,44],[s*87,224,19],[s*154,267,-48]],[21,14,2],bird?gold:frost)
  }
 }
}


// The soles, head and weapon sockets stay in model space. Raise the belt,
// give the upper leg the extra length and taper into the ribs. Apply the
// same landmarks to the body and each interchangeable armor piece.
function proportions(parts,r,hero){
 const lift=hipLift[r]
 const ramp=(y,a,b)=>min(1,max(0,(y-a)/(b-a)))
 for(const part of parts){
  const joint=part.name.split('.')[1]
  // Hero and study legs already use the final rig height.
  if((study||hero)&&joint.startsWith('shin'))continue
  if(!joint||!(/^(torso|shin-?1|skirt|tail)$/.test(joint)))continue
  const moved=new Map()
  const adjust=p=>{
   if(!moved.has(p)){
    const [x,y,z]=p
    let rise=lift*ramp(y,24,84)*(1-ramp(y,104,166))
    if(joint==='skirt')rise=lift*ramp(y,24,60)
    if(joint==='tail')rise=lift*(1-ramp(y,88,156))
    if(part.name.startsWith('2'))rise=0 // Keep pauldrons seated on their sockets.
    moved.set(p,[x,y+rise,z])
   }
   return moved.get(p)
  }
  for(const f of part.faces){
   const [a,b,c]=f.vs=f.vs.map(adjust)
   f.n=norm(cross(sub(b,a),sub(c,a)))
  }
 }
}

// Two wind poses per flexible piece. Zero travel at the socket, more at
// the tip. The common offset trails behind the runner, the sign alternates.
function windShape(id,r,k){
 const ramp=(d,l=0,h=1)=>min(1,max(0,(d-l)/(h-l)))
 const shift=(p,w,x,y,z)=>w>0?add(p,[x*w,y*w,z*w]):p
 const joint=id.split('.')[1]
 if(k===6&&joint==='loop')return (p,s)=>{
  const t=ramp(p[2],57,175)
  return shift(p,sin(PI*t),14*s,31*s,8)
 }
 if(k===31&&joint==='grip')return (p,s)=>shift(p,ramp(p[0],8,162),-4,8*s,-14+17*s)
 if(k===76&&id==='body.skull')return (p,s)=>shift(p,ramp(-p[2],50,156),18*s,14+11*s,-4)
 if(joint==='tail'){
  if(r===5)return (p,s)=>shift(p,ramp(Math.hypot(p[0],p[1]-92,p[2]+27),24,145),29*s,10+12*s,-23+4*s)
  return (p,s)=>shift(p,ramp(-p[2],k===88?17:102,k===88?145:230),s*26,6+s*12,-4)
 }
 if(k===32&&joint==='arm')return (p,s)=>shift(p,ramp(p[2],27,65),0,s*5,0)
 if(k===50&&joint.startsWith('piston'))return (p,s)=>shift(p,ramp(p[1],215,260),0,Math.sign(p[0])*s*13,-s*Math.sign(p[0])*2)
 if(k===6&&joint==='carry')return (p,s)=>shift(p,ramp(-p[2],48,115)*ramp(p[1],248,287),s*19,5+s*8,-10)
 if(k===6&&joint==='skull')return (p,s)=>shift(p,ramp(84-p[2],13,52)*ramp(p[1],142,198),s*9,s*4,-10)
 if(joint.startsWith('wing')){
  const bat=k===61,side=+joint.slice(4),x=bat?[0,-79,76][abs(side)-1]:0
  return (p,s)=>shift(p,ramp(abs(p[0]-x),bat?28:58,bat?84:151),0,s*(bat?9:15),bat?-6:-13+s*4)
 }
 if(joint==='wisps')return (p,s)=>shift(p,ramp(Math.hypot(p[0],p[2]),15,60),s*8,s*Math.sign(p[0])*9,-8)
 if(r===undefined)return null
 const [span,,height]=specs[r]
 if(joint==='skull'&&id[0]==='0'&&[5,8,55,84,87].includes(k))return (p,s)=>shift(p,ramp(-p[2],45,105),10*s,5+7*s,-8)
 if(id==='body.skull'){
  if(study&&r===5)return (p,s)=>{
   const ear=ramp(p[1]-height,49,93),lock=ramp(-p[2],44,115)*ramp(height-p[1],5,90)
   return add(p,[s*(ear*4+lock*17),(-3+s*2)*ear+lock*(7+s*5),(-11+s*4)*ear-12*lock])
  }
  if(r===1||[8,30].includes(k))return (p,s)=>shift(p,ramp(height-p[1],36,98)*ramp(p[2],26,46),10*s,5+5*s*Math.sign(p[0]),-5+3*s)
  if(r===2&&!k||k===31||k===58)return (p,s)=>shift(p,ramp(height-p[1],24,93)*ramp(abs(p[0]),23,37),11*s,3+4*s,-10)
  if(r===4)return (p,s)=>shift(p,ramp(-p[2],k===66?27:52,k===66?68:132),s*16,13+s*8,-10)
  if(r===5)return (p,s)=>shift(p,ramp(p[1]-height,49,93),s*4,-3+s*2,-11+s*4)
  if(r===6)return (p,s)=>shift(p,ramp(-p[2],50,94)*ramp(abs(p[0]),25,48),s*3,s*5,-4)
 }
 if(id[0]==='2'&&joint==='torso')return (p,s)=>{
  const side=Math.sign(p[0]),lift=[6,4,8,5,8,9,4,7][r]
  return shift(p,ramp(abs(p[0]),span-32,span+34),side*2,2+lift*side*s,8*side*s)
 }
 if(joint==='skirt')return (p,s)=>{
  const hem=p[1]-hipLift[r]
  const soft=r===7||k===8,side=Math.sign(p[0])
  return shift(p,ramp(92-hem,3,soft?60:35),s*(soft?9:4),3+side*s*2,p[2]>0?5+side*s*4:-9+side*s*4)
 }
 if(joint==='cape'){
  if(!k&&(r===3||r===6))return (p,s)=>shift(p,ramp(-p[2],55,133),s*9,5+s*7,-8+s*2)
  if(k===87)return (p,s)=>shift(p,ramp(153-p[1],12,129),16*s,9+8*s,-22)
  if(k===47||r===1&&id[1]!=='0')return (p,s)=>shift(p,ramp(p[1],140,186),s*4,2*s,-4)
  if(r===5&&id[1]==='0'&&!k)return null
  return (p,s)=>{
   if((r===2||k===5)&&p[1]>156)return shift(p,ramp(p[1],156,224),s*6,s*2,-6)
   const loose=[1,.62,.91,1.23,.85,.85,.77,1.14][r]
   return shift(p,ramp(158-p[1],6,116)*loose,12*s,9+6*s*p[0]/100,-20+7*s)
  }
 }
 return null
}

// Pack each joint separately. Material code is an integer carried in UV2 with AO.
const destination='build/sculpts/'
fs.mkdirSync(destination,{recursive:true})
const linear=v=>v<=.04045?v/12.92:((v+.055)/1.055)**2.4
// Parse the same rig ids used for gait, aiming, and hit reactions at runtime.
const table=key=>Object.fromEntries([...fs.readFileSync('src/world/expansion_art.gd','utf8')
 .split('const '+key+' = {')[1].split('}')[0].matchAll(/(\d+):\s*(\d+)/g)].map(m=>[+m[1],+m[2]]))
const variants=table('TROOPS')
const selection=process.argv.find(arg=>arg.startsWith('--only='))?.slice(7).split(',')
function pack(name,build){
 if(selection&&!selection.includes(name))return
 study=studyPacks.includes(name)
 if(process.argv.includes('--study')&&!study)return
 if(process.argv.includes('--expansion')&&name[0]!=='v'&&!['rack','weapons'].includes(name))return
 const source=name[0]==='v'?variants[+name.slice(1)]:+name.slice(1)
 if(process.argv.includes('--sample')&&!['h0','h1','h2','weapons'].includes(name))return
 const chunks=[],meta=[]
 function flush(prefix=''){
  const groups=new Map(),moving=[], planted=[]
  const race=name[0]==='h'?+name.slice(1):role[source]
  if(race!==undefined)proportions(pieces,race,name[0]==='h')
  if(study)tailor(pieces,name,race)
  for(const p of pieces.splice(0)){
   if(field&&p.name==='00.skull')p.name='body.skull'
   if(field&&p.name==='10.torso')p.name='body.torso'
   if(name[0]==='h'&&p.name==='body.skull'){
    p.faces=p.faces.filter(f=>{
     if(!f.vs.some(v=>targets.has(v)))return true
     moving.push(f)
     return false
    })
   }
   if(!p.faces.length)continue
   if(!groups.has(p.name))groups.set(p.name,[])
   groups.get(p.name).push(p)
  }
  if(moving.length)groups.set('body.expression',[{faces:moving}])
  // Articulated pieces in local rest space must not shade one another.
  for(const [id,batch] of groups){
   const {faces,verts,bevelField}=bake(batch,name[0]==='h'&&id[1]==='0'?28:14)
   const arrays=[[],[],[],[],[]], [pos,ns,colors,uv,uv2]=arrays
   for(const f of faces){
    let [hex,kind='s']=f.color.split('/')
    if(study&&(name!=='weapons'||signatures.includes(+prefix.slice(1)))&&(id.startsWith('body.')||id.startsWith('weapon.')||id[1]==='0')){
     if(kind==='m')kind='a'
     else if(kind==='g')kind='p'
     else if(kind==='f')kind='k'
     else if(kind==='s'&&(id==='body.skull'||id==='body.hair'))kind='h'
     else if(kind==='s'&&['body.relaxed','body.open','body.closed'].includes(id))kind='l'
    }
    const m='smgcefiltwbhapk'.indexOf(kind)
    if(!/^[a-f0-9]{6}$/i.test(hex)||m<0)throw Error(id+' bad color '+f.color)
    let rgb=hex.match(/../g).map(a=>parseInt(a,16)/255)
    for(let vi of [0,2,1]){
     let v=verts[f.ids[vi]],occ=v.occ/(v.weight||1),shadow=v.key/max(.8,v.kw)
     uv.push(bevelField(f,0,vi),bevelField(f,1,vi))
     uv2.push(bevelField(f,2,vi),2*m+min(1,occ*.86+shadow*.29))
     let q=m>=4&&m<=6||kind==='k'?1:m>6?max(.52,1-.39*occ-.21*shadow):max(.33,1-.63*occ-.28*shadow)
     pos.push(...v.p);ns.push(...(kind==='k'?norm(add(mul(v.n,.74),mul(f.n,.26))):kind==='f'?norm(add(mul(v.n,.45),mul(f.n,.55))):f.n))
     colors.push(...rgb.map((c,k)=>linear(c*min(1,q+(1-q)*[.01,.015,.15][k]))),drape(name,id,v.p))
    }
   }
   const bend=windShape(id,race,'uv'.includes(name[0])?source:0)
   const keys=id==='body.expression'?channels:id==='body.relaxed'?['Clench','Point','Spread']:bend?['SwayLeft','SwayRight']:[]
   meta.push([(field?'@':'')+id.replace('weapon.',prefix+'.'),pos.length/3,keys])
   for(const [k] of keys.entries()){
    const pts=[],normals=[]
    for(const f of faces){
     const vs=f.vs.map(v=>bend?bend(v,k===0?-1:1):targets.get(v)?.[k]??v)
     const n=norm(cross(sub(vs[1],vs[0]),sub(vs[2],vs[0])))
     for(let j of [0,2,1]){
      pts.push(...vs[j])
      const normal=dot(n,n)>.01?n:f.n
      const skin=bend&&f.color.endsWith('/f')
      const mixNormal=study?.74:.45
      normals.push(...(skin?norm(add(mul(verts[f.ids[j]].n,mixNormal),mul(normal,1-mixNormal))):normal))
     }
    }
    arrays.push(pts,normals)
   }
   // Keep the exact same normals and baked shading as the articulated
   // segments. A stationary shield guard needs just one draw for both legs.
   if(field&&name==='u4'&&/\.(leg|shin|thigh)-?1$/.test(id)){
    if(keys.length)throw Error('The standing mesh must be rigid: '+id)
    planted.push(arrays)
   }
   for(let a of arrays){
    if(!a.every(Number.isFinite))throw Error(name+': '+id+' invalid vertex')
    chunks.push(Buffer.from(Float32Array.from(a).buffer))
   }
  }
  if(planted.length){
   if(planted.length!==6)throw Error('Incomplete standing pose')
   meta.push(['@body.planted',planted.reduce((n,a)=>n+a[0].length/3,0),[]])
   for(const channel of planted[0].keys()){
    chunks.push(Buffer.from(Float32Array.from(planted.flatMap(a=>a[channel])).buffer))
   }
  }
 }
 build(flush)
 if(name==='u4'||name==='u32')atDistance(()=>build(flush))
 fs.writeFileSync(destination+name+'.bin',Buffer.concat([Buffer.from(JSON.stringify(meta)+'\n'),...chunks]))
 console.log(name,meta.length,meta.reduce((s,m)=>s+m[1],0)/3,'triangles')
}
pack('weapons',flush=>{for(let k of [0,1,2,3,17,18,19,20,33,34,35,36,37,38,39,40]){weapon(k);flush('w'+k)}})
for(let r=0;r<8;r++)pack('h'+r,flush=>{
 actor(r);flush()
 for(let n=1;n<6;n++){outfit(r,n);flush()}
})
for(let [id,r] of Object.entries(role))pack('u'+id,flush=>{actor(r,+id);flush()})
for(let k of [6,7,32,50,61,82,88])pack('u'+k,flush=>{special(k);flush()})

expansion({pack,variants,rack:table('WEAPONS'),actor,special,weapon,role,part,
 sphere,spike,ring,brooch,leaf,feather,haft,axeBlade,tint,scale,specs})
