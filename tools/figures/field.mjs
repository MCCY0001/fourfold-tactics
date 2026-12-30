// Battlefield troops share joint positions with the heroes. Their uniforms,
// faces, heraldry and weapons follow the card illustration for each job.
import {X,Y,Z,O,add,mix,at,pipe,plaque,lathe,slab,loft,block,rod,piece as part,shell,diamond} from '../leon_preview/sculpt.mjs'
import {portrait} from './portrait.mjs'
import {guardKit} from './atelier.mjs'
const {sin,cos,PI,abs}=Math,ss=[-1,1]
const gilt='e0a343/g',silver='c1c5d2/m',iron='494756/m',rim='80798a/m',black='171724',strap='5d3626',ice='73ceff/c',bone='f5e4cb',red='a62322',pale='eefaff',copper='ad5d31/m'
const navy='152957',steel='808598/m',ember='ff751d/e',sun='ffe189/e'
const livery={
 // mantle, breastplate, edge, glove, tunic
 4:['214687',steel,silver,iron,'244c93'],
 5:['284f30','614837','d4a156',strap,'335331'],
 8:['1c418d','305eb4',pale,silver,'1f4796'],
 30:['5b2323','494350/m',silver,'bd7750','4d352e'],
 31:['254690',silver,gilt,steel,'244495'],
 42:['f8f0e0','e6dfd3/m',gilt,silver,'e5ddd0'],
 46:['1f4095','e8ecfa/m',gilt,silver,'f5ebda'],
 47:['793827','604038',copper,'5e3a2b','792f23'],
 55:['3d7620','533d28','a58a4e','603f28','32332d'],
 58:['392e62','2b243d/m','aca4cb/m','362943','261e3a'],
 60:['871b2d','292637/m','b28245/m','362f43/m','3e2332'],
 66:['6d382b','453738',steel,'545362/m','562f28'],
 67:['771e25','473437/m',rim,'789523','752828'],
 73:['9a2528','252939/m',gilt,'393445','403b41'],
 76:['bb3126','292334/m',gilt,'30283a','292535'],
 78:['393692','97b3d8/m','e1f6ff/m','aac6ee/m','455c90'],
 84:['322434','35303b/m','ad7a39/m','392d32','392934'],
 87:['141a26','202737','454c55','242532','1b2230']
}
export const gloves=k=>livery[k][3]
const long=[8,58,60,76,78,84,87]

// On the standard, barding and shield the same little raised lion faces out.
export function lion(p,scale,angle=0){
 at(p,()=>{
  const relief=(polygon)=>plaque(polygon.map(([x,y])=>[x*scale,y*scale]),2,3,gilt,.35)
  relief([[2,11],[-7,11],[-9,8],[-4,6],[-6,3],[0,0],[6,5],[7,10],[4,14]])
  relief([[-2,6],[-7,2],[-4,-4],[2,-8],[6,-3],[4,5]])
  for(const path of [[[-2,4],[-11,6],[-12,10]],[[-3,2],[-10,1],[-12,3]],[[-2,-3],[-6,-9],[-11,-10]],[[1,-6],[8,-8],[6,-12]],[[4,-4],[10,0],[11,8],[8,11]]]){
   pipe(path.map(([x,y])=>[x*scale,y*scale,1]),1.32*scale,gilt,6)
  }
 },angle)
}

export function infantry(k,r,tools){
 const {head,body,arms,crown,ring,sphere,leaf,feather,brooch,spike,horn,tint,specs,scale}=tools
 const [a,w,h,y]=specs[r], [cloth,metal,edge,glove,coat]=k===58&&!tools.expanded?
  ['312747','272238/m','9587af/m','31253b','211b31']:livery[k]
 const ranger=[5,55,58].includes(k),ferryman=k===87,grave=k===84
 const low=ferryman?30:grave?13:long.includes(k)?20:k===55||k===73?69:k===5?32:51
 body(r,k)
 arms(r,k)
 if(k===4&&tools.study){
  head(r,k)
  return guardKit(tools.width)
 }
 // Separate head designs. In particular there is no face behind the two
 // midnight hoods and the masked sword dancer has hair instead of a tail.
 part('body.skull')
 if([4,5,8,30,31,42,46,55,58,66,67,78].includes(k)){
  const start=tools.pieces.length
  head(r,k)
  if(k===78){
   // The ice guard wears a silver crest with swept blades, never yellow horns.
   for(const p of tools.pieces.slice(start))for(const face of p.faces){
    const c=face.color
    if(c.endsWith('/g')||['ffcb28','ffb51a','ffdc59','bf5f12'].includes(c.slice(0,6)))face.color=silver
    else if(!c.endsWith('/i')&&parseInt(c.slice(4,6),16)>parseInt(c.slice(0,2),16)+30)
     face.color=tint('93b9e2/m',.49+parseInt(c.slice(2,4),16)/290)
   }
  }
  if([4,5,8,55].includes(k))crown(r,0,cloth,edge,k)
  part('body.skull')
  at([0,h,0],()=>{
   if(k===4)for(const s of ss){
    for(let i=0;i<4;i++)pipe([[s*46,-3-i*8,27],[s*47,-11-i*8,6],[s*41,-21-i*8,-12]],[4,5,3],rim)
    pipe([[s*38,-13,37],[s*31,-36,48],[s*16,-49,54],[0,-53,49]],[6,9,10,7],'56352b')
   }
   if(k===5||k===55)for(const s of ss)for(let j=0;j<3;j++)
    pipe([[s*(25+6*j),27-j*5,47],[s*37,12,44],[s*40,-17,42],[s*(33+5*j),-35-j*7,49]],[4,7,6,.2],k===5?'754027':'40291f')
   if(k===30)for(const s of ss)for(let i=0;i<3;i++){
    const x=s*(21+6*i)
    pipe([[x,24,37],[x*1.5,43,22],[x*1.9,37,-13],[x*2,9,-64],[x*2,-7-i*8,-100]],[4,17,15,11,.3],i%2?'a93711':'cd591b')
    rod([s*14,-74,58],[s*14,-81,58],9,steel)
   }
   if([31,42,46].includes(k)){
    for(const s of ss)for(let j=0;j<3;j++)feather([s*22,33-j*7,32],[s*(48+4*j),36-j*7,-50],12,k===42?'8b4f2d':'e8ae53')
    if(k===46)pipe([[-50,9,16],[-32,20,44],[0,13,58],[32,20,44],[50,9,16]],3,gilt)
   }
   if(k===58)for(const s of ss){
    pipe([[s*18,36,40],[s*31,20,46],[s*42,-7,40],[s*46,-34,42],[s*39,-68,56],[s*33,-81,59]],[6,11,8,9,6,.1],'f1e9ff')
    pipe([[0,24,56],[s*15,31,53],[s*37,32,39]],[1,3,1],silver)
    for(let j=0;j<3;j++)feather([s*41,12-j*6,28],[s*(66+4*j),41-j*11,-16],8,j===1?'a59fd0':silver)
   }
   if(k===58)for(const s of ss)for(let j=0;j<6;j++){
    let x=s*(22+5*j)
    pipe([[x,35-j*4,20],[s*46,12,2],[s*53,-19,-33],[s*(57+j*5),-41,-81],[s*(73+j*5),-53-j*6,-139]],[4,11,14,12,.2],j%2?'e2d9f1':'b7abbf')
   }
   if(k===66||k===67)for(const s of ss){
    for(let i=0;i<3;i++)pipe([[s*27,5-i*5,50],[s*37,2-i*5,45],[s*50,8-i*6,23]],[2,4,.5],k===66?red:'462222')
    if(k===67){
     for(let j=0;j<5;j++){
      const x=s*(21+j*6)
      pipe([[x,28,9],[s*51,19,-17],[s*60,-3,-53],[s*(47+j*8),-31,-82],[s*(60+j*7),-55+j*6,-119]],[11,14,15,10,.2],'291d25')
     }
    }else{
     pipe([[0,-28,68],[s*12,-28,66],[s*18,-23,62]],[6,5,2],'351423')
     for(let i=0;i<3;i++)spike([s*i*6,-24,71],[s*i*6,-29,73],2.6,bone)
    }
   }
  },r===6?0:7)
 }else at([0,h,0],()=>{
  if(grave||ferryman){
   if(ferryman){
    pipe([[0,29,-8],[0,39,-43],[0,24,-77],[0,-21,-104],[0,-30,-116]],[31,26,20,11,.1],'161c28')
    for(let j=0;j<4;j++)for(const s of ss)
     pipe([[s*21,40-j*11,43],[s*47,31-j*14,27],[s*59,13-j*16,-13],[s*58,6-j*19,-63],[s*38,-14-j*18,-98]],[2,6,7,8,.3],j%2?'202536':'2c3242')
   }
   const fabric=grave?'251c2a':'131925'
   const cord=grave?'a87538':'383f49'
   // A faceted cowl, inset unlit recess and deep overlapping folds.
   lathe([[-62,52,45,0,-5],[-39,64,55,0,-4],[8,59,53,0,-9],[39,48,44,0,-9],[61,24,26,0,-13],[67,7,9,0,-19]],fabric,12)
   const rimPath=ferryman?[[0,28,64],[21,26,61],[39,11,58],[42,-13,52],[32,-32,47],[18,-49,49],[0,-53,49]]:[[0,53,54],[19,40,55],[40,17,56],[49,-9,51],[42,-40,45],[22,-53,45],[0,-56,46]]
   const lip=rimPath.concat(rimPath.slice(1,-1).reverse().map(([x,y,z])=>[-x,y,z]))
   loft([lip.map(([x,y,z])=>[x*.91,y*.92,z-3]),lip,lip.map(([x,y,z])=>[x*1.22,y*1.14,z-37])],['0b0911/i',fabric])
   plaque(lip.map(([x,y])=>[x,y]),51,12,'08070e/i')
   for(const s of ss){
    pipe(rimPath.map(([x,y,z])=>[s*x,y,z+4]),[2,3,3,3,3,3,2],cord)
    for(let j=0;j<3;j++)pipe([[s*29,37-j*12,42],[s*48,18-j*14,34],[s*59,-5-j*12,12],[s*69,-40-j*8,-20]],[1,5,7,.3],tint(fabric,j%2?1.5:.77))
   }
   for(let j=0;j<3;j++)lathe([[-76+j*8,57,47],[-67+j*8,69,51],[-57+j*8,53,48]],tint(fabric,1+j*.14))
  }else if(k===76&&!tools.foxMuzzle){
   sphere([0,2,0],48,53,46,'e3dae5')
   for(let j=-4;j<=4;j++)pipe([[j*8,40,20],[j*11,27,-28],[j*12,9,-56],[j*12,-25,-87],[j*14,-42+abs(j)*4,-132],[j*16,-32,-161]],[8,13,15,12,9,.3],j%2?'cfbfd5':'fff3f3')
   for(const s of ss){
    pipe([[0,25,-48],[s*28,37,-68],[s*49,15,-91],[s*57,21,-127],[s*67,1,-164]],[5,8,8,6,.5],red,7,X,.32)
    // Painted porcelain mask. Small black-tipped points are part of the mask.
    loft([[[s*14,30,51],[s*49,18,26],[s*43,69,40]],[[s*14,29,37],[s*47,17,15],[s*43,69,37]]],pale)
    pipe([[s*42,66,41],[s*38,49,47],[s*32,34,48]],[1,5,2],'9a2327')
   }
   lathe([[-45,6,9,0,57],[-37,19,22,0,53],[-21,34,32,0,43],[0,47,27,0,35],[27,46,20,0,29],[42,30,14,0,26],[49,4,7,0,30]],['d8c9c9','f4e5db','fff5eb','fdf6fa','ede3ed','fffcff'],16)
   for(const s of ss){
    pipe([[s*7,-2,64],[s*17,-2,62],[s*28,2,57],[s*43,14,45]],[1,4.4,3,.15],'271423/i')
    pipe([[s*7,7,62],[s*17,13,57],[s*26,14,55],[s*42,21,44]],[.5,4,3,.2],red)
    for(let j=0;j<2;j++)pipe([[s*15,-16-j*6,75-j*2],[s*25,-13-j*6,67],[s*39,-5-j*6,51]],[.1,3,.3],red)
   }
   for(const s of ss){
    for(let i=0;i<3;i++)pipe([[s*17,39,-6],[s*32,55,-53],[s*(57+6*i),44-i*7,-87],[s*(72+6*i),19-i*10,-135]],[5,10,8,.3],i===1?'ffefea/h':'ccbbcd/h')
    pipe([[s*34,33,41],[s*48,7,30],[s*56,-21,21],[s*49,-58,27]],[5,8,6,.1],'fff6f9/h')
   }
   sphere([0,-25,75],6,3,3,'40202b')
   pipe([[0,31,48],[0,17,58],[0,9,61]],[1,4,1],red)
  }else if(k===73||tools.foxMuzzle){
   const rust=tools.foxMuzzle||'cc5c20'
   lathe([[-42,12,19,0,23],[-26,39,49,0,18],[-6,51,52,0,9],[23,48,44],[43,33,32],[52,9,8]],[bone,bone,rust,rust,rust],12)
   lathe([[-37,13,17,0,61],[-25,24,30,0,63],[-16,18,27,0,62],[1,9,12,0,56]],[bone,bone,rust],10)
   sphere([0,-21,91],8,6,6,black)
   pipe([[0,-25,90],[0,-29,87],[0,-30,80]],1.4,black)
   for(const s of ss){
    loft([[[s*8,25,30],[s*49,16,11],[s*45,78,-9]],[[s*5,20,-18],[s*51,13,-31],[s*45,78,-15]]],rust)
    pipe([[s*43,76,-7],[s*39,64,2],[s*32,31,23]],[2,7,11],[black,bone],7)
    pipe([[s*6,-4,62],[s*18,1,58],[s*30,6,48],[s*46,13,33]],[1,6,5,.2],black)
    sphere([s*20,1,61],7.2,5.2,4,tools.foxMuzzle==='c6c3bc'?'64dbb9/i':'ffae32/i')
    sphere([s*20,1,65],2.1,4,1,black)
    sphere([s*20+2,3,66],1.4,1.4,1.2,'fff6dd/i',7)
    pipe([[s*9,2,62],[s*23,7,56],[s*37,15,43]],[1,3.2,.2],black)
    pipe([[s*8,-7,63],[s*24,-6,59],[s*38,2,45]],[.4,3,.2],bone)
    pipe([[0,-27,86],[s*10,-30,83],[s*22,-25,71]],[.6,1.4,.2],black)
    if(!tools.expanded){
     pipe([[s*9,25,39],[s*31,40,29],[s*45,42,-16],[s*64,33,-48]],[8,14,8,.5],'e57626/h')
     for(let j=0;j<3;j++)pipe([[s*26,8-j*6,44],[s*50,5-j*6,28],[s*(58+j*4),10-j*13,1]],[6,11,1],j?'ffddaf/h':rust)
    }
    for(let j=0;j<2;j++)pipe([[s*26,-14-j*5,59-j*2],[s*36,-9-j*5,49],[s*49,-2-j*6,33]],[.4,2.4,.3],tools.foxMuzzle==='ece0d2'?'5b7893':'9f3421')
    for(let j=0;j<4;j++)feather([s*21,-11+j*9,33],[s*62,-23+j*14,-20],15,j<2?bone:rust)
   }
  }else if(k===60){
   lathe([[-54,18,28,0,19],[-35,39,46,0,10],[1,53,52,0,4],[24,47,47],[45,26,31],[55,4,11]],['2d2737/m',iron,metal,'41354a/m',iron],10)
   for(const s of ss){
    horn([[s*34,18,2],[s*60,27,-5],[s*79,48,-12],[s*78,78,-15],[s*65,99,-12]],[22,20,13,7,.1],metal,edge)
    pipe([[0,7,60],[s*22,14,55],[s*46,17,22]],[5,8,3],edge)
    pipe([[s*7,0,62],[s*21,4,57],[s*40,9,40]],[2,4,.2],ember)
    for(let j=0;j<3;j++)rod([s*(9+j*7),-12,59-j*4],[s*(7+j*6),-32,56-j*5],2,black,6)
   }
   leaf([0,-42,55],[0,45,37],13,iron)
   pipe([[0,-41,57],[0,9,68],[0,42,40]],[1,4,.3],rim)
  }else if(k===47){
   // The foundry crown belongs to the riveter. The gunner wears the brass goggles.
   scale(1.06,1,1,()=>portrait(1,k))
   lathe([[10,55,51],[20,57,52],[38,47,49],[49,27,32],[52,11,14]],['442321',strap,'81452e',strap])
   for(const s of ss){
    for(let j=0;j<4;j++)feather([s*(23+j*6),23-j*8,10],[s*(52+j*5),-4-j*9,-39],15,j%2?'c65720':'913516')
    pipe([[0,-20,64],[s*21,-18,71],[s*34,-31,62],[s*48,-30,57]],[7,11,10,.3],'cb5016')
    if(!tools.expanded){
     pipe([[0,11,59],[s*26,19,54],[s*46,23,27],[s*55,17,-11]],[6,9,10,6],gilt)
     pipe([[s*36,20,34],[s*60,42,12],[s*64,67,-21],[s*53,81,-39]],[17,13,9,1],[iron,silver,bone])
     for(let j=0;j<3;j++)pipe([[s*23,4,39],[s*51,-12,48],[s*49,-52-j*7,44-j*9],[s*36,-77-j*4,45]],[7,16,14,1],j%2?'d45613':'b34016')
    }else at([s*23,21,51],()=>{
     rod([0,0,-9],[0,0,6],20,copper)
     ring([0,0,7],16,4,gilt)
     sphere([0,0,7],14,14,4,'d97c12/c')
     pipe([[-6,10,11],[-9,5,11],[-10,1,10]],[2,2,.1],sun)
    },s*22)
   }
   if(!tools.expanded){
    spike([0,11,54],[0,51,49],12,gilt)
    brooch([0,18,62],10,'f8651d',gilt)
   }
   sphere([0,-46,42],43,36,27,'a83a09')
   sphere([0,-16,58],13,8,12,'ec924d')
   for(let j=-1;j<=1;j++){
    const x=j*24,b=-91+abs(j)*14
    pipe([[x,-28,51],[x,-41,65],[x,-54,68],[x,b,59],[x,b-21,55]],[14,17,14,10,.5],j?'c54b10':'e6671a')
    rod([x,b,58],[x,b+11,62],13,copper)
   }
  }
 },7)

 // Sashed coats and armour. Keep the shoulder, hip, hem and back panels
 // separate so follow-through never displaces an entire torso.
 part('10.torso')
 const d=r===4?48:40
 lathe([[y+4,w+4,32],[y+21,w,36],[h-42,30,25],[h-32,23,23]],[metal,cloth,cloth])
 lathe([[82,w,36],[100,w+2,38],[y-9,a*.83,d],[y+8,a*.81,d],[y+21,w*.72,32]],[coat,metal,metal,tint(metal,1.25)])
 if(ranger||[42,47,73,76,84].includes(k)){
  // Quiver, tool sling, surcoat and kimono have different load paths.
  if(ranger){
   if(!tools.replaceBow)pipe([[-48,156,-46],[-44,164,6],[-28,147,39],[0,122,47],[32,96,29]],6,strap,7,Z,.48)
   for(let j=0;j<(k===55?4:2);j++)leaf([32,152-j*6,33],[4+j*13,122-j*4,49],10,k===58?'796499/t':k===55?'678034/t':'44352a/l')
  }else if(k===42){
   for(const s of ss)pipe([[s*51,157,31],[s*29,140,44],[0,125,49]],[6,5,3],gilt)
  }else if(k===47){
   plaque([[-32,146],[32,146],[44,98],[-44,98]],46,6,'733b27/l',3)
   for(const s of ss)pipe([[s*42,155,-11],[s*27,149,47],[s*24,127,52]],6,strap)
  }else if(k===84){
   for(let i=-2;i<=2;i++)rod([i*9,145,46],[i*8,126+Math.abs(i)*3,48],3,edge)
  }else{
   pipe([[36,159,19],[21,141,39],[0,129,46],[-27,103,35]],6,cloth,8,Z,.55)
   pipe([[34,154,20],[20,136,41],[0,124,45],[-27,99,35]],2,edge)
  }
 }
 if([30,66,67].includes(k))for(const s of ss){
  const leather=k===67?cloth:strap
  pipe([[s*w,154,18],[s*w*.52,139,d+1],[0,122,d+3],[-s*w*.65,100,34]],[8,8,8,6],leather,7,Z,.46)
  block([s*w*.49,139,d+5],9,9,3,edge,1)
 }
 if(k===73||k===76){
  for(let j=0;j<3;j++)lathe([[155+j*7,32,29],[159+j*7,42-j*2,37],[166+j*7,35,30]],j===1?'6f151b':'aa2421')
 }
 if(k===31||k===4)lion([0,132,d+4],1.05)
 if(k===78||k===60||k===46)for(let j=0;j<3;j++){
  for(const s of ss)pipe([[0,112+11*j,d+6],[s*w*.56,125+10*j,d+3],[s*a*.7,127+11*j,27]],[3,4,.5],edge)
 }
 if(k===73||ranger||grave||ferryman||k===8){
  for(let i=0;i<3;i++)lathe([[y-2+i*7,w+8,44],[y+5+i*7,w+14,49],[y+11+i*7,w+5,44]],tint(cloth,.82+i*.14),12)
 }
 lathe([[84,w+2,39],[89,w+8,44],[102,w+8,44],[105,w+1,39]],[edge,k===76?red:strap,edge])
 block([0,96,44],24,20,7,edge,4)
 block([0,96,49],15,11,4,strap,2)
 if(k===47||grave||k===73)for(const s of ss){
  block([s*33,90,38],26,30,20,strap,5)
  block([s*33,97,48],26,14,7,'815037',2)
  sphere([s*33,93,53],3,3,3,gilt)
 }
 part('20.torso')
 for(const s of ss)at([s*a,y,0],()=>{
  if(k===66&&s===1){
   sphere(O,39,29,34,'89a326')
   for(let j=0;j<2;j++)pipe([[-17+j*14,26,6],[-16+j*14,16,29],[j*13,1,32]],[5,6,1],red)
  }else if(ranger||k===87||k===8||k===47){
   const color=k===47?'dec294':cloth
   lathe([[-19,36,38],[-14,38,40],[1,35,38],[14,28,28],[20,14,14]],[edge,color,tint(color,1.1),color],10)
   for(let j=0;j<3;j++)pipe([[-s*19,14-j*5,28],[0,8-j*6,37],[s*27,-1-j*7,23]],[1,4,2],tint(color,.76+j*.12))
  }else{
   for(let j=0;j<3;j++){
    const w=(grave?34:39)-4*j,h=-21+j*13
    lathe([[h,w,40-j*3],[h+4,w+1,41-j*3],[h+14,w-4,37-j*3],[h+21,w-12,27-j*2]],[edge,tint(metal,.85+j*.12),metal],10)
   }
   for(let j=-1;j<=1;j++)sphere([j*16,4,36-abs(j)*5],3,3,3,edge)
  }
  if(k===30){
   for(let j=-2;j<=2;j++)feather([s*9,18,12*j],[s*(54-4*abs(j)),-29+5*abs(j),j*21],18,j%2?'a08c80':bone,Y)
  }
  if(k===66&&s<0&&!tools.expanded){
   lathe([[-23,48,46],[-18,49,49],[6,49,48],[28,35,39],[39,20,24]],[silver,iron,'514556/m',rim],9)
   for(let j=-1;j<=1;j++)spike([-29,7,21*j],[-59,47,36*j],12,steel)
  }
  if(k===76){
   for(let j=0;j<3;j++){
    const v=[s*(11+j*7),-18,-8-j*5]
    pipe([v,[s*(21+j*6),-36,-37],[s*(32+j*8),-58,-56],[s*(32+j*12),-78,-95]],[10,16,18,8],j===1?'c22a25':'9e1a22',8,X,.48)
    leaf([s*(29+j*8),-55,-57],[s*(33+j*8),-71,-79],5,gilt,X)
    if(!tools.expanded&&j===2)for(let i=-2;i<=2;i++)leaf([s*50,-41,-44],[s*(50+17*sin(.71*i)),-41-18*cos(.71*i),-49],4,gilt)
   }
  }
  if([8,30,67].includes(k))for(let j=-3;j<=3;j++){
   const t=j*.46
   feather([s*2,20,10*sin(t)],[s*46*cos(t),-4+abs(j)*2,49*sin(t)],16,j%2?bone:pale,Y)
  }
  if([66,60,78].includes(k)&&!(k===66&&s===1))for(let i=-1;i<=1;i++)
   spike([s*17,15,i*15],[s*(34-abs(i)*5),51-abs(i)*9,i*32],10,k===78?ice:metal)
  if(k===60)at([s*9,2,39],()=>{
   ring(O,11,2,ember)
   for(let j=0;j<6;j++)at(O,()=>spike([0,8,0],[0,19,0],2,ember),0,60*j)
  },s*14)
  if([30,31,46,73,76,84].includes(k))brooch([0,3,40],9,cloth,edge)
 },0,-s*12)
 part('30.skirt')
 const hem=ferryman?68:w+17
 lathe([[low+4,hem,48],[low+19,hem-4,46],[95,w,37]],tint(coat,.58))
 for(let j=0;j<10;j++){
  const end=low+(j%2)*5
  shell(j*36+1,j*36+36,4,[[end,hem,52],[end+4,hem+1,53],[end+10,hem,52],[91,w+3,42]],[black,edge,j%2?coat:tint(coat,.85)],(v,t)=>(grave||ferryman?-12:-5)*sin(t*PI))
 }
 if(grave||ferryman){
  for(let j=0;j<10;j++){
   const t=(j+.5)*PI/5
   const v=[sin(t),0,cos(t)]
   pipe([[v[0]*w,86,v[2]*43],[v[0]*hem,36,v[2]*50],[v[0]*(hem+8),low-6+(j%3)*4,v[2]*57]],[4,7,.5],j%2?cloth:tint(coat,.7))
  }
 }
 if(!ferryman){
  const panel=k===46?navy:coat
  plaque([[-19,92],[-24,low],[0,low-7],[24,low],[19,92]],55,6,panel,1)
  for(const s of ss)pipe([[s*17,89,56],[s*21,low+3,56],[0,low-3,56]],2,edge)
  if(grave||k===8){
   rod([0,low+8,57],[0,75,57],1.8,edge)
   rod([-10,low+33,57],[10,low+33,57],1.8,edge)
   if(k===8)for(const s of ss)rod([s*9,low+21,57],[-s*9,low+44,57],2,pale)
  }
  if(k===31||k===46)lion([0,low+18,57],.76)
 }
 if((k===76||k===73)&&!tools.expanded)for(let j=0;j<(k===76?2:1);j++){
  const start=[-w-4,83+j*8,-6]
  const end=[-w-16,58+j*4,-137]
  rod(start,end,6,black)
  rod(start,mix(start,end,.1),7,gilt)
 }
 if(!ferryman)for(const s of ss){
  part('40.leg'+(-s))
  at([s*tools.width,0,0],()=>{
   const b=r===4||r===1||r===6?32:ranger||r===5?21:25
   const leather=ranger||[47,67,73,76,84].includes(k)
   const boot=leather?(ranger&&k!==58?strap:'342835'):metal
   slab([[0,b,34,9,0,7],[6,b+1,36,9,0,7],[13,b,36,8,0,7],[25,b-3,28,8,0,4],[31,b-6,22,7]],[black,iron,boot,boot])
   lathe([[15,b-5,19],[32,b,24],[47,b,25],[51,b+1,25],[55,b-2,23]],[boot,boot,edge,boot])
   for(let j=0;j<2;j++)pipe([[-b+4,35-j*10,15],[0,31-j*9,28],[b-4,35-j*10,15]],2.8,leather?strap:edge)
   if(k===78||k===60)leaf([0,20,26],[0,66,24],14,edge)
   if(k===47||k===66)for(const i of ss)sphere([i*12,15,42],4,4,4,rim)
  },s*(ranger||r===5?6:r===1||r===4?11:8))
 }
 part('50.cape')
 if(k===73){
  part('50.tail')
  const path=[[0,77,-20],[-24,69,-74],[-58,62,-112],[-79,77,-146],[-105,93,-185]]
  pipe(path,[14,26,36,25,.2],['873618','c9571c','df7027',bone])
  for(let j=-2;j<=2;j++)feather([-59,61+j*6,-118],[-100+j*6,86+j*6,-176],13,bone,Y)
  part('50.cape')
 }
 if(ferryman||grave){
  for(let j=-4;j<=4;j++){
   const a=j*17
   pipe([[a*.55,162,-22],[a*.7,135,-64],[a,96,-91],[a*1.2,46+9*sin(j*2),-116],[a*1.26,23+j%2*12,-125]],[12,16,14,12,.3],tint(cloth,j%2?1.43:1.1),7,Z,.38)
  }
 }
 if(k===47){
  block([0,120,-61],106,78,55,strap,10)
  for(let j=-2;j<=2;j++){
   rod([j*17,138,-67],[j*17,189-j%2*15,-77],6,iron)
   rod([j*17,186-j%2*15,-76],[j*17,192-j%2*15,-78],10,steel,6)
  }
  for(let s of ss)block([s*31,121,-86],10,75,9,copper,2)
 }else{
  const length=({5:81,55:57,58:129,73:78,76:125,42:86,46:138,87:137,84:139,67:131})[k]??112
  const width=k===73?34:a*(k===76?1.65:k===55?.86:k===58?1.42:1.22)
  for(let j=0;j<8;j++){
   const grid=(i,t)=>{
    const u=i/4-1
    const wave=sin(i*2.46+.9)
    return [width*u*(.68+.55*t)-t*(k===73?74:18),160-t*(length+wave*(grave||ferryman?20:8))-t*10*abs(u),-34-94*t+wave*(4+t*6)+u*u*21]
   }
   const rows=[0,.29,.64,.94,1].map(t=>{
    const l=grid(j,t),r=grid(j+1,t)
    return [l,r,add(r,[0,0,-4]),add(l,[0,0,-4])]
   })
   if(k===76||k===46||k===31){
    const p=add(grid(j,.74),[0,0,-4])
    for(let i=-2;i<=2;i++)leaf(p,add(p,[i*4,12-abs(i)*3,5]),4,gilt)
   }
   loft(rows,j%2?[cloth,cloth,cloth,grave||ferryman?black:edge]:[cloth,tint(cloth,.82),tint(cloth,.82),grave||ferryman?black:edge])
  }
 }
 if(ranger && !tools.replaceBow)at([-62,145,-48],()=>{
  lathe([[-43,20],[25,23],[34,24],[38,24]],[strap,'834e30',edge])
  for(let j=-1;j<=1;j++){
   rod([j*13,21,0],[j*13,84,0],2,strap)
   for(const s of ss)leaf([j*13,61,0],[j*13+s*7,82,0],4,bone)
  }
 },0,28)
 equipment(k,tools)
}

function equipment(k,{sphere,leaf,ring,brooch,spike,tint}){
 const haft=(lo,hi,w=7,c=strap)=>{
  rod([0,lo,0],[0,hi,0],w,c)
  for(const y of [lo+4,hi-4])rod([0,y-4,0],[0,y+4,0],w+3,gilt)
 }
 function lantern(p){
  at(p,()=>{
   ring([0,27,0],10,2,gilt)
   lathe([[-29,12],[-25,21],[-21,19],[12,18],[15,22],[21,12],[24,5]],[iron,gilt,'ffb337/e',gilt,copper,iron],6)
   for(let j=0;j<6;j++)at(O,()=>{
    rod([0,-24,19],[0,15,18],2.3,iron,5)
    leaf([0,-19,17],[0,10,17],6,sun)
   },60*j)
  })
 }
 if([4,42,46,78].includes(k)){
  part('body.shield')
  for(const s of ss)pipe([[s*15,0,5],[s*15,0,-14],[0,0,-14]],5,strap)
  const frost=k===78,tower=k===42,sunburst=k===46
  const h=frost?96:tower?87:71,w=frost?59:tower?51:48
  const outline=[[0,h],[w,h*.77],[w*.86,-h*.31],[w*.53,-h*.72],[0,-h],[-w*.53,-h*.72],[-w*.86,-h*.31],[-w,h*.77]]
  // The patch of leather cut for the first card is still missing.
  if(k===4)outline.splice(1,1,[w*.48,h*.89],[w*.57,h*.63],[w*.97,h*.53])
  const trim=frost?ice:gilt
  plaque(outline,12,20,trim,4)
  plaque(outline.map(([x,y])=>[x*.86,y*.9]),15,7,tower?'ded9cb/m':frost?'225cb3/c':sunburst?'333551/m':navy,3)
  if(tower){
   block([0,0,17],33,69,7,steel,3)
   for(let j=-1;j<=1;j++)block([j*14,36,18],8,13,5,steel,1)
   for(const y of [-13,16])block([0,y,23],9,16,3,iron,1)
   for(let j=-2;j<=2;j++)block([0,j*14,20],31,1.4,2,silver,.45)
  }else if(frost||sunburst){
   for(let j=0;j<8;j++){
    const a=PI*j/4
    const v=[sin(a)*w*.86,cos(a)*h*(j%2?.72:.9),16]
    leaf([0,0,20],v,j%2?5:9,frost?pale:gilt)
    rod([0,0,19],v,1.5,frost?ice:sun)
   }
   brooch([0,0,22],18,frost?'8ffbff':'fff9a8',frost?silver:gilt)
  }else lion([0,0,17],2.38)
  for(const s of ss)for(let j=-1;j<=1;j++)sphere([s*(w*.93+2*j),h*.43*j,12],2.8,2.8,2.8,trim)
 }
 part('body.grip')
 if([4,42,46,60,73,76].includes(k)){
  const curved=k===73||k===76,heavy=k===60
  haft(heavy?-93:-31,36,heavy?10:6,black)
  for(let j=-2;j<=2;j++)rod([0,9*j,0],[0,9*j+2,0],7,gilt)
  block([0,32,0],curved?39:heavy?86:60,10,18,gilt,4)
  const length=heavy?204:curved?153:161,width=heavy?26:curved?8:14
  const rows=[0,.12,.65,.88,1].map(u=>{
   const y=36+(length-36)*u,x=curved?-22*u*u:0,w=u===1?.2:width
   return [[x-w,y,0],[x-w*.68,y,4],[x,y,6],[x+w*.68,y,4],[x+w,y,0],[x,y,-6]]
  })
  loft(rows,(j,i)=>i===0||i===3?silver:heavy?iron:curved?steel:silver)
  if(heavy)for(const s of ss)pipe([[0,40,s*7],[0,97,s*7],[0,171,s*6]],[1,4,.3],ember)
  if(!curved)brooch([0,33,10],10,heavy?'ff4712':'3277ce')
 }else if([5,55,58].includes(k)){
  const magic=k===58
  rod([3,20,2],[3,20,16],2.2,copper,7)
  haft(-21,21)
  for(const s of ss){
   const limb=[[0,s*15,0],[11,s*55,0],[8,s*85,0],[-15,s*123,0],[-46,s*139,0],[-62,s*148,0]]
   pipe(limb,[7,8,6,5,5,2],magic?'453255/m':'834628',9)
   pipe(limb.map(([x,y,z],i)=>[x,y,7-i]),1.6,magic?'d8afff/e':gilt)
   for(const j of [1,3,4])rod(limb[j],mix(limb[j],limb[j+1],.19),9-j,magic?silver:gilt,8)
   if(magic){
    for(let j=0;j<3;j++)leaf(limb[1],[-8-j*13,s*(101-j*15),0],7,j%2?'b774ff/c':silver)
    brooch([-50,s*140,5],8,'ecbfff',silver)
   }
  }
 }else if(k===8){
  haft(-120,118,6,steel)
  for(let j=0;j<6;j++)at([0,127,0],()=>{
   leaf([0,-5,0],[0,55,0],11,ice)
   for(const s of ss)leaf([0,19,0],[s*13,35,1],4,pale)
  },0,60*j)
  brooch([0,127,8],13,'7ee8ff',silver)
 }else if(k===30||k===67){
  const twin=k===67
  haft(twin?-53:-118,twin?102:143,9)
  at([0,twin?75:113,0],()=>{
   const p=[[0,24],[34,39],[64,52],[55,17],[56,-21],[65,-51],[32,-30],[0,-22]].map(([x,y])=>twin?[x*.82,y*.81]:[x,y])
   const trim=twin?'ff6852/e':silver
   plaque(p,7,14,trim,3)
   plaque(p.map(([x,y])=>[.83*x,.74*y]),9,18,twin?'a41d20/m':iron,3)
   for(const s of ss){
    pipe([[11,0,10],[27,s*13,10],[41,0,10]],[2,3,2],twin?ember:rim)
    rod([0,s*18-4,0],[0,s*18+4,0],14,steel)
   }
   block([-10,0,0],29,42,25,twin?copper:steel,5)
  })
 }else if(k===31){
  haft(-125,192,5)
  spike([0,187,0],[0,217,0],12,gilt)
  // The two bindings holding the spear to Leon’s staff.
  for(const y of [82,92]){
   rod([0,y,0],[0,y+6,0],9,pale)
   pipe([[0,y,0],[-21,y-7,1],[-34,y-16,-5]],[4,5,1],pale)
  }
  for(let j=0;j<9;j++){
   const point=(i,h)=>[i*17,h+9*sin(.66*i),7*sin(.77*i)]
   const rows=[82,87,183,188].map(y=>[point(j,y),point(j+1,y),add(point(j+1,y),[0,0,-3]),add(point(j,y),[0,0,-3])])
   loft(rows,[gilt,j%3?'1642aa':'15388c',gilt])
  }
  lion([62,138,7],3.25)
  lion([62,138,-10],3.25,180)
  for(const y of [105,154])pipe([[151,y,2],[179,y-4,11],[202,y+9,0]],[13,13,.1],navy,7,Z,.12)
 }else if(k===47){
  haft(-49,99,9)
  block([0,95,0],90,46,41,steel,5)
  for(const s of ss){
   block([s*38,95,0],13,51,46,iron,3)
   block([s*23,95,0],5,46,43,copper,1)
  }
  part('body.tool')
  rod([0,-46,0],[0,23,0],9,iron)
  rod([0,19,0],[0,32,0],16,copper,6)
  // A wedding band hammered around the head of the bridge rivet.
  rod([0,24,0],[0,30,0],17.5,gilt,10)
  for(const s of ss)ring([0,26,s*17],5,1.7,sun)
  spike([0,-27,0],[0,-60,0],10,ember)
 }else if(k===66||k===78){
  for(let j=-1;j<=1;j++)block([j*12,0,14],11,26,9,k===78?silver:iron,3)
 }else if(k===84){
  haft(-110,48,6)
  ring([0,51,0],12,3,strap)
  lathe([[-115,10],[-101,10],[-93,7]],[iron,copper])
  const blade=[[-24,-98],[24,-98],[22,-137],[15,-151],[0,-162],[-15,-151],[-22,-137]]
  plaque(blade,3,8,steel,3)
  plaque(blade.map(([x,y])=>[x*.89,y*.85-13]),5,5,iron,2)
  spike([0,-101,5],[0,-145,5],6,rim)
  part('body.tool')
  lantern([0,-43,0])
  rod([0,-10,0],[0,14,0],3,gilt)
 }else if(k===87){
  haft(-104,146,5,'473634')
  leaf([0,-63,0],[0,-156,0],15,strap)
  part('body.skiff')
  loft([[-146,3,59],[-102,52,29],[-46,77,1],[42,77,1],[107,51,27],[145,5,49]].map(([z,x,y])=>
   [[-x,y+22,z],[-x*.7,y,z],[x*.7,y,z],[x,y+22,z],[x,y+38,z],[-x,y+38,z]]),(j,i)=>i===3||i===5?gilt:i===4?black:'352a26')
  for(let i=-2;i<=2;i++)for(const s of ss){
   const x=s*(75-abs(i)*3),z=i*29
   rod([x*.77,9,z],[x,31+abs(i)*4,z],3,strap)
  }
  pipe([[0,66,139],[0,110,147],[0,126,159],[0,127,174],[0,112,179]],[8,7,6,5,2],strap)
  lantern([0,78,179])
 }
}
