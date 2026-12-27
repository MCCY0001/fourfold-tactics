// Expansion troops use the original bevel, pigment and ambient-occlusion bake.
// Limbs, head and hand props belong to their actual animation sockets.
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
export function expansion({pack,variants,rack,actor,special,weapon,role,part,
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
  pipe([[0,-25,0],[0,13,0],[14,48,0],[48,68,0],[86,74,0]],[5,10,16,24,35],ivory,12)
  rod([74,72,0],[91,75,0],37,gold,12)
  rod([91,75,0],[94,76,0],29,hide,12)
  ring([0,-13,0],10,3,bronze)
 }
 function rider(k){
  const orc=k===135,skin=orc?'8ba819':'f8be7d',suit=orc?hide:green
  part('body.carry')
  block([0,168,-9],112,23,86,oak,8)
  sphere([0,207,-7],47,51,34,suit)
  sphere([0,274,0],44,44,43,skin)
  sphere([0,293,-7],49,31,45,orc?iron:'f9ecce')
  for(const s of ss){
   sphere([s*18,276,38],6,8,6,black)
   spike([s*32,270,0],[s*76,294,-33],14,skin)
   if(orc)spike([s*18,249,34],[s*27,272,59],8,ivory)
   else feather([s*30,300,-14],[s*50,229,-56],18,ivory)
   pipe([[s*26,183,0],[s*66,154,10],[s*69,102,0]],[25,23,16],hide)
   block([s*69,99,3],31,24,43,iron,5)
   if(!orc){
    part('body.riderArm'+s)
    rod(O,[0,1,0],13,suit)
    part('body.riderHand'+s)
    sphere(O,14,15,16,skin)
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
    haft(-99,109,hide);spike([0,102,0],[0,163,5],17,silver)
    for(let j=-2;j<=2;j++)ring([j*6,-31,0],38,3,'ceaa7a',90)
   }else{
    for(const s of ss){
     pipe([O,[0,51*s,8],[0,88*s,-13],[0,107*s,-46]],[7,6,5,2],oak)
     part('body.riderCord'+s)
     rod(O,[0,1,0],1.8,ivory)
     part('body.grip')
    }
    part('body.riderAmmo')
    rod(O,[0,0,167],3,hide)
    spike([0,0,164],[0,0,193],8,silver)
    for(const s of ss)feather([0,0,12],[0,9*s,0],4,ivory)
   }
  },0,orc?23:0,orc?36:0)
 }
 // Keep the four foot sockets, but author each spine, skull, muzzle and tail separately.
 function wild(k){
  const fox=k===96, cub=k===149, lynx=k===151, king=k===152, mink=k===90
  const coat=({90:'f0f4f9',96:'d46524',149:'62d7bd/c',151:'c48149',152:'333344'})[k]
  const tip=mink?'393143':king?'8c849d':ivory
  const h=mink?59:lynx?95:cub?87:fox?104:125
  const y=h+(mink?19:lynx?23:cub?38:fox?42:64)
  const w=mink?29:cub?43:fox?40:lynx?50:61
  const z=mink?129:lynx?123:109
  part('body.torso')
  // Slender ermine, low stalking cat, narrow courier, deep-chested pack leader.
  pipe([[0,h,-83],[0,h+6,-46],[0,h,0],[0,h+4,54],[0,y-12,z-16]],
   [w*.62,w*.9,w*(lynx?.78:.67),w*.99,w*.64],coat,12)
  sphere([0,h-w*.34,49],w*.77,w*.74,47,king?'625971':ivory)
  for(const s of ss)for(const i of ss){
   part('body.hoof'+i+'_'+s)
   const x=-s*(w*.64),l=i*71,foot=[x,13,l+(lynx?11*s:0)]
   const knee=[x,h*.6,l+(i===1?-13:18)], heel=[x,29,l+(i===1?-7:-19)]
   sphere([x,h*.87,l],w*.41,h*.38,w*.55,coat)
   pipe([[x,h*.9,l],knee,heel,foot],[w*.4,w*.34,w*.19,w*.21],[coat,coat,fox?iron:coat])
   sphere(foot,w*.39,13,lynx?30:23,fox?iron:tip)
   if(lynx)for(let j=-1;j<=1;j++)sphere(add(foot,[j*9,-3,17]),6,8,11,ivory)
  }
  part('body.tail')
  if(lynx){
   rod([0,h,-70],[8,h+15,-119],18,coat)
   sphere([9,h+17,-124],17,18,17,black)
  }else if(fox){
   pipe([[0,h,-60],[15,h-9,-114],[51,h+15,-147],[72,h+68,-157],[62,h+106,-143],[34,h+140,-130]],
    [18,34,44,40,26,1],[coat,coat,coat,ivory,ivory])
  }else if(mink){
   pipe([[0,h,-70],[7,h,-118],[13,h+31,-165],[0,h+68,-192],[-22,h+72,-222]],[15,20,17,13,4],[coat,coat,coat,tip])
  }else{
   pipe([[0,h,-58],[22,h-13,-119],[44,h-38,-156],[39,h-55,-183],[10,h-50,-204]],[22,29,31,16,1],[coat,coat,coat,tip])
  }
  part('body.skull')
  sphere([0,y,z],w,w*.93,w,coat,12)
  const nose=z+w+(lynx?10:cub?15:mink?20:fox?38:46)
  pipe([[0,y-7,z+7],[0,y-14,z+w],[0,y-16,nose]],[w*.69,w*.43,lynx?15:12],king?'747382':ivory)
  sphere([0,y-9,nose],lynx?10:12,8,8,black)
  for(const s of ss){
   if(mink)sphere([s*23,y+18,z-4],12,12,9,'c3acaa')
   else{
    const apex=[s*w*.96,y+w*(fox?1.89:1.34),z-19]
    spike([s*w*.58,y+w*.46,z-6],apex,w*.43,lynx?black:coat)
    spike([s*w*.59,y+w*.48,z+10],add(apex,[-s*4,-11,8]),w*.26,fox?iron:tip)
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
  if(fox){
   block([0,y-48,nose],94,57,7,'b32431',3)
   for(const s of ss)rod([s*44,y-23,nose+5],[0,y-53,nose+5],2,'64182b')
   brooch([0,y-51,nose+6],10,'dc3828',gold)
   part('body.torso')
   for(const s of ss){
    pipe([[0,h+39,29],[s*37,h+16,14],[s*42,h,-6],[s*39,h-26,-13]],[7,7,7,7],hide)
    block([s*43,h,-31],27,57,69,hide,7)
    block([s*55,h+10,-31],10,31,73,oak,4)
    block([s*62,h,-31],6,19,14,gold,2)
    rod([s*40,h+29,-73],[s*40,h+40,-2],10,ivory,8)
    rod([s*40,h+33,-43],[s*40,h+35,-34],11,red,8)
   }
  }
  if(king){
   part('body.torso')
   for(const s of ss)for(let j=0;j<5;j++)feather([s*27,h+33,54],[s*(71-j*5),h+24-j*11,-61-j*12],22,j%2?'651928':red)
   brooch([0,h-7,97],24,fire,gold)
  }
  if(cub){
   part('body.torso')
   for(let j=0;j<5;j++)leaf([0,h+17,48-j*25],[j%2?36:-36,h+68-j*6,6-j*24],13,'d9f383/c')
  }
 }
 function spirit(k,y){
  // Only the ferryman and navigator have hulls. Accessories are bound to their moving joints.
  if(k!==120)drop('body.skiff')
  if(k===98){
   drop('body.tool');part('body.tool');ring([0,0,0],26,4,gold);sphere(O,14,14,14,'fff493/e')
   grip();rod([0,-31,0],[0,99,0],6,bronze)
   lamp([0,103,0],'fff179/e')
   part('body.skull')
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
   sphere([0,y,0],49,57,51,'aa929f')
   pipe([[-26,y-18,39],[0,y-39,54],[26,y-18,39]],[10,16,10],'3e2a46')
   spike([0,y-24,39],[0,y-72,51],17,'372136')
   rod([0,y+7,47],[0,y-10,56],6,'dbabb5')
   for(const s of ss)rod([s*6,y+10,50],[s*33,y+15,41],5,'251b32')
   sphere([0,y+18,-12],55,49,51,'27203b')
   for(const s of ss){
    sphere([s*20,y,46],8,4,5,'df90ff/e')
    for(let j=0;j<4;j++)pipe([[s*38,y+29-j*9,16],[s*54,y+12-j*12,-34],[s*59,y+64-j*20,-105]],[12,16,1],'34263e')
   }
   grip();rod([0,-38,0],[0,49,0],15,'daac7b');ring(O,16,4,red,90)
   part('body.torso')
   pipe([[0,86,-28],[49,169,-71],[103,257,-91],[94,310,-81]],[5,18,27,10],'9751d1/c')
   sphere([92,311,-76],28,37,24,'bb7ff6/c')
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
  }
 }
 function warband(k,y){
  part('body.skull')
  if(k===95){
   // Bone club and a wolf-pelt hood.
   grip();rod([0,-49,0],[0,111,0],16,ivory)
   for(const s of ss)sphere([s*15,111,0],22,22,23,ivory)
   part('body.skull')
   sphere([0,y+52,-4],65,42,64,'5b4c43')
   sphere([0,y+44,48],37,24,46,'c5afa2')
   for(const s of ss){
    spike([s*34,y+58,-5],[s*55,y+106,-26],19,hide)
    for(let j=0;j<4;j++)feather([s*41,y+46-j*9,-9],[s*(64+j*8),y-60-j*17,-16-j*8],21,j%2?'8b7561':'54453d')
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
  if([90,96,149,151,152].includes(k))return wild(k)
  const dragon=k===161||k===165
  const c=({135:'575568',161:'a1dcff',165:'2474bb'})[k]
  const light=dragon?(k===161?ice:gold):ivory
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
  if(dragon){
   part('body.torso')
   for(const s of ss)for(let i=0;i<5;i++)
    feather([s*31,h+18,42],[s*(66+9*i),h+36+i*18,-111+i*25],22,i%2?light:c)
  }
  part('body.skull')
  rod([0,h,48],[0,y,107],w*.84,c)
  sphere([0,y,119],w,w,w,c,12)
  sphere([0,y-14,149],w*.69,w*.47,w*.8,dragon?c:light)
  sphere([0,y-6,147+w*.76],13,9,9,black)
  for(const s of ss){
   sphere([s*w*.55,y+6,119+w*.8],10,11,9,black)
   sphere([s*w*.56,y+8,124+w*.83],5,6,5,dragon?ice:ivory)
   {
    spike([s*29,y+24,112],[s*47,y+71,dragon?41:94],19,dragon?light:c)
    spike([s*26,y+29,126],[s*41,y+59,107],10,light)
    for(let j=0;j<4;j++)feather([s*32,y+12-j*11,112],[s*(63-j*3),y-9-j*16,75],17,j%2?c:light)
    spike([s*19,y-22,171],[s*22,y-42,174],6,ivory)
   }
  }
  if(k===165){
   rod([0,h+21,63],[0,h+40,79],56,bronze)
   brooch([0,h+6,112],21,'ffc943')
   for(const s of ss)spike([s*28,y+26,106],[s*46,y+74,46],21,gold)
   part('body.torso')
   // An insulated sling and the dragon's last ember.
   sphere([0,h+46,-17],29,39,28,'ffae24/e')
   for(const s of ss)pipe([[0,h+22,-48],[s*32,h+39,-21],[0,h+26,17]],[8,7,8],bronze)
   part('body.skull')
   for(const s of ss)for(let j=0;j<3;j++)spike([s*32,y+4,99-j*14],[s*49,y+48-j*17,23-j*13],18,steel)
  }
  if(k===135){
   part('body.skull')
   pipe([[0,y-19,139],[0,y-21,185],[0,y-18,214]],[32,22,12],'92949a')
   sphere([0,y-11,214],12,9,9,black)
   rider(k)
  }
  if(dragon){
   part('body.skull')
   for(const s of ss){
    pipe([[s*21,y+21,131],[s*33,y+68,98],[s*42,y+104,46]],[12,14,1],k===161?ice:gold)
    spike([s*26,y-29,168],[s*30,y-61,168],8,ivory)
   }
   part('body.torso')
   for(let j=0;j<5;j++)spike([0,h+24,58-j*25],[0,h+83-j*5,38-j*26],14,light)
   for(const s of ss){
    const apex=[s*(k===161?133:113),h+(k===161?102:146),-43]
    for(let j=0;j<5;j++){
     const a=[s*(66+16*j),h-17+j*9,-121+7*j]
     const b=add(a,[s*16,9,7])
     loft([[[s*27,h+21,36],apex,apex],[a,add(a,[0,11,0]),b]],k===161?'6babe3':'987144',false,false)
     rod(apex,a,4,light)
    }
   }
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
  part('body.arm')
  if(k===109){
   block([0,148,0],123,84,139,bronze,12)
   for(const s of ss){
    block([s*62,161,0],10,71,80,'247fc5/e',2)
    for(let j=-1;j<=1;j++)block([s*68,161,30*j],7,74,6,iron,1)
   }
   pipe([[0,166,0],[0,258,-23],[0,250,118],[0,195,166]],[16,13,11,6],iron)
   for(const p of [[0,258,-23],[0,250,118]])sphere(p,19,19,19,gold)
   spike([0,200,160],[0,173,176],9,fire)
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
 function wings(){
  part('body.torso')
  for(const s of ss){
   const elbow=[s*122,261,-64]
   for(let i=0;i<5;i++){
    const p=j=>[s*(56+j*31),118+12*j+4*j*j,-70-11*j]
    loft([[[s*28,149,-37],elbow,elbow],[p(i),add(p(i),[s*15,26,-9]),p(i+1)]],i%2?red:'712445',false,false)
    pipe([elbow,p(i)],[6,1],iron)
   }
   pipe([[s*22,146,-16],elbow,[s*218,285,-126]],[17,11,1],black)
   spike(elbow,add(elbow,[s*17,42,8]),10,ivory)
  }
 }
 function dragon(k){
  special(82)
  const [dark,mid,edge,glow]=k===167?['2e2453','6643a2','c4a6ff','ab9bff/e']:
   k===97?['822720','cc5831','ffd588','ff8e32/e']:['6a3714','d97917','ffd651','ffcd39/e']
  const map={}
  for(const p of pieces)for(const f of p.faces){
   const c=f.color,h=c.slice(0,6)
   const [r,g,b]=h.match(/../g).map(n=>parseInt(n,16))
   if(b>r+8)map[c]=c.includes('/e')||c.includes('/c')?glow:(r>140?edge:g>115?mid:dark)+c.slice(6)
  }
  dye(map)
  part('body.skull')
  for(const s of ss){
   if(k===167)pipe([[s*21,248,97],[s*48,310,80],[s*70,279,31],[s*86,351,65]],[13,10,9,1],glow)
   if(k===168)for(let i=0;i<4;i++)spike([s*i*11,242,124],[s*i*19,338-i*20,67-i*12],17,i%2?gold:fire)
   if(k===97)leaf([s*13,211,157],[s*60,199,116],14,ivory)
  }
 }
 function troop(k,b){
  const r=role[b]
  if(k===123)return leeches()
  if(k===148){special(6);drop('body.carry','body.grip');rider(k);return}
  if(k===143){special(6);banner(blue);part('body.carry');brooch([53,220,7],31,'ffa529',gold,75);return}
  if(b===6)return beast(k)
  if(b===32)return machine(k)
  if(b===82)return dragon(k)
  if(b===50){
   special(50)
   dye({'604038':bronze,'8b491f':gold,'a74b0e/g':gold})
   part('body.torso')
   for(const s of ss)for(let j=0;j<3;j++)block([s*74,148+j*33,3],41,29,122,gold,8)
   part('body.hand1')
   rod([-126,64,-55],[-126,64,156],11,oak)
   block([-126,64,126],91,79,97,gold,12)
   block([-126,64,172],75,59,18,iron,6)
   for(const s of ss)block([-126+s*29,64,119],10,91,106,bronze,4)
   return
  }
  // The quiver is normally baked into the torso. Only actual archers carry it.
  actor(r,b,[93,145,146,150].includes(k))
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
   case 89: lance(steel,93);cap(steel,29);break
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
    grip();haft(-76,40);sphere([0,73,0],32,35,32,fire)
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
   case 113: grip();haft(-62,91);sphere([0,95,0],28,27,24,ivory);for(const s of ss)sphere([s*11,96,19],8,9,6,black);break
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
    wings();grip()
    for(const s of ss)pipe([[0,0,0],[s*34,43,0],[s*49,86,0],[s*17,134,0]],[6,10,16,1],'b7e646/c')
    part('body.skull')
    for(const s of ss)pipe([[s*39,y+20,5],[s*74,y+69,-31],[s*53,y+98,-49]],[17,13,1],hide)
    break
   case 125: dye({'871b2d':'4b3c4c','292637/m':steel});lance(iron,105);crest(iron);break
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
   case 133: lance(iron,96);dye({'6d382b':green});break
   case 134: grip();horn();part('body.skull');for(const s of ss)spike([s*33,y+28,0],[s*68,y+81,-19],16,ivory);break
   case 136:
    banner(red);crest(red,4)
    part('body.skull')
    for(const s of ss)pipe([[s*27,y-20,47],[s*37,y-48,42],[s*19,y-79,53]],[12,16,4],'352635')
    break
   case 137: dye({'f8f0e0':blue,'e6dfd3/m':steel});crest(blue);break
   case 138: lance(silver,159);crest(red,2);break
   case 139:
    satchel(red,true);staff('42c990')
    drop('body.shield');part('body.shield')
    block(O,72,62,41,red,8)
    for(const s of ss){block([0,0,s*21],16,49,6,ivory,1);block([0,0,s*21],51,16,6,ivory,1)}
    dye({'1f4095':ivory,'e8ecfa/m':'eee5d9/m'});break
   case 140: crest(gold);grip();haft(-35,96);at([0,87,0],()=>lathe([[-25,35],[-17,28],[20,21],[24,6]],[bronze,gold,bronze],10));break
   case 141: grip();horn();banner(blue);break
   case 145: grip();at([0,16,0],falcon,0,0,32);break
   case 146:
    grip();dye({'392e62':green,'2b243d/m':hide})
    for(const [a,z,w,c] of [[-17,46,14,oak],[36,109,19,bronze],[92,119,27,gold],[119,123,21,ice]])
     rod([0,12,a],[0,12,z],w,c,12)
    cap(green,27);break
   case 150:
    satchel(hide);grip()
    for(const s of ss)at(O,()=>{
     ring([0,-38,0],37,5,steel)
     for(let j=-2;j<=2;j++)spike([j*12,-69+2*j*j,0],[j*10,-49+2*j*j,4],6,ivory)
    },s*23)
    break
   case 153:
    cap('a8784a');staff('7cedee');dye({'873618':'d5c5b8','c9571c':'efe3da','df7027':'ffede5'});dye({'9a2528':'355772','393445':'416b80'})
    part('body.torso');rod([0,157,0],[0,178,0],58,'426d93')
    break
   case 155:
    grip();haft(-26,57)
    pipe([[0,47,0],[0,89,0],[-10,102,0],[-29,101,0],[-43,82,0]],[9,11,9,7,1],silver)
    cap('ba8443',32);dye({'bb3126':'233963'});break
   case 157:
    dye({'9a2528':'435337','252939/m':hide});grip()
    block([0,0,21],51,22,18,iron,4)
    for(let i=-1;i<=1;i++)spike([17*i,0,23],[i*22,23,99],8,silver)
    part('body.skull');feather([0,y+13,-37],[0,y-38,-134],33,green);satchel(green);break
   case 158:
    grip();haft(-92,138)
    rod([0,128,0],[0,128,67],6,oak);lamp([0,77,58],'ff9e2e/e')
    for(const s of ss)rod([s*18,56,58],[s*20,14,58],3,red)
    dye({'9a2528':'252e66','393445':'412050'});satchel(hide);break
   case 160:
    grip()
    for(let j=-1;j<=1;j++)ring([0,-34,j*8],34+j,5,oak)
    satchel(red,true);dye({'bb3126':'693062','292334/m':'352648'});break
   case 163: lance(ice,153);dye({'393692':'153653','97b3d8/m':'687181/m'});break
   default:throw Error('unsculpted troop '+k)
  }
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
    if(k===104){dye({'8b491f':iron,'a74b0e/g':silver});at([0,100,0],()=>scale(.8,.76,.8,()=>axeBlade(-1,steel,silver)))}
    if(k===116){
     drop('weapon.grip');part('weapon.grip')
     haft(-126,153,'433449',8)
     pipe([[0,126,0],[0,174,0],[-34,184,0],[-64,157,0],[-64,142,0]],[9,8,8,6,5],bronze)
     at([-64,105,0],()=>lathe([[-33,38],[-24,39],[-18,29],[16,23],[28,16],[35,6]],[gold,bronze,iron,bronze,gold],10))
     sphere([-64,69,0],9,11,9,aqua)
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
