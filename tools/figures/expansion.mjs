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
   const hand=[s*63,209,39]
   rod([s*32,224,2],hand,15,suit)
   sphere(hand,14,15,16,skin)
   if(s>0)pipe([hand,[46,159,90],[31,149,150]],3,oak)
  }
  part('body.grip')
  at([-63,209,39],()=>{
   if(orc){
    haft(-99,109,hide);spike([0,102,0],[0,163,5],17,silver)
    for(let j=-2;j<=2;j++)ring([j*6,-31,0],38,3,'ceaa7a',90)
   }else{
    for(const s of ss){
     pipe([O,[0,51*s,8],[0,88*s,-13],[0,107*s,-46]],[7,6,5,2],oak)
     rod([0,107*s,-46],[0,0,-61],1.8,ivory)
    }
    rod([0,0,-61],[0,0,108],3,hide)
    spike([0,0,103],[0,0,132],8,silver)
   }
  },0,orc?23:14,orc?36:-4)
 }
 function beast(k){
  const ferret=k===90,cat=k===151,dragon=k===161||k===165
  const c=({90:'f3f5ff',135:'575568',149:'88ede7/c',151:'c37d41',152:'393349',161:'a1dcff',165:'604b52'})[k]
  const light=dragon?(k===161?ice:gold):ferret?'c5d7ea':ivory
  const h=ferret?73:110,y=h+(ferret?26:57),w=ferret?33:52
  part('body.torso')
  sphere([0,h,0],w,w,109,c,12)
  sphere([0,h-18,23],w*.85,w*.77,81,light)
  for(const s of ss)for(const i of ss){
   part('body.hoof'+i+'_'+s)
   const x=-s*(w-10), foot=[x,16,i*74]
   pipe([[x,h,i*65],[x,48,i*68-14],foot],[w*.47,w*.34,w*.24],c)
   sphere(foot,w*.4,15,26,cat?ivory:c)
   for(let j=-1;j<=1;j++)spike([x+j*9,17,i*74+16],[x+j*10,8,i*74+33],5,light)
  }
  part('body.tail')
  pipe([[0,h,-70],[4,h,-115],[25,h+19,-154],[59,h+61,-178],[58,h+96,-169]],[19,24,22,15,2],c)
  if(cat)rod([54,h+53,-173],[58,h+77,-174],18,black)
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
   sphere([s*w*.56,y+8,124+w*.83],5,6,5,dragon?ice:k===152?gold:ivory)
   if(ferret)sphere([s*26,y+19,107],14,13,10,'deb8b3')
   else{
    spike([s*29,y+24,112],[s*47,y+71,dragon?41:94],19,dragon?light:c)
    spike([s*26,y+29,126],[s*41,y+59,107],10,cat?black:light)
    for(let j=0;j<4;j++)feather([s*32,y+12-j*11,112],[s*(63-j*3),y-9-j*16,75],17,j%2?c:light)
    spike([s*19,y-22,171],[s*22,y-42,174],6,ivory)
    if(cat)for(let j=0;j<3;j++)rod([s*13,y-16,173],[s*76,y-27+j*10,174],1.7,ivory)
   }
  }
  if(k===152||k===165){
   rod([0,h+21,63],[0,h+40,79],56,bronze)
   brooch([0,h+6,112],21,'ff7033')
   for(const s of ss)for(let j=0;j<3;j++)spike([s*32,y+4,99-j*14],[s*49,y+48-j*17,23-j*13],18,steel)
  }
  if(k===135)rider(k)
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
   block([0,153,0],123,102,139,green,12)
   for(const s of ss){
    block([s*62,161,0],9,77,25,ivory,2);block([s*62,161,0],9,26,78,ivory,2)
   }
   pipe([[0,148,-80],[0,244,-80],[0,248,46],[0,220,76]],9,bronze)
   ring([0,202,82],21,5,steel)
   for(const s of ss)spike([s*18,193,82],[s*26,163,90],8,silver)
  }else if(k===91){
   block([0,138,0],106,72,125,oak,8)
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
    spike([0,150,172],[0,150,216],45,steel)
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
   k===97?['822720','cc5831','ffd588','ff8e32/e']:['34262b','9b4121','ffb332',fire]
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
   return
  }
  actor(r,b)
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
    part('body.torso')
    for(let j=0;j<3;j++){
     const p=[24+j*19,251-j*7,-50]
     rod([-21,52,-49],p,4,oak);spike(p,add(p,[11,41,0]),10,steel)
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
   case 95: grip();haft(-56,84);for(let j=-1;j<=1;j++)spike([j*14,62,0],[j*22,139,5],11,ivory);break
   case 96: satchel(oak);dye({'9a2528':green});grip();rod([0,-42,0],[0,51,0],14,ivory);ring([0,0,0],16,4,red,90);break
   case 98: staff('ffd562');lamp([0,136,0],fire);break
   case 107:
    grip()
    for(const [a,z,w,c] of [[-54,91,27,bronze],[-28,-16,31,iron],[48,63,31,iron],[87,110,34,gold],[110,112,25,black]])
     rod([0,21,a],[0,21,z],w,c,12)
    satchel(red);break
   case 113: grip();haft(-62,91);sphere([0,95,0],28,27,24,ivory);for(const s of ss)sphere([s*11,96,19],8,9,6,black);break
   case 114: dye({'392e62':'31595e','2b243d/m':'18353f/m'});part('body.grip');for(const s of ss)leaf([0,s*36,0],[32,s*108,0],13,aqua);crest(aqua,2);break
   case 115: satchel('654265');part('body.grip');ring([0,153,0],25,5,aqua);break
   case 117: staff('33e7ee');cap('25414f');part('body.torso');rod([0,146,0],[0,172,0],73,'244f5d');break
   case 120: part('body.grip');lamp([0,148,0],aqua);banner('533399');break
   case 121: staff('ff1847');dye({'292637/m':'641326/m'});break
   case 124: wings();grip();haft(-60,75);for(const s of ss)spike([s*16,55,0],[s*20,147,0],14,'b7e646/c');break
   case 125: dye({'871b2d':'4b3c4c','292637/m':steel});lance(iron,105);crest(iron);break
   case 127: grip();haft(-115,147);at([0,109,0],()=>axeBlade(1,iron,silver));satchel(iron);break
   case 128:
    wings();part('body.skull')
    for(let j=-2;j<=2;j++)spike([j*20,y+40,19],[j*29,y+113-18*Math.abs(j),-23],15,j%2?fire:gold)
    break
   case 129: grip();haft(-59,107);at([0,83,0],()=>scale(.91,.81,.9,()=>axeBlade(1,steel,silver)));break
   case 132: dye({'771e25':'3f414d/m','473437/m':'652428'});part('body.torso');for(const s of ss)spike([s*78,145,0],[s*129,181,0],24,steel);break
   case 133: lance(iron,96);dye({'6d382b':green});break
   case 134: grip();horn();part('body.skull');for(const s of ss)spike([s*33,y+28,0],[s*68,y+81,-19],16,ivory);break
   case 136: banner(red);crest(red,4);break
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
    cap('a8784a');staff('7cedee');dye({'9a2528':'355772','393445':'416b80'})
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
    dye({'9a2528':'c96026'});satchel(hide);break
   case 160:
    grip()
    for(let j=-1;j<=1;j++)ring([0,-34,j*8],34+j,5,oak)
    satchel(red,true);dye({'bb3126':'693062','292334/m':'352648'});break
   case 163: lance(ice,153);dye({'393692':'153653','97b3d8/m':'687181/m'});break
   default:throw Error('unsculpted troop '+k)
  }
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
    if(k===116){dye({'8b491f':'244239','ffb51a/g':bronze});lamp([-27,56,0],aqua);ring([-28,114,0],13,3,gold)}
    if(k===122){dye({'8b491f':'841728'});for(const s of ss)spike([s*44,14,0],[s*64,21,52],10,red);brooch([0,17,69],14,'ff2547')}
    if(k===147){dye({'ae5b21':green});for(const s of ss)feather([0,s*54,0],[27,s*119,0],9,jade)}
    if(k===159){dye({'ffb51a/g':silver,'a74b0e/g':iron});for(const s of ss)leaf([0,23,0],[s*38,48,4],10,ice)}
    if(k===162){dye({'8b491f':'4a72b1/m','ffb51a/g':silver});for(const s of ss)for(let i=0;i<3;i++)spike([4,s*(41+i*23),0],[35,s*(67+i*18),0],11,ice)}
   }
   flush('w'+k)
  }
 })
}
