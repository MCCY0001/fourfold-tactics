// Expansion troops use the original bevel, pigment and ambient-occlusion bake.
// Limbs, head and hand props belong to their actual animation sockets.
import {foxKit} from './foxes.mjs'
import {lion} from './field.mjs'
import {portrait} from './portrait.mjs'
import {O,X,Z,add,at,pipe,lathe,loft,plaque,block,rod,pieces} from '../leon_preview/sculpt.mjs'
const {sin,cos,PI}=Math,ss=[-1,1]
const gold='ffb51a/g',bronze='bf6526/g',iron='43394a/m',steel='9094a8/m',silver='d2dced/m',
 ivory='ffebca',hide='623320',oak='a35e2d',jade='71ba28',fire='ff5424/e',ice='78edff/c',
 red='a21a2a',blue='2156a9',black='20192a',green='2b6035',aqua='46e0ca/e'
function drop(...labels){
 for(let i=pieces.length-1;i>=0;i--)if(labels.includes(pieces[i].name))pieces.splice(i,1)
}
function dye(swatches){
 for(const piece of pieces)for(const face of piece.faces)face.color=swatches[face.color]??face.color
}
export function expansion({pack,variants,patterns,rack,actor,special,weapon,role,part,
 sphere,spike,ring,brooch,leaf,feather,haft,axeBlade,tint,scale,specs}){
 function grip(){drop('body.grip');part('body.grip')}
 function banner(c,edge=gold){
  part('body.torso')
  rod([43,93,-50],[58,327,-53],6,oak)
  spike([58,319,-53],[59,352,-53],10,edge)
  for(let j=0;j<6;j++){
   const h=88-j*5
   block([67+14*j,305-h/2+sin(j)*5,-53+cos(j)*7],17,h,7,c,2)
   block([67+14*j,309+sin(j)*5,-53+cos(j)*7],17,6,9,edge,2)
  }
  brooch([95,272,-39],18,'fff5c4',edge)
 }
 function satchel(c,medic=false){
  part('body.torso')
  at([53,131,-40],()=>{
   block(O,71,68,44,c,8)
   block([0,25,0],78,23,51,tint(c,1.4),6)
   for(const x of ss)block([x*23,0,0],7,71,50,hide,2)
   if(medic){
    for(const s of ss)at([s*36,0,0],()=>{
     block(O,13,39,9,ivory,1);block(O,40,12,9,ivory,1)
    },s*90)
   }else for(const j of ss)rod([j*13,20,0],[j*18,63,0],12,ivory)
  },-18)
 }
 function lamp(p,c){
  at(p,()=>{
   lathe([[-38,17],[-31,29],[-24,22],[20,22],[24,31],[35,14],[40,8]],[bronze,iron,c,iron,bronze,gold],8)
   for(let i=0;i<4;i++)at(O,()=>block([0,0,22],4,51,4,hide,1),45+i*90)
   ring([0,44,0],10,3,gold)
  })
 }
 function horn(){
  // Mouth at (0,16,-32), leather-wrapped narrow bore along the palm axis.
  rod([0,-14,0],[0,16,0],8,hide)
  pipe([[0,10,0],[0,16,-9],[0,16,-30]],[8,6,4],ivory)
  rod([0,16,-28],[0,16,-32],6,gold)
  pipe([[0,-11,0],[0,-28,19],[0,-32,49],[0,-21,88],[0,-4,118]],[8,13,19,26,36],ivory,14)
  rod([0,-6,114],[0,-2,122],37,gold,14)
  rod([0,-2,122],[0,0,125],29,'532a1c',14)
  for(const z of [43,58])rod([0,-31,z],[0,-30,z+5],z*.25+10,hide,12)
  for(const s of ss)spike([s*11,-43,58],[s*14,-70,62],6,ivory)
 }
 function rider(k){
  const orc=k===135,skin=orc?'8ba819':'f8be7d',suit=orc?hide:green
  part('body.carry')
  // Cantle, saddle blanket and stirrup leathers travel with the rider.
  block([0,168,-9],112,23,86,hide,8)
  for(const s of ss){
   pipe([[s*25,176,-37],[s*52,157,-45],[s*58,115,-36],[s*51,82,-31]],[19,21,20,4],orc?red:green,8,Z,.68)
   pipe([[s*48,177,18],[s*76,145,23],[s*81,92,17],[s*68,86,7]],[5,4,4,4],oak,7)
   rod([s*84,86,11],[s*53,86,11],4,bronze)
  }
  lathe([[178,44,33],[190,49,36],[199,45,34]],[hide,bronze],12)
  if(!orc){
   pipe([[0,221,-22],[48,206,-32],[51,191,-18]],[24,22,12],green)
   rod([37,183,-45],[54,256,-58],15,hide)
   for(let j=-1;j<=1;j++){
    const p=[56+j*7,284+5*j,-59]
    rod([50,241,-56],p,2,oak)
    feather(add(p,[-4,-16,0]),add(p,[2,7,0]),5,ivory)
   }
  }
  sphere([0,207,-7],47,51,34,suit)
  sphere([0,274,0],44,44,43,skin)
  sphere([0,293,-7],49,31,45,orc?iron:'edf0f6/h')
  sphere([0,266,43],4,5,4,skin)
  lathe([[226,39,31],[230,47,36],[242,42,35],[246,34,32]],[bronze,orc?hide:green,orc?red:jade],12)
  for(const s of ss){
   sphere([s*18,276,38],9,8,5,ivory)
   sphere([s*17,275,42],5,7,3,orc?red:green)
   sphere([s*17,275,44],3,5,2,black)
   sphere([s*17+2,278,46],1.6,1.6,1,ivory)
   pipe([[s*5,281,43],[s*19,286,39],[s*29,285,32]],[2,4,1],orc?black:oak)
   pipe([[0,257,41],[s*9,257,40],[s*14,258,37]],[1.4,1.6,.3],hide)
   pipe([[s*36,301,14],[s*26,303,33],[s*11,293,41],[s*5,289,41]],[12,11,6,.5],orc?iron:'d8dbe8/h')
   if(!orc){
    pipe([[s*33,299,15],[s*38,269,23],[s*34,245,28],[s*46,229,18]],[10,9,8,.5],'e8e9f0/h')
    leaf([s*6,300,42],[s*38,314,22],7,jade)
   }
   spike([s*32,270,0],[s*76,294,-33],14,skin)
   if(orc)spike([s*18,249,34],[s*27,272,59],8,ivory)
   else feather([s*30,300,-14],[s*50,229,-56],18,ivory)
   pipe([[s*26,183,0],[s*66,154,10],[s*69,102,0]],[25,23,16],hide)
   block([s*69,99,3],31,24,43,iron,5)
   if(!orc){
    part('body.riderArm'+s)
    rod(O,[0,1,0],15,suit,9,12,0)
    part('body.riderCuff'+s)
    rod(O,[0,1,0],13,hide,9,10,0)
    rod([0,.68,0],[0,.80,0],12,bronze,9,12,0)
    part('body.riderHand'+s)
    sphere([0,0,-5],12,13,10,hide)
    for(let j=-1;j<=1;j++)pipe([[-10,j*8,0],[-5,j*8,8],[6,j*8,9],[9,j*8,3]],[4.2,4.6,4,3],'945531/l',6)
    pipe([[10,0,-6],[12,8,3],[6,10,10]],[5,5,3],hide,6)
    part('body.carry')
    continue
   }
   const hand=[s*63,209,39]
   rod([s*32,224,2],hand,15,suit)
   sphere(hand,14,15,16,skin)
   if(s>0)pipe([hand,[46,159,90],[31,149,150]],3,oak)
  }
  part('body.grip')
  at(orc?[-63,209,39]:O,()=>{
   if(orc){
    // The grip and the weighted loop meet at the moving knot.
    rod([0,-26,-5],[0,35,9],6,hide)
    const knot=[-6,52,17]
    pipe([[0,26,7],knot],5,oak)
    pipe([[0,-21,-4],[-28,-46,-35],[-22,-54,-70],[7,-27,-112]],4,hide)
    part('body.loop')
    pipe([knot,[-33,91,67],[-51,115,129],[-62,105,165],[-59,83,171],[-42,61,142],[-19,48,76],knot],[5,4,4,4,4,4,4,5],oak)
    sphere(knot,10,9,8,hide)
    sphere([-59,83,171],17,17,17,iron)
    ring([-59,83,171],16,3,bronze,90)
    part('body.grip')
   }else{
    rod([0,-17,0],[0,17,0],8,hide,9)
    for(const s of ss){
     rod([0,20*s,3],[0,29*s,4],8,gold,9)
     leaf([0,32*s,4],[0,71*s,-19],9,jade,X)
     pipe([O,[0,51*s,8],[0,88*s,-13],[0,107*s,-46]],[7,6,5,2],oak)
     part('body.riderCord'+s)
     rod(O,[0,1,0],1.8,ivory)
     part('body.grip')
    }
    part('body.riderAmmo')
    rod(O,[0,0,167],2.3,oak)
    spike([0,0,164],[0,0,193],8,silver)
    for(const s of ss)feather([0,0,12],[0,9*s,0],4,ivory)
   }
  },0,orc?23:0,orc?36:0)
 }
 // Keep the four foot sockets, but author each spine, skull, muzzle and tail separately.
 function lightWolf(){
  // Open ribbons leave negative space through the ribs and tail.
  const rim='d9fff6/e',glow='5cebd5/c',shade='298da0/c'
  part('body.torso')
  for(const s of ss){
   for(let j=0;j<4;j++){
    const x=(12+7*j)*s
    pipe([[x,136,102],[x*1.3,114,63],[x,72+j*12,19],[x*.87,78+j*10,-48],[x*.6,111-j*4,-91],[x*1.6,114-j*6,-139]],[2,12,7,7,4,.1],[glow,j%2?shade:rim,glow,j%2?glow:rim,glow],8,Z,.53)
   }
   for(const i of ss){
    part('body.hoof'+i+'_'+s)
    const x=s*24,z=i*65
    pipe([[x,102,z],[x,66,z-i*17],[x,39,z-22],[x,12,z+4],[x,9,z+23]],[12,11,7,9,2],[glow,shade,glow,rim])
    pipe([[x,90,z-12],[x,54,z-28],[x,11,z-13]],[6,3,.1],rim)
   }
   part('body.torso')
  }
  part('body.tail')
  for(let j=-2;j<=2;j++)pipe([[0,96,-70],[j*11,123,-110],[j*14,103+j*11,-153],[j*21,51+j*9,-182],[j*19,71,-221]],[5,8,6,4,.1],j%2?rim:glow,7)
  part('body.skull')
  pipe([[0,106,64],[0,147,92],[0,143,126],[0,126,159],[0,127,181]],[26,39,32,17,7],[shade,glow,glow,rim])
  for(const s of ss){
   spike([s*20,159,107],[s*44,201,83],15,glow)
   spike([s*24,165,118],[s*41,193,95],10,rim)
   sphere([s*19,146,143],9,6,7,'12405c/i')
   sphere([s*20,147,148],5,3,4,rim)
   pipe([[s*9,122,158],[s*6,119,171],[0,124,181]],[8,6,4],glow)
   sphere([0,128,180],8,5,6,'164660/i')
   pipe([[s*8,146,148],[s*27,153,134],[s*30,155,118]],[1,5,1],rim)
   for(let j=0;j<4;j++)feather([s*17,154-8*j,102],[s*(49+j*4),166-j*23,25],17,j%2?glow:rim)
  }
 }
 function wild(k){
  if(k===149)return lightWolf()
  const lynx=k===151, king=k===152, mink=k===90
  const coat=({90:'f0f4f9',151:'c48149',152:'333344'})[k]
  const tip=mink?'393143':king?'8c849d':ivory
  const h=mink?59:lynx?95:125
  const y=h+(mink?19:lynx?23:64)
  const w=mink?29:lynx?50:61
  const z=mink?129:lynx?123:109
  part('body.torso')
  // Slender ermine, low stalking cat, deep-chested pack leader.
  pipe([[0,h,-83],[0,h+6,-46],[0,h,0],[0,h+4,54],[0,y-12,z-16]],
   [w*.62,w*.9,w*(lynx?.78:.67),w*.99,w*.64],coat,12)
  sphere([0,h-w*.34,49],w*.77,w*.74,47,king?'625971':ivory)
  for(const s of ss)for(const i of ss){
   part('body.hoof'+i+'_'+s)
   const x=-s*(w*.64),l=i*71,foot=[x,13,l+(lynx?11*s:0)]
   const knee=[x,h*.6,l+(i===1?-13:18)], heel=[x,29,l+(i===1?-7:-19)]
   sphere([x,h*.87,l],w*.41,h*.38,w*.55,coat)
   pipe([[x,h*.9,l],knee,heel,foot],[w*.4,w*.34,w*.19,w*.21],[coat,coat,coat])
   sphere(foot,w*.39,13,lynx?30:23,tip)
   if(lynx)for(let j=-1;j<=1;j++)sphere(add(foot,[j*9,-3,17]),6,8,11,ivory)
  }
  part('body.tail')
  if(lynx){
   rod([0,h,-70],[8,h+15,-119],18,coat)
   sphere([9,h+17,-124],17,18,17,black)
  }else if(mink){
   pipe([[0,h,-70],[7,h,-118],[13,h+31,-165],[0,h+68,-192],[-22,h+72,-222]],[15,20,17,13,4],[coat,coat,coat,tip])
  }else{
   pipe([[0,h,-58],[22,h-13,-119],[44,h-38,-156],[39,h-55,-183],[10,h-50,-204]],[22,29,31,16,1],[coat,coat,coat,tip])
  }
  part('body.skull')
  sphere([0,y,z],w,w*.93,w,coat,12)
  const nose=z+w+(lynx?10:mink?20:46)
  pipe([[0,y-7,z+7],[0,y-14,z+w],[0,y-16,nose]],[w*.69,w*.43,lynx?15:12],king?'747382':ivory)
  sphere([0,y-9,nose],lynx?10:12,8,8,black)
  for(const s of ss){
   if(mink)sphere([s*23,y+18,z-4],12,12,9,'c3acaa')
   else{
    const apex=[s*w*.96,y+w*1.34,z-19]
    spike([s*w*.58,y+w*.46,z-6],apex,w*.43,lynx?black:coat)
    spike([s*w*.59,y+w*.48,z+10],add(apex,[-s*4,-11,8]),w*.26,tip)
    if(lynx)spike(apex,add(apex,[s*6,34,-9]),8,black)
   }
   const eye=[s*w*.54,y+w*.12,z+w*.8]
   sphere(eye,9,lynx?7:10,8,black)
   sphere(add(eye,[0,1,6]),4,5,4,king?fire:gold)
   if(!mink)for(let j=0;j<(king?6:3);j++){
    const root=[s*w*.51,y+9-j*10,z]
    feather(root,[s*(w+16+j*3),y-6-j*(king?20:16),z-22],king?24:14,king?j%2?'604f65':coat:j%2?tip:coat)
   }
   if(lynx){
    for(let j=0;j<3;j++)rod([s*(22+8*j),y+38-9*j,z+10],[s*(29+7*j),y+24-10*j,z+31],4,hide)
    for(let j=0;j<3;j++)rod([s*14,y-18,nose-4],[s*77,y-25+j*9,z+49],1.3,ivory)
    part('body.torso')
    for(let j=0;j<9;j++)sphere([s*(32+(j%3)*4),h+11+(j%3)*9,-64+15*j],6,6,9,hide)
    part('body.skull')
   }
  }
  if(king){
   part('body.torso')
   for(const s of ss)for(let j=0;j<5;j++)feather([s*27,h+33,54],[s*(71-j*5),h+24-j*11,-61-j*12],22,j%2?'651928':red)
   brooch([0,h-7,97],24,fire,gold)
  }
 }
 function spirit(k,y){
  // Only the ferryman and navigator have hulls. Accessories are bound to their moving joints.
  if(k!==120)drop('body.skiff')
  if(k===98){
   drop('30.skirt','50.cape','10.torso','20.torso')
   part('10.torso')
   lathe([[76,21,25],[113,49,38],[148,64,46],[173,43,37]],['b49e72/t','e8d3a8/t','fff3cd/t'],14)
   part('30.skirt')
   for(let j=0;j<12;j++){
    const a=j*PI/6,x=42*sin(a),z=38*cos(a)
    pipe([[x,129,z],[x*1.3,92,z*1.3],[x*1.5,54,z-22],[x*1.65,12+8*(j%3),z-76]],[17,20,11,.1],j%2?'eed9aa/t':'fff3c2/c')
   }
   part('50.cape')
   for(let j=-3;j<=3;j++)pipe([[j*12,160,-19],[j*22,127,-54],[j*26,92,-80],[j*36,69+4*j*j,-110]],[17,18,12,.3],'fff1c7/t')
   drop('body.tool');part('body.tool');ring([0,0,0],26,4,gold);sphere(O,14,14,14,'fff493/e')
   grip();rod([0,-31,0],[0,99,0],6,bronze)
   lamp([0,103,0],'fff179/e')
   part('body.skull')
   lathe([[y-45,63,44,0,-15],[y+2,69,56,0,-10],[y+39,56,51,0,-9],[y+66,28,30,0,-11],[y+74,8,13,0,-18]],['dad0aa/t','eadfb8/t','fff7d7/t','fff1c2/t'],12)
   for(const s of ss)pipe([[0,y+52,55],[s*42,y+20,51],[s*53,y-18,47],[s*33,y-67,49]],[7,10,9,2],'fff3c3/t')
   dye({'251c2a':'b49f6b','a87538':'fff0b8/e','211935':'b5984b'})
   for(const s of ss){
    sphere([s*16,y,59],6,9,6,'fff079/e')
    for(let j=0;j<4;j++)
     pipe([[s*26,y+9-j*14,-25],[s*57,y-j*18,-79],[s*(77+j*6),y+44-j*23,-119],[s*41,y+93-j*33,-156]],[16,19,11,1],j%2?'ffda72/c':'fff3c3/e')
   }
   part('body.torso')
   for(const s of ss)for(let j=0;j<4;j++)feather([s*19,127-j*13,0],[s*(50+13*j),41+j*8,-133],21,j%2?'dccb94':'fff3bd')
  }else if(k===113){
   drop('body.tool')
   part('body.tool')
   block([0,-11,0],54,47,46,hide,9)
   for(const s of ss){
    rod([0,-22,0],[s*17,32,s*13],7,ivory)
    sphere([s*17,32,s*13],11,9,10,ivory)
   }
   part('body.skull')
   sphere([0,y-2,46],35,39,19,'dbd3b5')
   for(const s of ss){
    sphere([s*15,y+2,61],11,12,7,black)
    sphere([s*15,y+1,67],5,6,4,'84ff91/e')
    pipe([[s*23,y+24,42],[s*48,y+69,1],[s*43,y+93,-42]],[9,6,1],ivory)
   }
   for(let j=-2;j<=2;j++)block([j*9,y-27,59],7,15,6,ivory,1)
  }else if(k===114){
   part('body.skull')
   dye({'254140':'523280','142037':'1c1439','90ffbc/e':'86ceff/e'})
   for(const s of ss)feather([s*29,y+22,-18],[s*70,y+57,-107],21,aqua)
   part('body.torso')
   for(let j=0;j<5;j++)feather([9,180-j*12,-39],[45+j*9,189-j*29,-162],22,j%2?'285664':'43877c')
  }else if(k===115){
   drop('body.skull','00.skull','body.grip')
   part('body.skull')
   at([0,y,0],()=>{
    portrait(0,k,true,true)
    sphere([0,9,-15],54,52,52,'2b2031/h')
    for(let j=-3;j<=3;j++)pipe([[13*j,9,40-Math.abs(j)*6],[13*j+9,35,47-Math.abs(j)*5],[15*j+9,55,21],[16*j-7,60,-23],[13*j-14,37,-62]],[1,11,16,17,8],j%2?'3f2c45/h':'2a2133/h')
    for(const s of ss){
     pipe([[s*48,14,17],[s*41,-19,34],[s*21,-44,46],[0,-51,48]],[8,7,10,11],'342331/h')
     pipe([[0,-19,62],[s*15,-21,58],[s*22,-29,51]],[2,4,.1],'33243a/h')
     for(let j=0;j<3;j++)pipe([[s*39,20-j*7,22],[s*53,15-j*12,-31],[s*(63+6*j),42-j*24,-80]],[6,19,1],j%2?'49304c/h':'2f2237/h')
    }
   })
   grip();rod([0,-38,0],[0,49,0],15,'daac7b');ring(O,16,4,red,90)
   part('body.torso')
   pipe([[0,86,-28],[49,169,-71],[103,257,-91],[94,310,-81]],[5,18,27,10],'9751d1/c')
   sphere([92,311,-76],28,37,24,'bb7ff6/c')
   pipe([[92,316,-53],[77,304,-51],[64,298,-56]],[9,8,2],'ba7de6/c')
   for(const s of ss)for(let j=-2;j<=2;j++)feather([s*38,165,j*14],[s*90,139+j*3,j*27],17,j%2?'937b89':'c8babc')
   for(let j=0;j<3;j++)pipe([[84,309,-87],[69+j*21,342,-108],[1+j*31,333,-153]],[8,12,1],'dab3ff/c')
   for(const s of ss)sphere([92+s*11,314,-55],4,6,4,'fff7ff/e')
  }else if(k===117){
   drop('body.tool');part('body.tool');sphere(O,21,32,23,'c6ffff/e')
   part('body.torso')
   for(const s of ss)for(let i=0;i<4;i++)
    pipe([[s*32,159,-20],[s*(73+i*8),154-i*22,-66],[s*104,212-i*34,-93],[s*85,267-i*32,-126]],[13,20,11,1],i%2?'4a519a':'98cfff/c')
   part('body.skull')
   ring([0,y+30,-46],92,5,'a6ecff/c')
  }else if(k===120){
   drop('body.skull','00.skull')
   part('body.skull')
   sphere([0,y,0],48,58,51,'947660')
   for(const s of ss){
    sphere([s*17,y+2,48],6,6,5,'f8cb51/e')
    for(let j=0;j<4;j++)pipe([[s*(13+j*8),y-17,39],[s*(14+j*8),y-56,61],[s*17,y-115+j*10,73]],[14,11,2],j%2?'7e828b':'b4b0a3')
   }
   at([0,y+41,0],()=>lathe([[-4,89],[0,96],[15,66],[51,33]],['b48d4f','634129',hide],14))
   part('body.skiff')
   for(const s of ss){
    rod([s*52,14,-72],[s*102,167,-62],5,bronze)
    rod([s*102,167,-62],[s*102,167,45],6,gold)
    lamp([s*102,116,40],'ffc552/e')
    pipe([[s*52,39,88],[s*52,56,136],[s*33,109,159]],[12,9,1],gold)
   }
   part('body.skull')
   ring([0,y+39,75],13,3,gold)
   part('body.skiff')
   // A hanging seine slung between the lights at the prow.
   for(const s of ss)for(let i=0;i<5;i++){
    const a=i*17,b=(i+1)*17
    for(let j=0;j<4;j++){
     const q=(x,n)=>[s*x,123+.005*x*x-25*n,48+n*18-n*n*1.2]
     rod(q(a,j),q(b,j+1),1.3,oak,5)
     rod(q(b,j),q(a,j+1),1.3,bronze,5)
    }
    rod([s*a,123+.005*a*a,48],[s*b,123+.005*b*b,48],3,oak,7)
   }
   for(const s of ss)rod([s*85,159,48],[s*102,167,45],4,oak)
  }
 }
 function warband(k,y){
  part('body.skull')
  if(k===95){
   // Bone club, leather binding and a deep fur mantle.
   grip();rod([0,-49,0],[0,111,0],16,ivory)
   for(const s of ss)sphere([s*15,111,0],22,22,23,ivory)
   part('body.grip')
   for(let j=0;j<3;j++)rod([0,42+j*13,0],[0,49+j*13,0],18,hide,9)
   part('20.torso')
   for(const s of ss){
    for(let j=-2;j<=2;j++)feather([s*49,179,14*j],[s*(119-6*Math.abs(j)),138+3*j,29*j],26,j%2?'967768':'dcc5aa')
    for(let j=0;j<3;j++)spike([s*(17+11*j),147+11*j,58-j*5],[s*(21+14*j),122+12*j,69-j*5],7,ivory)
   }
  }
  if(k===129){
   block([0,y+39,0],122,53,119,iron,17)
   block([0,y+23,54],133,14,17,bronze,3)
   for(const s of ss)pipe([[s*48,y+46,0],[s*92,y+44,2],[s*102,y+76,17]],[17,11,1],ivory)
  }
  if(k===132){
   grip()
   block([0,6,8],67,77,68,iron,12)
   for(let j=-1;j<=1;j++)spike([j*19,12,37],[j*25,9,84],11,silver)
   part('body.skull')
   for(let j=-2;j<=2;j++)pipe([[j*16,y+33,-19],[j*29,y+44,-58],[j*38,y-47,-86]],[17,22,9],'241c26')
   part('body.torso')
   for(const s of ss){
    block([s*77,153,3],78,54,102,'503c43/m',16)
    for(let j=-1;j<=1;j++)spike([s*85,171,j*27],[s*127,215,j*41],14,silver)
   }
   block([0,137,49],103,73,33,iron,10)
   for(const s of ss)for(let j=0;j<3;j++)pipe([[0,125-j*12,63],[s*43,132-j*12,52],[s*66,139-j*12,22],[s*56,142-j*12,-25]],[5,9,8,5],j%2?steel:iron)
   for(const s of ss)rod([s*46,164,69],[0,106,69],6,red)
  }
  if(k===133){
   part('body.skull')
   for(let j=-1;j<=1;j++)pipe([[j*17,y+44,-21],[j*19,y+43,-94],[j*15,y+21,-171]],[12,15,1],'302029')
   part('body.torso');rod([-47,178,49],[46,93,46],10,hide)
  }
  if(k===134){
   part('body.torso')
   for(const s of ss)for(let i=0;i<4;i++)feather([s*39,169,-37],[s*88,85-i*22,-79],22,i%2?'bf8862':'b24528')
   for(let i=0;i<4;i++)rod([61-i*24,173,51],[61-i*24,142,63],7,ivory)
   block([0,103,-66],117,110,56,hide,16)
   ring([0,121,-98],46,7,gold)
  }
  if(k===136){
   part('body.torso')
   for(const s of ss){
    for(let j=0;j<5;j++)feather([s*62,194,-24],[s*(133-j*9),124-j*22,-65],26,j%2?ivory:'bdb0a1')
    pipe([[s*74,171,5],[s*107,230,-4],[s*93,282,-36]],[17,13,1],ivory)
   }
   grip();haft(-70,153)
   sphere([0,148,0],25,26,24,ivory)
   for(const s of ss)spike([s*19,153,0],[s*44,199,-17],13,ivory)
  }
 }
 function beast(k){
  if([90,149,151,152].includes(k))return wild(k)
  const c='575568',light=ivory
  const h=110,y=h+57,w=52
  part('body.torso')
  sphere([0,h,0],w,w,109,c,12)
  sphere([0,h-18,23],w*.85,w*.77,81,light)
  for(const s of ss)for(const i of ss){
   part('body.hoof'+i+'_'+s)
   const x=-s*(w-10), foot=[x,16,i*74]
   pipe([[x,h,i*65],[x,48,i*68-14],foot],[w*.47,w*.34,w*.24],c)
   sphere(foot,w*.4,15,26,c)
   for(let j=-1;j<=1;j++)spike([x+j*9,17,i*74+16],[x+j*10,8,i*74+33],5,light)
  }
  part('body.tail')
  pipe([[0,h,-70],[4,h,-115],[25,h+19,-154],[59,h+61,-178],[58,h+96,-169]],[19,24,22,15,2],c)
  part('body.skull')
  rod([0,h,48],[0,y,107],w*.84,c)
  sphere([0,y,119],w,w,w,c,12)
  sphere([0,y-14,149],w*.69,w*.47,w*.8,light)
  sphere([0,y-6,147+w*.76],13,9,9,black)
  for(const s of ss){
   sphere([s*w*.55,y+6,119+w*.8],10,11,9,black)
   sphere([s*w*.56,y+8,124+w*.83],5,6,5,ivory)
   {
    spike([s*29,y+24,112],[s*47,y+71,94],19,c)
    spike([s*26,y+29,126],[s*41,y+59,107],10,light)
    for(let j=0;j<4;j++)feather([s*32,y+12-j*11,112],[s*(63-j*3),y-9-j*16,75],17,j%2?c:light)
    spike([s*19,y-22,171],[s*22,y-42,174],6,ivory)
   }
  }
  if(k===135){
   part('body.skull')
   pipe([[0,y-19,139],[0,y-21,185],[0,y-18,214]],[32,22,12],'92949a')
   sphere([0,y-11,214],12,9,9,black)
   rider(k)
  }
 }
 function leeches(){
  part('body.torso')
  sphere([0,39,0],84,38,54,'502137')
  for(let j=-2;j<=2;j++)rod([j*27,32,-25],[j*27,53,25],19,'772942')
  // The four outer tails bend with the gait, the raised jaws lunge together.
  for(const s of ss)for(const i of ss){
   part('body.hoof'+i+'_'+s)
   pipe([[0,49,0],[s*47,25,i*31],[s*79,18,i*88],[s*51,21,i*123]],[18,21,12,1],'64263e')
  }
  part('body.skull')
  for(let j=-1;j<=1;j++)at([j*54,0,0],()=>{
   const h=j===0?176:116
   for(let i=0;i<11;i++){
    const t=i/10,p=[sin(t*6)*22,h*t+27,t*t*120-42]
    sphere(p,26,26,30,i%2?'622441':'87354b')
   }
   at([-6,h+27,98],()=>{
    sphere(O,28,28,16,black)
    ring([0,0,7],26,6,red)
    for(let i=0;i<10;i++)at(O,()=>spike([0,23,13],[0,11,17],5,ivory),0,36*i)
   })
  },j*24)
 }
 function machine(k){
  special(32);drop('body.torso','body.stone','body.arm')
  const c=k===109?green:k===130?red:oak
  part('body.torso')
  block([0,73,0],173,35,232,hide,6)
  for(const s of ss){
   block([s*63,111,0],36,67,236,c,4)
   for(let i=-2;i<=2;i++)sphere([s*84,118,i*45],6,7,7,gold)
   for(const j of ss)block([s*61,116,j*79],45,72,15,iron,4)
  }
  for(const z of [-76,76])rod([-91,67,z],[91,67,z],13,iron)
  for(const s of ss){
   if(k===130){
    for(const z of [-82,67]){
     pipe([[s*71,111,z],[s*69,202,z],[0,251,z]],[12,11,10],hide)
     pipe([[s*65,167,z],[s*46,160,z],[s*25,125,z]],[7,7,6],iron)
    }
    for(let j=0;j<4;j++)block([s*59,204,-76+j*49],22,23,46,red,3)
    pipe([[0,247,-112],[s*38,227,-112],[s*76,199,-112]],[9,8,8],bronze)
    pipe([[0,245,-116],[0,245,105]],10,bronze)
    for(let j=0;j<5;j++)pipe([[s*15*j,242-j*10,-113],[s*15*j,242-j*10,98]],11,hide)
   }else if(k===91){
    block([s*85,106,0],9,69,77,green,3)
    for(let i=-1;i<=1;i++)spike([s*91,83,0],[s*91,129,i*25],7,gold)
    rod([s*65,146,-107],[s*65,146,103],7,oak)
   }else if(k===111){
    pipe([[s*56,144,75],[s*56,209,19],[s*56,214,-95]],10,bronze)
    block([s*62,164,-39],16,77,136,'303447/m',4)
   }
  }
  part('body.arm')
  if(k===109){
   block([0,148,0],123,84,139,bronze,12)
   for(const s of ss){
    block([s*62,161,0],10,71,80,'247fc5/e',2)
    for(let j=-1;j<=1;j++)block([s*68,161,30*j],7,74,6,iron,1)
   }
   at([0,179,-11],()=>{
    lathe([[0,51],[12,54],[18,48],[65,47],[72,51],[78,46],[86,28],[96,11]],[iron,gold,'2cbdff/e',iron,bronze,gold,iron],12)
    for(let j=0;j<8;j++)rod([47*sin(j*PI/4),15,47*cos(j*PI/4)],[47*sin(j*PI/4),68,47*cos(j*PI/4)],4,iron)
   })
   pipe([[0,166,0],[0,258,-23],[0,250,118],[0,195,166]],[16,13,11,6],iron)
   for(const p of [[0,258,-23],[0,250,118]])sphere(p,19,19,19,gold)
   rod([-33,246,111],[33,246,111],17,bronze,12)
   rod([0,195,166],[0,161,167],10,gold)
   for(const s of ss){
    pipe([[s*33,159,-57],[s*24,212,14],[s*12,245,91]],[11,9,7],bronze)
    pipe([[s*17,247,113],[s*14,199,163],[s*8,191,171]],[5,5,4],steel)
    pipe([[0,172,166],[s*25,156,169],[s*17,136,172]],[7,7,2],silver)
   }
   sphere([0,151,169],11,13,12,fire)
   for(const s of ss){
    block([s*62,161,0],9,77,25,ivory,2);block([s*62,161,0],9,26,78,ivory,2)
   }

  }else if(k===91){
   block([0,138,0],106,72,125,oak,8)
   // Keep the moving rivets separate from the cargo strapped over the rear axle.
   part('body.torso')
   sphere([0,174,-79],51,59,43,'dfa85b')
   rod([0,216,-79],[0,226,-79],30,hide,9)
   rod([0,225,-79],[0,241,-79],30,'fed887',8)
   for(let i=-2;i<=2;i++){
    const p=[i*14,259-(i*i)*4,-80+i*5]
    rod([0,225,-78],p,2,'d89217',5)
    spike(p,add(p,[i*6,27,0]),7,i%2?'ffbd27':'ffe985')
   }
   rod([-59,128,-103],[-59,311,-103],4,oak)
   at([-59,262,-103],()=>plaque([[0,0],[0,43],[71,24]],4,4,red,1))
   sphere([-59,315,-103],8,8,8,gold)
   part('body.arm')
   for(let j=-1;j<=1;j++){
    rod([j*29,156,8],[j*39,222,6],9,steel)
    rod([j*39,211,6],[j*39,223,6],16,iron,6)
   }
   for(let j=-1;j<=1;j++)block([0,95+j*24,114],149,21,28,steel,3)
  }else{
   rod([0,150,-115],[0,150,156],44,oak,12)
   for(const z of [-94,42,118])rod([0,150,z],[0,150,z+23],53,iron,12)
   if(k===130)for(const s of ss){
    pipe([[s*28,154,138],[s*73,170,169],[s*72,210,168],[s*39,218,155]],[18,15,11,2],ivory)
    spike([s*29,135,156],[s*46,139,225],15,silver)
   }else{
    rod([0,150,139],[0,150,176],52,bronze,10)
    rod([0,150,175],[0,150,196],45,iron,12)
    rod([0,150,196],[0,150,198],34,black,12)
    block([0,197,-33],119,77,126,iron,9)
    for(const s of ss){
     block([s*95,32,0],42,28,257,iron,5)
     for(let j=-5;j<=5;j++)block([s*101,29,j*22],45,32,17,steel,2)
    }
    for(const s of ss)for(let j=-4;j<=4;j++)
     block([s*98,102,j*25],44,19,21,iron,2)
   }
  }
 }
 function falcon(){
  sphere([0,32,5],21,32,24,oak)
  sphere([0,56,16],19,17,21,ivory)
  spike([0,54,29],[0,46,51],9,gold)
  for(const s of ss){
   sphere([s*10,59,32],4,5,4,black)
   for(let j=0;j<6;j++)feather([s*13,42,-j*3],[s*(113-9*j),98-j*12,-j*11],12,j%2?oak:hide)
   pipe([[s*12,31,1],[s*44,61,5],[s*97,93,0]],[15,11,2],oak)
   rod([s*8,23,6],[s*9,6,1],4,gold)
  }
 }
 function wings(broad=false){
  part('body.torso')
  for(const s of ss){
   const elbow=[s*(broad?139:122),broad?284:261,-64]
   for(let i=0;i<5;i++){
    const p=j=>[s*(56+j*(broad?37:31)),(broad?102:118)+12*j+4*j*j,-70-11*j]
    loft([[[s*28,149,-37],elbow,elbow],[p(i),add(p(i),[s*15,26,-9]),p(i+1)]],i%2?red:'712445',false,false)
    pipe([elbow,p(i)],[6,1],iron)
   }
   pipe([[s*22,146,-16],elbow,[s*(broad?247:218),broad?263:285,-126]],[17,11,1],black)
   spike(elbow,add(elbow,[s*17,42,8]),10,ivory)
  }
 }
 // Work from the card identity, not just the skeleton supplying the sockets.
 function uniform(k,y){
  const tabard=(cloth,edge,length,split=0)=>{
   part('30.skirt')
   for(const s of ss){
    const path=[[s*13,92,41],[s*15,74,49],[s*(18+split),length+6,56],[s*(18+split),length,56]]
    pipe(path,[14,17,17,16],[cloth,cloth,edge],7,Z,.19)
   }
  }
  const helm=(metal,trim,mask=false)=>{
   part('body.skull')
   at([0,y,0],()=>{
    lathe([[9,63,66],[14,65,68],[19,60,64],[30,59,60],[49,44,48],[60,20,23],[62,8,9]],
     [trim,metal,metal,tint(metal,1.25),metal,trim],14)
    for(const s of ss){
     pipe([[s*49,19,27],[s*50,-8,32],[s*36,-36,39]],[12,11,6],metal,7)
     pipe([[0,18,66],[s*24,19,60],[s*52,17,37]],[5,4,2],trim)
     if(mask){
      pipe([[0,4,62],[s*23,6,57],[s*45,8,40]],[7,6,4],black)
      for(let j=0;j<4;j++)rod([s*(5+j*8),-7,61-j*4],[s*(6+j*6),-39,51-j*3],3,iron)
     }
    }
    if(mask)lathe([[-48,15,22,0,25],[-36,35,31,0,24],[-8,49,45,0,12],[-4,44,42,0,12]],[metal,metal,trim],12)
    brooch([0,20,65],8,'3871cc',trim)
   })
  }
  const mantle=(dye,length,front)=>{
   part('10.torso')
   lathe([[142,53,43],[151,63,48],[167,54,43],[177,41,36]],[tint(dye,.71),dye,tint(dye,1.12)],14)
   for(const s of ss){
    pipe([[s*40,162,22],[s*49,147,34],[s*42,124,39],[s*30,front,42]],[16,16,12,2],dye,8,Z,.48)
    part('50.cape')
    for(let j=0;j<3;j++){
     const x=s*(15+j*18)
     pipe([[x*.62,158,-26],[x,135,-57],[x*1.3,97,-82],[x*1.55,length+j*9,-128+j*6]],
      [17,21,22,6],j%2?tint(dye,.79):dye,8,Z,.32)
    }
    part('10.torso')
   }
  }
  const shield=(face,trim,star)=>{
   drop('body.shield')
   part('body.shield')
   const shape=k===138?[[-53,69],[53,69],[50,-69],[-50,-69]]:k===140?[[0,96],[53,61],[43,-38],[0,-97],[-43,-38],[-53,61]]:[[-50,73],[0,84],[50,73],[47,-49],[0,-86],[-47,-49]]
   plaque(shape,10,17,trim,4)
   plaque(shape.map(([x,y])=>[.9*x,.92*y]),15,7,face,3)
   for(const s of ss){
    pipe([[s*14,0,0],[s*14,0,-14],[0,0,-14]],5,hide)
    if(star){
     leaf([0,8,23],[0,8+61*s,23],8,gold)
     leaf([0,8,23],[41*s,8,23],7,gold)
     if(k===140)for(const t of ss)leaf([0,8,23],[30*s,8+36*t,23],5,gold)
    }else if(k!==137)for(let j=0;j<3;j++)leaf([s*8,j*17-25,22],[s*36,j*17+2,22],8,gold)
   }
   if(k===137)lion([0,4,23],2.82)
   else brooch([0,8,24],13,star?'fff9ac':'f7a22e',gold)
  }
  if(k===89){
   drop('body.skull')
   part('body.skull')
   at([0,y,0],()=>{
    portrait(0,k,false,true)
    sphere([0,5,-14],52,54,50,'533328/h')
    lathe([[1,75,75],[6,74,75],[13,56,56],[34,52,53],[56,39,38],[67,12,12]],[iron,steel,iron,steel,silver],14)
    for(const s of ss)pipe([[s*44,6,25],[s*47,-20,21],[s*27,-47,33],[0,-51,38]],[6,6,4,4],hide)
   })
   tabard('214183/t',gold,46)
   part('10.torso')
   pipe([[-57,160,27],[-31,136,42],[13,113,47],[50,96,29]],7,hide)
  }
  if(k===92){
   mantle('553522/l',62,108)
   part('body.skull')
   lathe([[y+25,59,59],[y+30,62,62],[y+44,51,54],[y+63,21,20]],[bronze,iron,steel],10)
   for(const s of ss)rod([s*42,y+33,32],[s*30,y+55,14],6,bronze)
   part('20.torso')
   for(let j=-1;j<=1;j++)block([-88,152,24*j],56,38,24,iron,5)
  }
  if(k===107){
   part('body.skull')
   for(let j=-2;j<=2;j++){
    const x=j*18
    pipe([[x, y+22,31],[x+11,y+47,19],[x-8,y+67,-29],[x*1.4,y+46,-81],[x*1.8,y+24,-109]],[6,17,14,11,1],j%2?'d65f13/h':'b13d0f/h')
   }
   part('body.grip')
   rod([0,0,0],[0,25,0],10,hide)
   block([0,53,-34],22,20,29,iron,4)
   pipe([[0,57,-42],[0,75,-49],[0,72,-64]],[4,3,1],fire)
   part('body.skull')
   pipe([[-48,y+7,5],[-31,y+17,42],[0,y+21,57],[36,y+17,43],[50,y+6,1]],10,iron)
   tabard('803820/l',bronze,53)
  }
  if(k===93||k===145||k===150){
   drop('00.skull')
   part('body.skull')
   const hair=k===145?'dfe1ed/h':k===93?'d6a565/h':'523226/h'
   if(k!==150){
    sphere([0,y+23,-8],56,41,53,hair)
    for(const s of ss){
     pipe([[s*8,y+41,32],[s*27,y+32,49],[s*43,y+9,43],[s*40,y-31,41]],[10,14,8,1],hair)
     pipe([[s*23,y+32,-3],[s*39,y+19,-55],[s*69,y-17,-110],[s*95,y-27,-133]],[11,17,14,1],hair)
    }
   }
   for(const s of ss)for(let j=0;j<4;j++)
    pipe([[s*(10+j*9),y+42,16],[s*(23+j*7),y+34,-21],[s*(42+j*4),y-8,-33],[s*(48+j*8),y-63,-56-j*7]],[13,19,14,1],hair)
   if(k===93){
    pipe([[-49,y+9,21],[-24,y+16,53],[0,y+15,58],[25,y+16,53],[49,y+9,21]],5,'718542/t')
    tabard('626743/t',hide,49,9)
    part('10.torso')
    pipe([[-39,165,25],[-19,148,49],[19,123,48],[43,110,31]],8,hide)
    part('body.lower')
    lathe([[9,25],[16,24],[39,23],[44,22]],[bronze,hide,bronze],10)
   }
   if(k===145){
    mantle('536d38/t',36,110)
    part('body.skull')
    for(let i=0;i<3;i++)feather([-39,y+20,30],[-80-i*5,y+89-i*22,-12],10,i%2?ivory:oak)
    part('body.lower')
    lathe([[5,26],[12,28],[44,24],[54,24]],[bronze,'654023/l',bronze],10)
   }
   if(k===150){
    part('body.skull')
    lathe([[y+6,58,58],[y+16,60,57],[y+32,56,54],[y+51,23,27]],['3b4625/t',green,'735531/l'],12)
    part('body.upper')
    lathe([[0,19],[19,28],[43,33],[49,32],[56,29]],['404931/t','59633e/t',bronze,hide],10)
    tabard('694531/l',hide,35,4)
    part('10.torso')
    for(let j=-1;j<=1;j++)ring([43,111+j*4,35],23,3,oak,33)
   }
  }
  if(k===94||k===121||k===124){
   drop('20.torso','30.skirt','10.torso','50.cape')
   part('10.torso')
   const c=k===124?'3a5738/a':k===94?'4a2929/a':'7a1a30/t'
   lathe([[80,47,34],[95,51,39],[103,52,41],[135,61,43],[157,58,40],[177,32,27]],[iron,bronze,c,tint(c,1.25),c],12)
   for(const s of ss)for(let j=0;j<3;j++){
    const p=[s*(16+j*15),148,-3]
    pipe([p,[s*(22+j*13),132+j*6,40-j*4],[s*(12+j*10),101,42-j*3]],[12,9,1],k===94?fire:k===121?gold:'699c44/c')
   }
   tabard(c,bronze,55,10)
   if(k!==94){
    drop('body.skull')
    part('body.skull')
    at([0,y,0],()=>{
     const skin=k===121?'ae2935':'4c7050'
     sphere([0,-5,0],48,53,47,skin,12)
     for(const s of ss){
      spike([s*32,2,0],[s*81,31,-10],15,skin)
      pipe([[s*26,30,4],[s*49,59,-19],[s*39,80,-33]],[16,10,1],iron)
      pipe([[s*6,-3,48],[s*22,1,43],[s*32,9,34]],[1,6,1],k===121?'ffb051/e':'a7eb55/e')
      pipe([[0,-21,43],[s*15,-22,41],[s*28,-16,32]],[2,4,1],black)
      spike([s*15,-20,42],[s*18,-30,39],4,ivory)
     }
    })
   }
  }
  if(k===125){
   drop('30.skirt','50.cape')
   tabard('655961/t',iron,23)
   part('30.skirt')
   for(let j=-2;j<=2;j++){
    const x=j*23
    pipe([[x,101,34],[x,70,48],[x*1.3,29+Math.abs(j)*6,57],[x*1.4,8+j*j*4,66]],[13,15,14,2],['534c59/a','827882/a','423a46/a'],7,Z,.26)
    pipe([[x+6,91,45],[x-4,63,55],[x*1.3+6,41+j*j*4,63]],[2,2,.4],'ffb55f/c')
   }
   part('20.torso')
   for(const s of ss){
    block([s*75,147,0],79,49,94,'625867/a',11)
    pipe([[s*60,166,47],[s*79,152,49],[s*74,142,49],[s*94,128,43]],[1,3,2,.3],'251a25')
   }
  }
  if(k===127){
   drop('body.skull','20.torso','50.cape')
   part('body.skull')
   lathe([[y-57,58,46],[y-11,69,57],[y+21,59,55],[y+52,32,38],[y+69,4,10]],'332238/t',12)
   sphere([0,y-4,38],41,47,24,'130d20/i')
   for(const s of ss){
    pipe([[0,y+49,38],[s*45,y+4,47],[s*35,y-37,49],[s*18,y-65,43]],[4,6,5,2],gold)
    leaf([s*6,y-1,62],[s*25,y+6,57],3,fire)
   }
   mantle('4e2042/t',15,80)
   tabard('361e36/t',gold,17)
  }
  if(k===128){
   part('body.skull')
   for(const s of ss)pipe([[s*40,y+8,21],[s*86,y+27,14],[s*111,y+71,-21],[s*94,y+101,-66]],[19,16,9,1],iron)
   part('10.torso')
   for(const s of ss)pipe([[s*52,161,29],[s*29,135,47],[s*24,124,48],[0,100,47]],[7,4,6,1],fire)
   tabard('812029/t',iron,32)
  }
  if(k===129||k===133||k===134||k===136){
   if(k===129)tabard('452735/l',iron,43,6)
   if(k===133){
    drop('20.torso')
    mantle('67623b/t',64,127)
    part('body.skull')
    for(let j=-2;j<=2;j++)pipe([[j*13,y+40,-17],[j*18,y+42,-51],[j*23,y+14,-89],[j*27,y+5-j*6,-139]],[8,14,11,1],j%2?'302631/h':'241f26/h')
   }
   if(k===134){
    mantle('774024/l',51,118)
    part('body.skull')
    for(const s of ss)for(let j=0;j<4;j++)pipe([[s*34,y+28-j*9,-8],[s*49,y+18-j*12,-41],[s*35,y-6-j*15,-69],[s*46,y-2-j*14,-99]],[6,16,12,.3],'352434/h')
    part('20.torso')
    for(const s of ss)for(let j=0;j<5;j++)feather([s*41,176,-5-j*6],[s*(81+6*j),146+j*6,25-j*20],22,j%2?'f1dab4/h':'b2987a/h')
    part('10.torso')
    for(let j=-2;j<=2;j++)spike([j*13,142,50],[j*16,118+Math.abs(j)*6,57],6,ivory)
   }
   if(k===136)tabard('9c1a24/t',ivory,31)
  }
  if(k===137){
   shield('234270/a',gold,false)
   drop('body.skull','00.skull')
   part('body.skull')
   at([0,y,0],()=>{
    portrait(0,137,true,true)
    sphere([0,12,-14],54,49,52,'744120/h')
    for(const s of ss)for(let i=0;i<4;i++){
     const x=s*(11+12*i)
     pipe([[x,36,21],[x+6,31,44-i*5],[x+10,14-i*3,51-i*6],[x,19-i*6,46-i*5]],[14,16,10,3],i%2?'b06b2d/h':'c68646/h')
    }
   })
   for(let j=-3;j<=3;j++){
    const x=14*j
    pipe([[x,y+34,9],[x+7,y+55,23],[x+21,y+51,35],[x+27,y+27,36]],[11,15,13,3],j%2?'995324/h':'c38744/h')
   }
   tabard('30477d/t',gold,54,4)
  }
  if(k===138){
   drop('body.skull')
   part('body.skull')
   at([0,y,0],()=>{
    portrait(0,k,false,true)
    sphere([0,6,-16],48,49,49,'422725/h')
   })
   helm(iron,steel)
   shield('1c3465/a',gold,true)
   tabard('233970/t',steel,48,9)
  }
  if(k===139){
   drop('20.torso','body.skull','50.cape')
   part('body.skull')
   at([0,y,0],()=>{
    portrait(0,139,false,true)
    sphere([0,8,-14],55,54,53,'633629/h')
    lathe([[8,54,53],[18,60,59],[34,58,56],[55,40,42],[62,15,18]],['dbcbb3/t','fff4dc/t','eee8da/t','d8cebd/t'],14)
    for(const s of ss)pipe([[s*35,21,23],[s*44,3,36],[s*38,-39,31],[s*40,-71,11]],[12,8,9,1],'804628/h')
   })
   mantle('e8dbc7/t',19,95)
   tabard('fcf3e7/t',blue,23)
   part('10.torso')
   for(let j=0;j<3;j++)rod([33+j*10,86,44],[33+j*10,111,44],6,ivory)
  }
  if(k===140){
   drop('body.skull','00.skull')
   part('body.skull')
   sphere([0,y-3,0],51,45,55,iron)
   helm(steel,gold,true)
   shield('283b78/a',gold,true)
   tabard('ecebea/t',gold,27)
   part('10.torso')
   at([48,90,32],()=>lathe([[-15,14],[-10,11],[8,9],[12,3]],[bronze,gold,bronze],10))
  }
  if(k===141){
   drop('body.shield','body.skull','00.skull')
   part('body.skull')
   at([0,y,0],()=>{
    portrait(0,141,false,true)
    sphere([0,9,-8],52,53,47,'643229/h')
    for(let j=-2;j<=2;j++)pipe([[j*16,28,42-Math.abs(j)*6],[j*19,47,28],[j*18,53,-4],[j*15,31,-48]],[8,14,15,5],j%2?'773929/h':'944821/h')
    for(const s of ss)pipe([[s*41,-7,29],[s*33,-32,39],[s*18,-44,47],[0,-49,47]],[4,6,8,9],'562a22/h')
   })
   tabard('1b3986/t',gold,18)
   part('body.tool')
   rod([0,-26,0],[0,41,0],12,ivory)
   rod([0,1,0],[0,10,0],13,red)
   mantle('183378/t',51,98)
  }
  if(k===146){
   drop('50.cape')
   mantle('354322/t',31,97)
   dye({'cec3e6':'dbc581','f1e9ff':'dec480','e2d9f1':'d8b270','b7abbf':'b08752'})
   tabard('475239/t',gold,33)
   part('body.skull')
   for(const s of ss){
    for(let j=0;j<6;j++)sphere([s*(48-j*6),y+15-j*4,20-j*17],11,10,12,j%2?'ca9b54/h':'f4df91/h')
    pipe([[s*16,y-8,-65],[s*8,y-20,-88],[s*37,y-57,-123],[s*9,y-102,-154]],[9,16,13,1],'dbb066/h')
   }
  }
  if(k===153||k===155||k===157||k===160){
   drop('50.cape','20.torso')
   const c=({153:'456480/t',155:'242a4c/t',157:'414630/t',160:'522a51/t'})[k]
   if(k===153){
    // Uncovered ears and a wind-blown wool scarf instead of the flanker’s hat.
    part('10.torso')
    lathe([[141,48,39],[154,62,51],[165,59,49],[176,46,42]],['8b736c/t','c6ad95/t','f0d8bc/t'],14)
    pipe([[-45,152,28],[-17,127,48],[18,103,45],[55,90,24]],6,hide)
    block([52,92,30],36,38,30,hide,5)
    block([52,104,44],39,14,7,oak,3)
    part('50.cape')
    for(const s of ss)pipe([[21,165,-34],[43,162,-72],[54+s*16,157+s*12,-109],[88,137+s*18,-162]],[13,17,14,5],'c6ad95/t',7,Z,.42)
    part('body.upper')
    lathe([[0,20],[15,27],[49,32],[54,34],[59,32]],[c,c,ivory,c],10)
    part('body.lower')
    lathe([[6,23],[12,24],[46,21],[52,20]],[hide,'ccb297/t',hide],10)
    tabard(c,'cbb799/t',37,14)
   }else{
    mantle(c,k===157?74:22,122)
    part('body.upper')
    const plate=k===155?'2d3750/a':k===157?'8a8279/a':c
    for(let j=0;j<(k===160?1:3);j++){
     const h=7+j*15,w=32-j*3
     lathe([[h-6,w-6],[h,w],[h+10,w+2],[h+13,w+2]],[iron,plate,k===157?steel:bronze],10)
    }
    tabard(c,k===157?hide:gold,k===157?64:49,8)
   }
   if(k===153||k===157){
    dye({'873618':'a9968b','c9571c':'b9a59c','df7027':'e1d6cb'})
   }
   if(k===160){
    part('body.skull')
    for(const s of ss)pipe([[s*21,y+22,43],[s*38,y+17,28],[s*50,y-4,-9],[s*49,y-50,-49]],[5,9,16,1],'92503a/h')
   }
   if(k===155){
    part('body.skull')
    for(const s of ss)pipe([[s*55,y+47,1],[s*51,y-3,32],[s*24,y-47,39]],[2,2,1],oak)
   }
   if(k===160){
    part('10.torso')
    block([-52,90,41],46,35,29,hide,5)
    for(let j=-1;j<=1;j++)leaf([-51,104,47],[-53+16*j,136-6*Math.abs(j),53],7,'859641/t')
    for(const s of ss)block([-52,90,57],s<0?7:23,s<0?23:7,4,ivory,1)
   }
  }
  if(k===98||k===125){
   // Keep the locomotion sockets. Taper each articulated limb into floating
   // trails or detached basalt facets instead of carrying over metal boots.
   for(const s of ss){
    drop('40.leg'+s,'body.shin'+s)
    const x=-s*(k===98?36:49)
    part('body.shin'+s)
    if(k===98)pipe([[x*.7,96,1],[x,63,8],[x*1.3,36,-18]],[19,16,.1],'fff0b5/c')
    else spike([x*.88,83,10],[x*1.3,34,12],23,'504650/a',6)
    part('40.leg'+s)
    for(let j=-1;j<=1;j++){
     const p=[x+j*19,27+7*j,9+16*j]
     if(k===98)pipe([add(p,[0,22,6]),p,add(p,[14*s,-13,-31])],[1,6,.2],'ffe397/c')
     else block(p,13,15,14,'736879/a',4)
    }
   }
  }
  if(k===163){
   drop('body.shield')
   mantle('7c2531/t',38,104)
   part('body.grip')
   at([0,169,0],()=>{
    const edge=[[-57,55],[0,67],[57,55],[52,-49],[0,-60],[-52,-49]]
    plaque(edge,0,14,bronze,5)
    plaque(edge.map(([x,y])=>[x*.91,y*.91]),8,5,'222644/a',3)
    pipe([[24,31,13],[-5,27,14],[-24,9,14],[12,-9,13],[7,-23,13],[-21,-41,13]],[5,9,8,7,6,.2],gold)
    spike([11,28,14],[1,49,13],6,gold)
   },75)
   part('body.skull')
   lathe([[y+13,64,63],[y+19,66,66],[y+42,52,58],[y+57,25,34]],[bronze,iron,steel],12)
   for(const s of ss)pipe([[s*41,y+37,0],[s*62,y+63,-36],[s*57,y+79,-89]],[17,12,1],bronze)
   tabard('393044/t',bronze,35)
  }
 }
 function troop(k,b){
  const r=role[b]
  if(patterns[k]){
   troop(patterns[k],b)
   // Shared walking cycles, distinct silhouettes and field equipment.
   const cloth=({169:'952720',174:'c56426',177:'773e29',178:'e59e22',179:'8d3428',183:'203c83',184:'902920',185:'752532',187:'165599',188:'91431d',192:'493188',193:'3c3732',194:'bc3a1c',195:'862243',197:'654032',199:'b28a45',201:'35307a',203:'567c98',205:'342285',206:'19796b'})[k]
   dye({'174a9c':cloth,'393692':cloth,'bb3126':cloth,'771e25':cloth,'335c31':cloth,'435337':cloth,'734326':cloth,'a74b0e/g':gold,'8b491f':cloth,'244f5d':cloth})
   if(k===177||k===193){
    part('body.skull')
    for(const s of ss)pipe([[s*13,98,86],[s*21,101,110],[s*27,85,136]],[9,8,4],k===193?ivory:bronze)
   }else if(k===179){
    part('body.torso')
    for(const s of ss){block([s*60,170,-64],77,52,68,oak,6);block([s*60,171,-64],19,55,72,bronze,3)}
   }else if(k===187||k===205){
    part('body.skull')
    for(const s of ss)feather([s*21,243,116],[s*52,311,64],19,k===187?gold:ice)
   }else{
    part('body.torso')
    brooch([0,151,62],22,cloth,gold)
    if([169,185,197,203].includes(k))for(const s of ss)block([s*67,154,1],47,24,81,cloth,8)
    if([174,183,192,199].includes(k)){
     part('body.skull')
     for(let i=0;i<3;i++)feather([11,213,-6],[17+i*12,271-i*11,-46-i*9],15,i===1?gold:cloth)
    }
    if([184,194,195,206].includes(k))lamp([45,79,46],k===206?aqua:fire)
    if(k===188){part('body.carry');ring([-49,127,-44],30,6,gold)}
    if(k===201){part('body.grip');for(let i=-3;i<=3;i++)rod([0,20,0],[i*22,104-i*i*3,0],14,i%2?gold:cloth)}
   }
   return
  }
  if(k===123)return leeches()
  if(k===148){
   special(6)
   drop('body.carry','body.grip')
   dye({'f1e9e0':'e7e6e7','f5dccc':'ece1dc','e5bfaa':'d0c6c0','eee1d3':'dddfe9','174a9c':'335c31'})
   part('body.skull')
   for(const s of ss){
    pipe([[s*31,243,132],[s*17,236,152],[0,224,160]],[5,5,4],gold)
    for(let i=0;i<3;i++)feather([s*9,248-i*21,83],[s*34,260-i*24,36-i*6],16,'e5e6fa/h')
   }
   brooch([0,224,160],9,'47819a',gold)
   rider(k)
   return
  }
  if(k===143){
   special(6)
   part('body.carry')
   // Layered caparison and a swept helm for the solar heavy cavalry.
   for(const s of ss){
    for(let j=0;j<3;j++)pipe([[s*34,147-j*6,31-j*29],[s*59,124-j*4,30-j*33],[s*68,77-j*4,28-j*36],[s*67,39-j*4,6-j*41]],[13,21,24,6],j%2?'d9d7cb/t':'1d3994/t')
    pipe([[s*37,223,18],[s*68,225,6],[s*79,205,-19]],[17,26,15],steel)
    for(let j=0;j<4;j++)feather([s*31,296-j*6,7],[s*(77+5*j),354-j*13,-63-6*j],17,j%2?gold:ivory)
   }
   brooch([53,220,7],31,'ffa529',gold,75)
   for(const s of ss){
    pipe([[0,226,13],[s*44,221,6],[s*57,198,-32],[s*65,172,-139]],[19,22,29,8],'163580/t')
    for(let j=0;j<3;j++)feather([s*29,300,-6],[s*(67-j*6),334-j*11,-54],14,j===1?gold:ivory)
   }
   part('body.skull')
   for(const s of ss){
    for(let j=0;j<4;j++)pipe([[0,224-17*j,103-j*15],[s*37,208-17*j,107-j*14],[s*48,183-16*j,103-j*10]],[18,16,4],j%2?steel:silver)
    pipe([[0,242,146],[s*27,235,146],[s*39,222,124]],[9,9,5],gold)
   }
   for(const s of ss){
    pipe([[s*8,237,157],[s*39,229,145],[s*53,202,136],[s*50,180,112]],[6,14,11,3],silver)
    pipe([[0,247,144],[s*31,236,156],[s*52,221,120]],[3,7,5],gold)
   }
   pipe([[0,250,127],[0,237,154],[0,207,173],[0,193,185]],[17,16,8,2],steel)
   return
  }
  if(b===82||k===161||k===165)return special(82,k)
  if(b===6)return beast(k)
  if(b===32)return machine(k)
  if(b===50){
   special(50)
   dye({'604038':bronze,'8b491f':gold,'a74b0e/g':gold})
   part('body.torso')
   for(const s of ss)for(let j=0;j<3;j++)block([s*74,148+j*33,3],41,29,122,gold,8)
   part('body.torso')
   for(const s of ss){
    part('body.shin'+s)
    block([-s*53,69,37],49,46,22,iron,6)
    rod([-s*54,68,40],[-s*54,68,53],15,gold,8)
   }
   part('body.hand1')
   rod([-126,64,-55],[-126,64,156],11,oak)
   block([-126,64,126],91,79,97,gold,12)
   block([-126,64,172],75,59,18,iron,6)
   for(const s of ss)block([-126+s*29,64,119],10,91,106,bronze,4)
   return
  }
  // The quiver is normally baked into the torso. Only actual archers carry it.
  const muzzle={153:'ece0d2',155:'b85a2c',157:'c6c3bc',160:'b77342'}[k]
  actor(r,b,[93,145,146,150].includes(k),muzzle,true)
  const y=specs[r][2]
  const cap=(c,height=48)=>{
   part('body.skull')
   at([0,y+43,0],()=>lathe([[-6,95],[0,101],[8,87],[height,19],[height+2,6]],[hide,oak,c,bronze],14))
  }
  const crest=(c,n=3)=>{
   part('body.skull')
   for(let j=0;j<n;j++)feather([0,y+41,0],[0,y+110-13*j,-52-j*23],16,j%2?tint(c,.8):c)
  }
  const lance=(c,length)=>{
   grip();haft(-93,length,oak)
   spike([0,length-5,0],[0,length+62,0],17,c)
   for(const s of ss)spike([0,length-8,0],[s*18,length+21,0],6,gold)
   pipe([[0,length-16,0],[-23,length-29,0],[-51,length-28,-10]],[10,10,1],red)
  }
  const staff=(gem)=>{
   grip();haft(-95,126,hide)
   ring([0,128,0],29,5,gold)
   brooch([0,128,0],22,gem)
  }
  switch(k){
   case 89: lance(steel,158);break
   case 92:
    grip();haft(-82,99)
    pipe([[-86,69,0],[-38,94,0],[0,98,0],[37,94,0],[54,89,0]],[1,10,17,13,15],steel)
    part('body.skull');lamp([0,y+42,43],'ffe678/e');break
   case 93:
    lance(silver,131)
    part('body.spares')
    // Crossed leather sling with two broad, forked spearheads.
    for(const j of [-1,1]){
     const p=[55+j*22,251-j*9,-63]
     rod([-26,42,-55],p,5,oak)
     spike(p,add(p,[15,48,0]),12,silver)
     rod(p,add(p,[-4,-11,0]),8,gold)
     pipe([p,add(p,[6,-14,-5]),add(p,[18,-21,-7])],[6,7,1],red)
     rod([j*22-13,104,-54],[33+j*13,199,-65],9,hide)
    }
    break
   case 94:
    grip()
    for(const s of ss){
     part(s===1?'body.grip':'body.tool')
     for(let j=-1;j<=1;j++){
      const x=15*j
      pipe([[x,-14,13],[x*1.6,6,18],[x*1.2,33,9],[x*1.8+6,55-j*12,-4]],[6,14,10,.3],j?'f94518/c':'ffa02c/e')
     }
    }
    drop('body.skull','00.skull');part('body.skull')
    sphere([0,y,1],59,61,58,'af2827')
    for(const s of ss){
     spike([s*42,y+3,0],[s*98,y+29,-21],22,red)
     pipe([[s*25,y+37,0],[s*45,y+69,-3],[s*31,y+89,-21]],[17,11,1],iron)
     sphere([s*24,y,51],13,9,7,'ffdb58/e')
     spike([s*16,y-32,50],[s*22,y-16,66],6,ivory)
    }
    break
   case 95: break
   case 98: break
   case 107:
    drop('body.tool');grip()
    for(const [a,z,w,c] of [[-54,91,27,bronze],[-28,-16,31,iron],[48,63,31,iron],[87,110,34,gold],[110,112,25,black]])
     rod([0,21,a],[0,21,z],w,c,12)
    satchel(red);break
   case 113:
    grip()
    // Jointed bone gauntlet reaches for the soul. Fingers follow the wrist.
    for(let j=-1;j<=2;j++){
     const x=j*10-5
     pipe([[x,0,7],[x,13,21],[x*1.3,16,48],[x*1.45,10,62],[x*1.5,-3,65]],[6,5,4,3,2],ivory)
     sphere([x*1.3,16,48],5,5,5,ivory)
    }
    pipe([[0,-52,54],[-7,-22,48],[3,-7,37],[0,7,37]],[1,8,5,1],'7affa3/e')
    break
   case 114:
    drop('body.skull','00.skull')
    part('body.skull')
    sphere([0,y,3],54,60,48,'142037')
    for(const s of ss){
     pipe([[0,y+58,-7],[s*48,y+33,6],[s*55,y-19,2],[s*74,y-73,19]],[24,18,17,6],'254140')
     sphere([s*15,y,48],7,5,5,'90ffbc/e')
    }
    dye({'392e62':'31595e','2b243d/m':'18353f/m'});part('body.grip');for(const s of ss)leaf([0,s*36,0],[32,s*108,0],13,aqua);crest(aqua,2);break
   case 115: satchel('654265');part('body.grip');ring([0,153,0],25,5,aqua);break
   case 117: staff('33e7ee');cap('25414f');part('body.torso');rod([0,146,0],[0,172,0],73,'244f5d');break
   case 120: part('body.grip');ring([0,146,0],17,5,oak);break
   case 121:
    wings();grip()
    block([0,22,5],92,112,22,iron,10)
    for(const s of ss)rod([0,76,19],[s*41,17,19],6,gold)
    brooch([0,29,22],23,'ef2032',gold)
    dye({'292637/m':'641326/m'});break
   case 124:
    wings(true);grip()
    for(const s of ss)pipe([[0,0,0],[s*34,43,0],[s*49,86,0],[s*17,134,0]],[6,10,16,1],'b7e646/c')
    part('body.skull')
    for(const s of ss)pipe([[s*39,y+20,5],[s*74,y+69,-31],[s*53,y+98,-49]],[17,13,1],hide)
    break
   case 125:
    dye({'871b2d':'4b3c4c','292637/m':steel})
    grip()
    for(const s of ss){
     part(s===1?'body.grip':'body.tool')
     for(let j=-1;j<=1;j++)pipe([[j*13,-13,12],[j*14,6,19],[j*13,28,10]],[9,8,5],'605865/a',6)
    }
    break
   case 127:
    grip();haft(-103,144)
    rod([-69,124,0],[69,124,0],4,gold)
    for(const s of ss){
     for(const d of ss)rod([s*57,124,0],[s*57,77,d*25],2,gold)
     at([s*57,71,0],()=>lathe([[-8,12],[0,23],[7,30]],bronze,9))
    }
    part('body.torso')
    for(const s of ss)feather([s*43,145,-21],[s*105,7,-102],52,'593452')
    break
   case 128:
    wings();part('body.skull')
    for(let j=-2;j<=2;j++)spike([j*20,y+40,19],[j*29,y+113-18*Math.abs(j),-23],15,j%2?fire:gold)
    break
   case 129: grip();haft(-59,107);at([0,83,0],()=>scale(.91,.81,.9,()=>axeBlade(1,steel,silver)));break
   case 132: dye({'771e25':'3f414d/m','473437/m':'652428'});part('body.torso');for(const s of ss)spike([s*78,145,0],[s*129,181,0],24,steel);break
   case 133: lance(iron,160);dye({'6d382b':green});break
   case 134: grip();horn();break
   case 136:
    banner(red);crest(red,4)
    part('body.skull')
    for(const s of ss)pipe([[s*27,y-20,47],[s*37,y-48,42],[s*19,y-79,53]],[12,16,4],'352635')
    break
   case 137: dye({'f8f0e0':blue,'e6dfd3/m':steel});break
   case 138: lance(silver,187);crest(red,2);break
   case 139:
    satchel(red,true);staff('42c990')
    drop('body.shield');part('body.shield')
    block(O,72,62,41,red,8)
    for(const s of ss){block([0,0,s*21],16,49,6,ivory,1);block([0,0,s*21],51,16,6,ivory,1)}
    dye({'1f4095':ivory,'e8ecfa/m':'eee5d9/m'});break
   case 140: break // Keep the knight's sword. Bell hangs from the belt.
   case 141:
    grip()
    rod([0,11,0],[0,12,46],6,hide,9,4)
    sphere([0,12,46],4,4,5,hide)
    banner(blue)
    break
   case 145: grip();at([0,16,0],falcon,0,0,32);break
   case 146:
    grip()
    dye({'392e62':green,'2b243d/m':hide,'362943':'68482f','261e3a':'263823','796499/t':'98a052/t','aca4cb/m':'c79750/m'})
    rod([0,-18,0],[0,26,0],7,hide)
    rod([-22,-16,16],[-22,23,16],7,hide)
    rod([-22,22,16],[0,24,21],6,bronze)
    for(const [a,z,w,c] of [[-31,-22,11,iron],[-22,20,13,hide],[19,62,17,bronze],[59,69,21,gold],[69,72,16,ice]])
     rod([0,27,a],[0,27,z],w,c,12)
    part('body.skull')
    lathe([[y+16,58,59],[y+22,57,58],[y+26,56,56]],[hide,gold],14)
    for(const s of ss)pipe([[s*14,y+44,13],[s*24,y+23,-39],[s*36,y-21,-63],[s*18,y-43,-96]],[13,20,13,1],'dbad64/h')
    break
   case 150:
    satchel(hide);grip()
    for(const s of ss)at(O,()=>{
     ring([0,-38,0],37,5,steel)
     for(let j=-2;j<=2;j++)spike([j*12,-69+2*j*j,0],[j*10,-49+2*j*j,4],6,ivory)
    },s*23)
    break
   case 153:
    grip();haft(-26,24);ring([0,39,0],26,4,gold);brooch([0,39,0],19,'58deff',silver);dye({'9a2528':'355772','393445':'416b80'})
    part('body.torso');rod([0,157,0],[0,178,0],58,'426d93')
    break
   case 155: cap('734326',36);dye({'bb3126':'233963'});break
   case 157:
    dye({'9a2528':'435337','252939/m':hide})
    part('body.skull');feather([0,y+13,-37],[0,y-38,-134],33,green);satchel(green);break
   case 96: case 158: break
   case 160:
    satchel(red,true);dye({'bb3126':'693062','292334/m':'352648'});break
   case 163: grip();haft(-78,230,oak,8);spike([0,226,0],[0,252,0],10,silver);dye({'393692':'292942','97b3d8/m':'5e6178/m'});break
   default:throw Error('unsculpted troop '+k)
  }
  uniform(k,y)
  if([96,155,157,158,160].includes(k))foxKit(k,y,{drop,sphere,leaf,spike,feather,brooch,ring,scale})
  if([98,113,114,115,117,120].includes(k))spirit(k,y)
  if([95,129,132,133,134,136].includes(k))warband(k,y)
 }
 for(const [key,base] of Object.entries(variants))pack('v'+key,flush=>{troop(+key,base);flush()})
 pack('rack',flush=>{
  for(const [key,base] of Object.entries(rack)){
   const k=+key
   weapon(base)
   if(k===99||k===164){
    drop('weapon.grip');part('weapon.grip')
    haft(-120,118,oak,9)
    const h=k===99?46:88
    block([0,109,0],146,h,h,k===99?oak:iron,9)
    for(const s of ss)block([s*51,109,0],13,h+6,h+6,k===99?iron:bronze,3)
    if(k===164)brooch([0,109,46],24,'ff9a33')
   }else{
    part('weapon.grip')
    if(k===171||k===181){
     for(const s of ss)pipe([[0,137,0],[s*23,160,0],[s*43,152,0],[s*46,128,0]],[10,10,7,1],k===171?iron:gold)
     if(k===181)for(let i=0;i<3;i++)feather([0,136,0],[34+i*16,79-i*7,0],14,red)
    }
    if(k===104){dye({'8b491f':iron,'a74b0e/g':silver});at([0,100,0],()=>scale(.8,.76,.8,()=>axeBlade(-1,steel,silver)))}
    if(k===116){
     drop('weapon.grip');part('weapon.grip')
     haft(-126,153,'433449',8)
     pipe([[0,126,0],[0,174,0],[-34,184,0],[-64,157,0],[-64,142,0]],[9,8,8,6,5],bronze)
     at([-64,105,0],()=>lathe([[-33,38],[-24,39],[-18,29],[16,23],[28,16],[35,6]],[gold,bronze,iron,bronze,gold],10))
     sphere([-64,69,0],9,11,9,aqua)
     const curve=[[-9,151,18],[24,159,19],[55,151,16],[83,128,12],[101,103,7],[107,79,.1]]
     loft(curve.map(([x,y,w])=>[[x,y-w,0],[x,y-w*.33,6],[x,y+w,0],[x,y-w*.33,-6]]),
      (j,i)=>i===0||i===3?silver:iron)
     pipe([[0,149,0],[14,183,0],[29,191,0]],[11,7,1],silver)
    }
    if(k===122){dye({'8b491f':'841728'});for(const s of ss)spike([s*44,14,0],[s*64,21,52],10,red);brooch([0,17,69],14,'ff2547')}
    if(k===147){dye({'ae5b21':green});for(const s of ss)feather([0,s*54,0],[27,s*119,0],9,jade)}
    if(k===159){dye({'ffb51a/g':silver,'a74b0e/g':iron});for(const s of ss)leaf([0,23,0],[s*38,48,4],10,ice)}
    if(k===162){dye({'8b491f':'4a72b1/m','ffb51a/g':silver});for(const s of ss)for(let i=0;i<3;i++)spike([4,s*(41+i*23),0],[35,s*(67+i*18),0],11,ice)}
   }
   flush('w'+k)
  }
 })
}
