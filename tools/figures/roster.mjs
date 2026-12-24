// +Z faces forward, +X is the wielder's left. Each socket is authored separately.
// All joints use Leon sculpt units. The root node converts them to board scale.
import fs from 'node:fs'
import {portrait} from './portrait.mjs'
import {fileURLToPath} from 'node:url'
import {X,Y,Z,O,add,sub,mul,mix,cross,dot,norm,place,at,bead,pipe,plaque,lathe,slab,loft,block,rod,piece,shell,diamond,pieces,bake,swordSpace} from '../leon_preview/sculpt.mjs'
process.chdir(fileURLToPath(new URL('../../',import.meta.url)))
const {sin,cos,PI,abs,min,max,sqrt}=Math,rad=PI/180,ss=[-1,1]
const base=pieces.splice(0)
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
  plaque(path.map(([x,y])=>[x*1.16,y*1.24]),4,6,mid,.7)
  plaque(path,5,3,dragon?env:halo,.6)
  plaque(path.map(([x,y])=>[x*.89,y*.81]),5.7,2,dragon?'58bbff/i':'ffbeff/i',.6)
  sphere([-.8,1,5.8],8.4,8.2,2,halo)
  sphere([-.8,.1,6.7],6.5,6.9,2,glow)
  sphere([-.8,.5,7.7],dragon?2.6:1.4,5.95,1.42,ink)
  sphere([-.8-3*s,3.5,9.1],2.35,2.05,1.1,'ffffff/i')
  sphere([-.8+3*s,-2.5,9.1],1.46,1.27,.9,'fffdcf/i')
  pipe([[-16,1,7],[-6,5,8],[3,9,8],[11,9,7],[19,13,6]],[.65,2,2.84,2.1,.3],dragon?env:'e456ff/i',8)
  if(!dragon)for(let i=0;i<2;i++)pipe([[6+i*5,-9,5],[4+i*5,-14,4],[3+i*5,-18+i*3,3]],[1.2,.9,.1],i?'991eff/i':'f57bff/i')
 })
}
function hood(r,c,edge){
 // A flared lip around the aperture, backed by a solid cowl.
 let path=[[-47,-39],[-55,-12],[-55,15],[-39,38],[-8,57],[11,55],[41,36],[55,12],[51,-21],[42,-42],[26,-52],[-24,-52]]
 let rim=(factor,z,y=0)=>path.map(([a,b])=>[a*factor,b*factor+y,z])
 loft([rim(.41,-69,3),rim(.83,-58,6),rim(1.13,-26,5),rim(1.17,7,2),rim(1.02,36,0),rim(.93,44),rim(.84,43),rim(.81,28)],(j,i)=>j>5?line[r]:j===5?edge:j===4?tint(c,1.21):tint(c,(i%4)*.06+.82))
}
function head(r,job=0){
 let [,,y]=specs[r]
 part('body.skull')
 at([0,y,0],()=>{
 if(r===7){
  sphere([0,1,14],47,52,37,'100927/i',16)
  for(let s of ss){
   at([s*18,-4,47],()=>scale(.85,.88,1,()=>spiritEye(s,false)),s*22,6*s)
   pipe([[s*7,10,51],[s*19,17,49],[s*30,17,41],[s*35,21,37]],[.25,1.33,.85,.2],'7928a9/i',7)
   for(let i=0;i<3;i++)sphere([s*(13+i*6),-21+(i%2)*5,47-i*3],1.4,1.6,1,'933bdd/i')
  }
  at([0,23,48],()=>{plaque(diamond(4,9),1,2,'b85aff/i');plaque(diamond(1.5,5),2,2,'fce9ff/i')})
  return
 }
 if(r===6){
  lathe([[-52,33,37],[-40,50,51],[-12,57,59],[19,58,54],[35,50,47],[46,33,30],[49,11,12]],['20284e','2b5798','2279cc','379fe4','2662a5','438fea'],12)
  lathe([[-45,13,15,0,42],[-41,28,31,0,49],[-32,41,43,0,50],[-23,41,45,0,50],[-20,33,42,0,50]],['b2b0ce','d6cfda','fff0e0',iron],20)
  lathe([[-23,31,37,0,52],[-19,42,45,0,51],[-10,41,45,0,52],[-2,33,39,0,53],[5,22,23,0,48],[14,16,18,0,43]],['17427e','317ed4','49a8ee','3892ea','2162b0'],18)
  for(let s of ss){
   at([s*31,9,46],()=>{
    scale(1.08,1.16,1,()=>spiritEye(s,true))
    pipe([[-s*19,5,10],[-s*4,11,11],[s*11,15,7],[s*29,21,-4]],[4,8,10,.1],['0b4597','216cd0','49abf5'],9)
    leaf([s*3,17,8],[s*30,37,-13],9,'49caff')
   },s*32)
   at([s*17,-8,92],()=>{sphere(O,6,3,2,'133d77');pipe([[-6,0,0],[-2,4,1],[5,1,0]],[.2,1.6,.2],'86daff')},s*24,s*20)
   for(let j=0;j<3;j++)leaf([s*29,26-j*15,36],[s*56,40-j*16,18],10,j===1?'3785ce':'85deff')
   for(let i=0;i<4;i++){
    let p=[s*(42-i*2),10-i*12,14-i*10]
    leaf(p,[s*(89-i*6),p[1]+13,p[2]-41],17,['52ccff','248fee','1e64ac','23528e'][i])
   }
   for(let j=0;j<4;j++){
    let a=.42+j*.29
    spike([s*40*cos(a),-29,53+42*sin(a)],[s*43*cos(a),-17-(j%2)*5,53+47*sin(a)],5,ivory)
   }
   spike([s*9,-28,91],[s*9,-18,97],4,ivory)
  }
  for(let i=0;i<4;i++)leaf([0,22+i*5,51-i*20],[0,57-i*3,-5-i*20],24,'399bf2',Y)
  for(let s of ss)for(let j=0;j<3;j++){
   let a=[s*(5+j*13),19+j*3,50-j*7]
   leaf(a,[s*(19+j*10),45+j*4,27-j*6],9,j%2?'72ddff':'2689e7')
  }
  return
 }
 if(r===2||r===5)portrait(r)
 else scale(r===4?1.17:r===1?1.09:1,1,1,()=>portrait(r))
 if(r===0&&job){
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
   pipe([[0,-20,60],[s*12,-19,67],[s*24,-22,69],[s*36,-28,64],[s*46,-21,54]],[8,9,9,8,.4],'f16210',9)
   pipe([[s*11,-16,74],[s*23,-19,77],[s*34,-26,71],[s*42,-24,62]],[.2,1.8,1.6,.2],'ffac4a')
   pipe([[s*19,-29,49],[s*21,-45,64],[s*24,-61,62],[s*22,-74,56],[s*23,-87,51]],[19,20,15,14,13],['a92b06','de4709','b33704','e05711'])
   rod([s*23,-67,59],[s*23,-78,56],17,gold,10,15,2)
   for(let j=0;j<3;j++)pipe([[s*(34+j*6),-5,32-j*3],[s*(38+j*5),-16,43-j*5],[s*(44+j*6),-30,45-j*6],[s*(43+j*4),-52+j*3,39-j*6]],[7,10,10,.5],j===1?'ee5911':'b33407')
   spike([s*23,-79,56],[s*19,-105,44],14,'ce450d')
  }
  sphere([0,-17,61],11,7,10,'ffac73/f')
  sphere([-3,-14,70],3.4,1.8,1,'ffdec2/i')
  sphere([0,-48,42],43,34,26,'b33808')
  for(let j=-3;j<=3;j++){
   let x=j*9
   pipe([[x,-24,63],[x*1.23,-32,73],[x*1.18,-46,78],[x*1.05,-57,73]],[7,9,7,2],j%2?'ea530e':'bf3304',7)
  }
 }
 if(r===2)for(let s of ss){
  pipe([[s*15,40,38],[s*31,31,47],[s*42,11,42],[s*44,-17,41],[s*44,-39,49],[s*39,-64,57]],[14,13,11,10,11,7],hair[r])
  pipe([[s*5,34,48],[s*17,32,53],[s*30,26,53],[s*37,15,49],[s*38,-8,50]],[6,10,9,6,.4],['f8edff','fff8ea','e5dbe2','d1bed9'],9)
  pipe([[s*5,36,52],[s*25,31,57],[s*35,22,56]],[1,3,.2],'fffdf2/e')
  for(let j=0;j<5;j++)feather([s*(40+(-1)**j*6),-12-j*10,47+j*2],[s*(40-(-1)**j*7),-33-j*10,48+j*2],10,hair[r])
  rod([s*40,-61,57],[s*40,-68,57],9,gold)
  feather([s*40,-65,57],[s*40,-96,54],11,silver)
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
  pipe([[-28,-28,58],[-18,-32,63],[0,-31,66],[18,-32,63],[28,-28,58]],[.2,1.7,1.55,1.7,.2],'3e221a/i')
  for(let s of ss){
   pipe([[s*24,-35,57],[s*27,-29,61],[s*29,-19,64],[s*28,-10,63]],[7,7,4,.2],ivory)
   ring([s*72,-14,18],10,3.2,gold)
  }
  pipe([[0,29,-4],[-7,52,-20],[-23,63,-36],[-39,61,-57]],[24,21,17,15],dark)
  rod([-15,60,-27],[-26,62,-42],21,gold)
  for(let i=-2;i<=2;i++)pipe([[-29,61,-44],[-44+i*7,71,-63],[-54+i*17,65,-88],[-52+i*18,47,-115],[-45+i*17,34,-133]],[9,14,13,10,3],'39202b')
 }
 if(r===5){
  sphere([0,3,-12],55,55,49,'d4bfdf')
  for(let i=-3;i<=3;i++){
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
   for(let j=0;j<4;j++)feather([s*28,24-j*13,4],[s*(65+j*3),-12-j*13,-12],18,silver)
   for(let i=0;i<3;i++){
    pipe([[s*34,30,13],[s*(43+i*4),11,29-i*11],[s*(45+i*6),-17,34-i*14],[s*(45+i*9),-29,29-i*17],[s*(38+i*14),-53+i*9,40-i*21]],[9,14,13,10,.1],i%2?'dfd2e7':pearl)
   }
   pipe([[s*26,29,48],[s*39,20,44],[s*42,2,45],[s*42,-21,42],[s*35,-42,55]],[12,13,9,7,.3],['fff7fc','f7ecff','e8d6f0','fff4ff'],10)
   for(let i=0;i<3;i++)feather([s*30,44+i*3,10],[s*(42+i*4),56+i*4,14],7,'fff5ff')
   pipe([[s*45,1,44],[s*49,-11,37],[s*55,-24,26],[s*66,-29,6]],[3,9,7,.2],pearl)
   if(s===-1)brooch([-45,22,52],8,ice,gold,-32)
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
function crown(r,n,c,e,k){
 let [,,h]=specs[r]
 part('0'+n+'.skull')
 at([0,h,0],()=>{
  if(r===7||r===2&&!k||[5,55,58,87,84].includes(k)){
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
   for(let s of ss)horn([[s*34,32,6],[s*53,49,-16],[s*65,61,-41],[s*73,74,-66],[s*76,91,-77]],[15,16,12,8,.35],n?e:gold,n?c:bronze)
  }else if(r===1||[4,42,46,31,47,60,78,66].includes(k)||r===0&&[1,3,4].includes(n)){
   lathe([[9,56,56],[13,60,58],[23,60,58],[45,50,46],[59,31,31],[64,8,8]],[bronze,e,smoke,tint(c,1.3),c],14)
   pipe([[0,16,56],[0,39,49],[0,59,28],[0,63,0],[0,56,-32],[0,17,-55]],7,e)
   block([0,17,57],25,21,11,e,5)
   if(k||n)brooch([0,18,63],9,gem[r],e)
   for(let s of ss){
    block([s*49,4,7],16,53,31,c,6)
    if(r===1&&!k||k===46)for(let i=0;i<3;i++)at([s*50,12+i*12,11],()=>{
     pipe([O,[s*16,2,0],[s*(26+i*6),13,0],[s*(34+i*8),23+i*4,0]],[4,8,7,1],ivory,6)
    },s*17)
    if(k&&r!==1)block([s*25,-20,42],23,33,19,c,4)
   }
   if(k===4||k===42)for(let j=-3;j<=3;j++)block([j*5,-21,54],3,27-abs(j)*3,6,iron,1)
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
  if(k){
   if(k===30)for(let j=-3;j<=3;j++)pipe([[j*12,22,19],[j*11,42,15],[j*10,55,-4],[j*10,28,-43]],[8,15,14,7],j%2?'7f2418':'a63215')
   if(k===58)for(let s of ss)for(let j=0;j<3;j++)feather([s*38,26-j*9,35],[s*(68+j*7),67-j*11,1],11,j%2?gold:jade)
   if(k===73)for(let s of ss)feather([s*40,12,32],[s*66,39,19],11,turq)
   if([4,31,46,42,60].includes(k))for(let i=-1;i<=1;i++)pipe([[i*6,60,0],[i*8,77,-9],[i*10,79,-37],[i*12,62,-71]],[5,10,11,1],k===42?ivory:k===60?fire:c)
   if(k===8){lathe([[18,72,65],[25,68,64],[28,46,46],[61,24,25],[86,8,8,12,-7],[89,2,2,23,-12]],[ice,c,c,c,ice]);brooch([0,29,55],14,ice)}
   if(k===47)for(let s of ss){ring([s*18,0,52],14,4,gold);sphere([s*18,0,51],13,13,4,ice)}
   if(k===84)plaque([[-31,0],[-26,-34],[0,-49],[26,-34],[31,0],[0,-13]],50,11,steelD,5)
   return
  }
  if(!n)return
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
 if(r!==7||k===84)for(let s of ss){
  part('body.shin'+(-s))
  rod([s*w*.55,84,0],[s*f,20,1],w*.39+2,line[r],10,19)
  sphere([s*f*.87,51,0],w*.4,21,20,iron)
 }
}
function chest(r,n,c,e,k){
 let [a,w,h,y]=specs[r],d=r===4?51:r===2||r===5?33:42
 part('1'+n+'.torso')
 lathe([[87,w,34],[95,w+1,36],[117,w+3,d],[y,w+11,d],[y+16,w+3,34],[y+20,w-7,31]], [line[r],c,c,tint(c,1.2),line[r]],14)
 for(let i=0;i<3;i++){
  let h0=110+i*13
  shell(-102,102,12,[[h0,w+i*3,d+1+i],[h0+3,w+4+i*3,d+3+i],[h0+14,w+5+i*3,d+4+i]],[line[r],n||r===2||r===4?c:plate[r]],t=>-7*cos(t))
 }
 if(r===4||r===5||r===1||k===30){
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
 if(n)for(let s of ss)for(let j=0;j<1+n%3;j++){
  let p=[s*(13+j*9),116+3*j,d+5-j]
  if(n%2)leaf(p,add(p,[s*(9+n),21,0]),6,e)
  else brooch(p,5,e.slice(0,6),n===2?silver:bronze)
 }
}
function shoulders(r,n,c,e,k){
 let [a,w,h,y]=specs[r]
 part('2'+n+'.torso')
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
   let t=2*j*PI/(9+n),p=[sin(t)*(57+n),20+sin(4*t)*10,42*cos(t)]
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
   if(r===6||r===4||n===2&&r!==5)for(let i=-1;i<=1;i++){
    let x=i*(w*.61)
    sphere([x,17,29],12,13,18,c)
    pipe([[x,19,36],[x,16,48],[x,6,56]],[9,8,.4],r===6?ivory:steel,7)
   }
   if(r===3)for(let side of ss)leaf([side*16,9,25],[side*28,42,22],8,n?e:fire)
   if(r===5)for(let j of [-1,1])pipe([[j*18,38,1],[j*8,33,22],[-j*12,21,33],[-j*20,14,29]],4,n?e:turq)
   if(r===1)for(let j of ss)sphere([j*19,16,45],4,4,4,gold)
   if(r===3)for(let j of ss)pipe([[0,26,33],[j*9,23,37],[j*22,10,38]],3,n?e:fire)
   if(r===1||n===1||n===3)block([0,17,38],w*1.5,15,12,e,5)
   if(r===2||n>=3)brooch([0,37,w-2],8,gem[r],e)
   if(r===4||r===5||n===5)for(let i=0;i<10;i++){
    let t=PI*i/5
    feather([sin(t)*(w-5),51,cos(t)*(w-5)],[sin(t)*(w+6),28,cos(t)*(w+6)],10,n?e:ivory)
   }
   if(n===4)spike([0,19,-20],[0,15,-46],8,e)
  },s*24)
 }
}


function back(r,n,c,e,k){
 part('5'+n+'.cape')
 if(r===5){
  part('5'+n+'.tail')
  for(let j=0;j<(n===5?9:1);j++){
   let d=(j-4)*.4,fan=n===5?d:0
   let p=[[-4,78,-22],[-32,66,-71],[-66+42*fan,66,-109],[-89+64*fan,83+12*fan,-125],[-106+79*fan,114+18*fan,-110],[-107+88*fan,149+17*fan,-89]]
   if(n!==5)for(let i=-2;i<=2;i++){
    let q=p.map(([x,y,z],j)=>[x+sin(.47*j)*i*14,y+i*8,z+i*8])
    pipe(q,[11,26,27,21,16,1],['b396c2','cbafd6',silver,pearl,ivory],8)
   }
   pipe(p,(n===5?[10,18,22,24,18,1]:[16,31,43,44,31,1]),['c3aacf','d3bcdc',pearl,n?e:ivory,pearl],10)
   if(n!==5)for(let v=-2;v<=2;v++)feather([-74+v*9,76,-83],[-103+v*18,121-abs(v)*4,-80],17,pearl)
  }
  part('5'+n+'.cape')
  if(!n){rod([0,72,-29],[0,83,-46],19,turq);return}
 }
 if(n>0&&(r===1||[4,7].includes(r)&&n===1||n===4&&[2,3,7].includes(r))||[47,84].includes(k)){
  at([0,120,-56],()=>{
   block(O,86,79,48,c,9)
   for(let j of ss)block([0,j*29,0],90,8,52,e,3)
   for(let i=0;i<2+n;i++){
    let x=(i-(n+1)*.5)*11
    if(n===2||n===4)spike([x,26,0],[x*1.35,71+i%2*15,-6],10,e)
    else rod([x,29,0],[x,65+7*(i%2),-9],6,e)
   }
   brooch([0,0,-25],16,gem[r],e,180)
  })
 }else if(n&&[2,3,6].includes(r)||n===5&&r===0||n===2&&r===4){
  for(let s of ss){
   pipe([[s*19,124,-23],[s*58,157,-55],[s*96,188,-71],[s*143,189,-83]],[11,9,7,2],e)
   for(let i=0;i<5+n;i++){
    let a=[s*(29+i*8),142+i*5,-54-i*2]
    let b=[s*(74+i*9),51+i*(10+n),-82-i*4]
    leaf(a,b,17,i%2?c:tint(c,1.38))
    pipe([a,b],[3,1],e)
   }
  }
 }else if(n&&[5,7].includes(r)){
  ring([0,152,-63],89+n*4,5,e)
  for(let j=0;j<7+n;j++){
   let t=j*PI*2/(7+n)
   brooch([sin(t)*(89+n*4),152+cos(t)*(89+n*4),-63],10,c.slice(0,6),e,180)
  }
 }else if(k===31||n===1&&r===0||n===3&&[0,4].includes(r)){
  for(let s of ss)at([s*26,90,-58],()=>{
   rod([0,0,0],[0,173,0],4,e)
   spike([0,171,0],[0,192,0],9,gold)
   block([s*27,132,-4],54,78,6,c,2)
   brooch([s*28,132,-8],17,gem[r],e,180)
   for(let i=0;i<3;i++)spike([s*(11+i*16),94,-4],[s*(11+i*16),74,-6],9,c,4)
  },0,-s*14)
 }else{
  clone('5'+n+'.cape','05',([x,y,z])=>[x*(r===2?.86:r===4?1.1:.98),y+(n===4?Math.max(0,125-y)*.34:0),z-(r===4?12:0)+(n-2)*sin(x*.07)*3],v=>v.endsWith('/g')?e:tint(c,v==='11246a'?.63:1))
  if(n)for(let i=0;i<n;i++)brooch([(i-(n-1)/2)*22,83,-110],8,gem[r],e,180)
 }
 if((r===2||k===5)&&(!n||n===2)){
  at([-62,145,-48],()=>{
   lathe([[-43,20],[25,23],[34,24],[38,24]],[hide,strap,gold])
   for(let j=-1;j<=1;j++){
    rod([j*13,21,0],[j*13,84,0],2,oak)
    for(let s of ss)leaf([j*13,61,0],[j*13+s*7,82,0],4,ivory)
   }
  },0,28)
 }
}
const slots=[crown,chest,shoulders,skirt,feet,back]
function outfit(r,n,k=0){
 let color=({4:'53639a',5:'517937',8:'2354b3',30:'aa321c',31:'406ec2',42:'e4dfdb',46:'2354aa',47:'9a5037',55:'43804c',58:'21416a',60:'6e2232',66:'76411f',67:'972227',73:'136d76',76:'694186',78:'487997',84:'403849',87:'176357'})[k]||cloth[r]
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
  slots[slot](r,n,c,e,k)
 }
}
// Limb meshes in rest space. The longitudinal axis of both arm links is +Y,
// and the handle runs down the centre of the closed fingers at local X=Z=0.
function arms(r,k=0){
 let c=[steel,'915540',hide,'c82722','84a523','86503a','498ad6','622c69'][r]
 let w=[23,24,17,22,27,18,24,21][r]
 part('body.upper')
 lathe([[0,.72*w],[8,w],[41,w*.94],[54,.9*w],[60,.71*w]],r===4?skins[r]:line[r])
 sphere([0,9,0],w*1.11,w*1.01,w*1.1,r===4?skins[r]:line[r])
 if(r===4)sphere([0,28,0],w*1.47,37,w*1.38,skins[r])
 part('body.lower')
 lathe([[-6,.69*w],[3,1.13*w],[9,1.18*w],[14,1.12*w],[43,w],[49,w],[53,.9*w],[61,.76*w]], [iron,gold,bronze,r===4||r===2?hide:c,iron,gold,iron],12)
 if(r===0||r===1||r===6||r===3)for(let j=0;j<3;j++){
  let y=14+j*9,t=w*(1.14-.044*j)
  lathe([[y,t],[y+2,t+1],[y+8,t],[y+9,t-2]], [tint(c,1.24),tint(c,1-j*.12),iron],12,.5)
 }
 if(r===2||r===4)for(let i=0;i<8;i++){
  let t=i*PI/4
  sphere([w*1.08*sin(t),23,w*1.08*cos(t)],3,3,3,gold)
 }
 if(r===7)lathe([[0,31],[6,37],[10,36],[19,27],[49,21]], [gold,gold,cloth[r],violet])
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
 part('body.closed')
 sphere(O,w*.85,w*.78,w*.8,tint(c,.78))
 scale(w/22,w/22,w/22,()=>{
  for(let j=0;j<4;j++){
   let x=(j-1.5)*9.8,top=11-abs(j-1.5)*1.8
   pipe([[x,top,-9],[x,top+3,7],[x,top-2,15],[x,-9,16],[x,-17,9],[x,-14,-4]],[5.4,5.7,6,5.8,5.2,3.5],[c,c,tint(c,.95),tint(c,.75),iron],8)
  }
  pipe([[-19,7,0],[-22,2,10],[-17,-3,16],[-13,-8,15]],[8,8,7,4],c,8)
 })
 part('body.open')
 sphere(O,w,w*.68,w*.93,c)
 for(let i=-1.5;i<2;i++)pipe([[i*8,3,6],[i*10,6,w*.9],[i*11,15,w+5],[i*10,24,w+4]],[4.4,5,4,2],c)
 pipe([[w-5,-2,-3],[w+5,6,0],[w+6,17,6]],[6,6,3],c)
 if(r===7){sphere([0,44,6],10,13,10,'d177ff/e');for(let i=0;i<4;i++)at([0,44,6],()=>spike(O,[0,23,0],5,'ffdaff/e',4),0,i*90)}
}
function actor(r,k=0){
 if(!k&&r===0){
  clone('body.skull',p=>p.group.startsWith('01')&&p.name.startsWith('Hair'))
  part('body.skull')
  at([-4,235,1],()=>portrait(0),8.5)
  clone('body.torso',p=>/^(Neck|Gambeson)/.test(p.name))
  for(let s of ss)clone('body.shin'+(-s),p=>p.name==='Breeches.'+s)
 }else{body(r,k);head(r,k)}
 arms(r,k)
 outfit(r,0,k)
 if(k===4||k===42||k===46||k===66){
  part('body.shield')
  let c=k===42?steel:k===66?hide:'2152ac'
  if(k===66){at(O,()=>lathe([[-10,51],[0,62],[8,59]],[iron,strap],14),0,0,90);ring(O,54,5,steel)}
  else{
   plaque([[-45,52],[0,65],[45,52],[42,-9],[25,-41],[0,-62],[-25,-41],[-42,-9]],9,18,steel,5)
   plaque([[-37,45],[0,55],[37,45],[33,-9],[18,-36],[0,-51],[-18,-36],[-33,-9]],12,6,c,3)
  }
  brooch([0,0,16],23,gem[r],gold)
 }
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
  if(crossbow){block([0,13,8],19,22,116,oak,5);block([0,15,12],25,26,23,steel,4)}
  part('weapon.string')
  rod(O,[0,1,0],1.15,ivory,6,1.15,0)
  part('weapon.ammo')
  rod([-65,0,0],[94,0,0],2.4,oak)
  spike([89,0,0],[114,0,0],7,silver)
  for(let s of ss)leaf([-38,0,0],[-62,10*s,0],4,jade)
 }else if(k===34||k===19||k===43){
  haft(-141,110,hide,10)
  for(let y=-131;y<92;y+=17)rod([0,y,0],[0,y+5,0],11.5,y%2?bronze:gold,10)
  at([0,117,0],()=>{
   if(k===43){block(O,80,39,22,iron,7);spike([31,0,0],[61,-14,0],18,steel);return}
   lathe([[-79,37],[-73,49],[-56,50],[-50,43],[-43,40],[-39,42],[39,42],[43,40],[50,43],[56,50],[73,49],[79,37]],[steel,iron,smoke,gold,gold,bronze,gold,gold,smoke,iron,steel],10,.5)
   for(let s of ss){
    rod([0,s*79,0],[0,s*81,0],28,k===34?'ff6c0a/e':ice,8)
    for(let j=0;j<6;j++)at([0,s*31,0],()=>block([0,0,41],27,7,5,gold,2),j*60)
   }
  },-14,90)
  brooch([0,117,44],24,k===34?'ffd222':'32bbff',gold)
 }else if([3,37,39].includes(k)){
  haft(-133,144,k===37?'77382b':hide,10)
  for(let y of [-105,42,58,72])rod([0,y-4,0],[0,y+4,0],13,gold)
  at([0,112,0],()=>{
   axeBlade(1,k===37?iron:steel,silver)
   if(k===37||k===3){
    axeBlade(-1,iron,silver)
    for(let s of ss)at([s*32,0,9],()=>{for(let a of [-1,1])at(O,()=>block(O,9,45,4,jade,1),0,a*40)})
   }else{
    plaque([[-16,-11],[-59,10],[-75,14],[-47,32],[-20,26],[0,13]],8,16,steel,4)
    spike([0,7,0],[0,61,0],17,silver)
   }
   block(O,32,75,26,iron,6)
   for(let y of [-32,32])block([0,y,0],37,10,33,gold,3)
   brooch([0,0,14],19,k===39?ice:gold.slice(0,6))
  })
 }else if(k===36||k===18){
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
 }else if([8,40,42,44].includes(k)){
  haft(-119,112,k===40?iron:oak)
  at([0,118,0],()=>{
   let c=k===40?'dd54ff':k===44?'49ffd8':'5fdaff'
   for(let s of ss){
    let arc=[[0,-32,0],[s*31,-20,0],[s*47,4,0],[s*45,35,0],[s*29,54,0]]
    if(k===40)arc=s===1?[[0,-32,0],[31,-23,0],[49,-5,0],[52,16,0],[48,28,0]]:[[0,-32,0],[-32,-24,0],[-49,-3,0],[-52,28,0],[-37,54,0],[-10,66,0],[13,65,0],[32,54,0]]
    horn(arc,arc.map((_,i)=>i===arc.length-1?.5:13-7*i/arc.length),k===42?steel:gold)
   }
   at([0,12,0],()=>lathe([[-34,.1],[0,27],[13,22],[37,.1]],[c+'/c',tint(c,.72)+'/c',tint(c,1.27)+'/c'],5),20,-19)
   brooch([0,-35,10],16,c)
  })
 }else if(k===17||k===45){
  haft(-127,145,oak)
  spike([0,139,0],[0,202,0],18,silver)
  for(let s of ss)feather([0,119,0],[s*24,159,0],7,steel)
 }else if(k===41){
  block(O,32,40,32,iron,6)
  for(let j=-1;j<=1;j++)spike([j*11,4,12],[j*15,19,31],6,steel)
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
}


function special(k){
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
    },90)
    part('body.torso')
   }
  }
  rod([-80,155,0],[80,155,0],13,steel)
  part('body.arm')
  rod([0,125,60],[0,225.5,-107.5],15,oak)
  at([0,225.5,-107.5],()=>lathe([[-12,23],[0,40],[9,43],[14,44]],[hide,strap,gold]))
  part('body.stone')
  sphere([0,264.5,-107.5],36,36,36,smoke)
 }else if(k===50){
  lathe([[57,51],[84,77],[163,93],[200,65],[210,38]],[iron,bronze,'b45629/m',gold],10)
  for(let y of [91,153,179])lathe([[y,86],[y+7,89],[y+12,85]],gold,10)
  ring([0,120,89],32,7,gold)
  sphere([0,120,88],28,28,9,'ff5b14/e')
  part('body.skull')
  at([0,222,14],()=>{
   block(O,104,75,97,iron,16)
   block([0,10,47],92,32,19,bronze,7)
   for(let s of ss)block([s*23,9,60],23,12,6,'ffdf39/e',2)
   for(let i=-2;i<=2;i++)block([i*13,-21,48],7,18,6,steel,2)
   lathe([[21,63],[32,61],[52,38],[57,22]],[gold,bronze,gold])
  })
  for(let s of ss){
   part('body.piston'+s)
   rod([s*49,122,-42],[s*71,261,-59],16,bronze)
   rod([s*69,246,-57],[s*72,267,-60],21,iron)
   part('body.hand'+s)
   sphere([-s*94,171,0],43,43,48,gold)
   rod([-s*91,162,10],[-s*116,93,41],34,iron,10,39)
   for(let i=-1;i<=1;i++)block([-s*116+i*23,79,60],24,50,45,bronze,8)
   part('body.shin'+s);rod([-s*52,89,0],[-s*56,21,0],24,iron)
   part('body.leg'+s);block([-s*55,23,14],85,46,83,bronze,10);block([-s*55,11,19],90,21,93,iron,7)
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
    at(p,()=>{for(let j=0;j<3;j++){
     let a=[s*(20+j*22),10+j*11,0],b=[s*(46+j*20),20+j*10,0]
     feather(a,[s*(46+j*22),-24+j*10,-16],20,'921436')
     rod(a,b,4,'341638')
    }})
   }
  }
 }else if(k===88){
  sphere([0,151,0],51,56,40,'138e87')
  part('body.skull')
  sphere([0,205,0],68,68,58,'41c3a5')
  sphere([0,199,23],56,45,41,'123b45')
  for(let s of ss)sphere([s*20,203,61],11,6,4,'adfff3/e')
  part('body.tail')
  pipe([[0,152,0],[-22,105,-11],[-41,76,-71],[-44,66,-123],[-29,98,-153]],[44,38,25,13,.5],'21b8a0')
  part('body.wisps')
  for(let j=0;j<9;j++)at([sin(j*.698)*65,44+sin(j*2)*15,cos(j*.698)*65],()=>lathe([[-14,.1],[1,10],[15,.1]],'70ffde/e',5))
 }else{
  let bird=k===7,horse=k===6,c=horse?'e4cab2':bird?'d27b32':'297bdb'
  sphere([0,119,-13],59,64,104,c,12)
  for(let s of ss)for(let i of ss){
   part('body.hoof'+i+'_'+s)
   let a=[-s*31,107,i*63],b=[-s*39,60,i*68-13],p=[-s*39,21,i*74+2]
   rod(a,b,23,c,9,16);rod(b,p,13,c)
   block(p,34,36,41,horse?iron:gold,7)
   if(!horse)for(let j=-1;j<=1;j++)spike(add(p,[j*10,0,10]),add(p,[j*15,-14,38]),8,ivory)
  }
  part('body.tail')
  pipe([[0,152,-83],[0,125,-134],[0,69,-158],[0,46,-203],[0,70,-241]],[26,25,23,14,1],horse?hide:c)
  part('body.skull')
  rod([0,125,66],[0,207,101],42,bird?ivory:c,10,32)
  sphere([0,210,105],46,51,54,bird?ivory:c)
  for(let s of ss){
   sphere([s*29,220,143],9,9,9,dark)
   sphere([s*30,221,148],5,5,5,bird?gold:ice)
   spike([s*25,242,102],[s*36,281,72],15,horse?c:gold)
   if(!horse)for(let j=0;j<4;j++)feather([s*32,212-j*12,97],[s*60,221-j*11,37],15,bird?ivory:frost)
  }
  if(bird)pipe([[0,201,130],[0,197,163],[0,183,185],[0,168,185]],[23,19,11,1],gold)
  else slab([[163,27,35,12,0,139],[177,38,48,11,0,143],[196,38,46,9,0,144],[205,28,38,8,0,133]],[horse?hide:silver,c,c])
  if(!horse){
   for(let s of ss){
    pipe([[s*11,227,146],[s*27,232,151],[s*42,243,119]],[5,9,5],bird?'ce802a':'1562ac')
    if(!bird)for(let i=0;i<5;i++)spike([s*34,177,138+10*i],[s*35,165,140+10*i],5,ivory)
    for(let j=0;j<4;j++)feather([s*14,192-j*12,104],[s*46,163-j*12,88],19,bird?'fff0d8':'449efe')
   }
   if(!bird)for(let j=0;j<6;j++)spike([0,248-j*16,89-j*9],[0,269-j*16,49-j*9],14,ice)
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
   block([0,169,-15],105,35,99,'1641b8',9)
   sphere([0,214,-17],47,51,37,steel)
   sphere([0,274,-15],42,44,42,steel)
   block([0,272,25],62,15,12,dark,6)
   pipe([[0,308,-18],[0,333,-24],[0,337,-58],[0,310,-101]],[10,13,12,1],fire)
   at([0,274,-15],()=>lathe([[-3,43],[4,45],[9,44],[31,37],[41,20]], [iron,gold,'2051bd',frost]))
   for(let s of ss){
    rod([s*38,231,-23],[s*63,194,6],17,iron)
    rod([s*63,194,6],[s*63,209,39],16,steel)
    sphere([s*63,209,39],17,18,18,iron)
    sphere([s*42,230,-21],24,19,25,gold)
    rod([s*34,185,-6],[s*59,136,21],19,iron)
    block([s*59,125,28],32,26,39,steel,5)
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
   pipe([[s*29,149,44],[s*87,224,19],[s*154,267,-48]],[21,14,2],bird?gold:frost)
  }
 }
}


// Pack each joint separately. Material code is an integer carried in UV2 with AO.
const destination='build/sculpts/'
fs.mkdirSync(destination,{recursive:true})
const linear=v=>v<=.04045?v/12.92:((v+.055)/1.055)**2.4
function pack(name,build){
 if(process.argv.includes('--sample')&&!['h0','h1','h2','weapons'].includes(name))return
 const chunks=[],meta=[]
 function flush(prefix=''){
  const groups=new Map()
  for(const p of pieces.splice(0)){
   if(!p.faces.length)continue
   if(!groups.has(p.name))groups.set(p.name,[])
   groups.get(p.name).push(p)
  }
  // Articulated pieces in local rest space must not shade one another.
  for(const [id,batch] of groups){
   const {faces,verts,bevelField}=bake(batch,name[0]==='h'&&id[1]==='0'?28:14)
   const arrays=[[],[],[],[],[]], [pos,ns,colors,uv,uv2]=arrays
   for(const f of faces){
    let [hex,kind='s']=f.color.split('/'),m='smgcefi'.indexOf(kind)
    if(!/^[a-f0-9]{6}$/i.test(hex)||m<0)throw Error(id+' bad color '+f.color)
    let rgb=hex.match(/../g).map(a=>parseInt(a,16)/255)
    for(let vi of [0,2,1]){
     let v=verts[f.ids[vi]],occ=v.occ/(v.weight||1),shadow=v.key/max(.8,v.kw)
     uv.push(bevelField(f,0,vi),bevelField(f,1,vi))
     uv2.push(bevelField(f,2,vi),2*m+min(1,occ*.86+shadow*.29))
     let q=m>=4?1:max(.33,1-.63*occ-.28*shadow)
     pos.push(...v.p);ns.push(...(kind==='f'?norm(add(mul(v.n,.45),mul(f.n,.55))):f.n))
     colors.push(...rgb.map((c,k)=>linear(c*min(1,q+(1-q)*[.01,.015,.15][k]))),1)
    }
   }
   meta.push([id.replace('weapon.',prefix+'.'),pos.length/3])
   for(let a of arrays){
    if(!a.every(Number.isFinite))throw Error(name+': '+id+' invalid vertex')
    chunks.push(Buffer.from(Float32Array.from(a).buffer))
   }
  }
 }
 build(flush)
 fs.writeFileSync(destination+name+'.bin',Buffer.concat([Buffer.from(JSON.stringify(meta)+'\n'),...chunks]))
 console.log(name,meta.length,meta.reduce((s,m)=>s+m[1],0)/3,'triangles')
}
pack('weapons',flush=>{for(let k of [0,1,2,3,17,18,19,20,33,34,35,36,37,38,39,40,41,42,43,44]){weapon(k);flush('w'+k)}})
for(let r=0;r<8;r++)pack('h'+r,flush=>{
 actor(r);flush()
 for(let n=1;n<6;n++){outfit(r,n);flush()}
})
for(let [id,r] of Object.entries(role))pack('u'+id,flush=>{actor(r,+id);flush()})
for(let k of [6,7,32,50,61,82,88])pack('u'+k,flush=>{special(k);flush()})

