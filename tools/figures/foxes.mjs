// Fox couriers and the lantern bearer have human faces. The masked duelist and
// the scouts retain their own heads. All prop meshes are built around the palm.
import {at,pipe,lathe,loft,rod,block,add,piece as part,Z} from '../leon_preview/sculpt.mjs'
import {portrait} from './portrait.mjs'
const ss=[-1,1],gold='ffbe50/g',cream='ffe7b7/t',ink='25182b',cord='723e26/l',red='b42536/t'
const {sin,cos}=Math

export function foxKit(k,y,{drop,sphere,leaf,spike,feather,brooch,ring}){
 const courier=k===96
 const hair=courier?'c94b16/h':'46203b/h', locks=courier?'ff8e31/h':'793451/h'
 const robe=courier?'872338/t':'2c397c/t'
 function blossom(x,h,z,size){
  for(let j=0;j<5;j++){
   const v=j*1.25664
   leaf([x,h,z],[x+size*sin(v),h+size*cos(v),z+2],size*.36,j%2?'fe8877/t':'ffb699/t')
  }
  sphere([x,h,z+2],size*.24,size*.24,2.5,gold,7)
 }
 if(k===160){
  // Two dressings on one lacquered bamboo carrier. The hands flank the wrap.
  drop('body.grip','body.second')
  part('body.grip')
  rod([0,-56,0],[0,168,0],7,cord)
  for(const y of [-54,-23,21,54,107,143,162])rod([0,y,0],[0,y+4,0],9,gold)
  for(const y of [24,115]){
   rod([0,y,0],[0,y+24,0],15,cream)
   rod([0,y+10,0],[0,y+14,0],16,red)
  }
  pipe([[0,121,-9],[5,110,-36],[15,89,-53],[18,96,-89]],[6,9,7,1],cream,7,Z,.34)
  return
 }
 if(k===155||k===157){
  // Both blades share a pattern, reflected to keep the edge outboard.
  drop('body.grip','body.second','body.tool')
  for(const s of ss){
   part(s===1?'body.grip':k===157?'body.tool':'body.second')
   if(k===155){
    rod([0,-28,0],[0,44,0],7,cord)
    for(const i of [-29,27,39])rod([0,i,0],[0,i+5,0],10,gold)
    block([0,33,0],32,6,15,ink,3)
    const path=[[0,40,7],[2,78,9],[0,102,11],[-14,118,12],[-36,122,10],[-51,112,7],[-63,88,.2]]
    loft(path.map(([x,h,w],j)=>{
     const ax=[1,1,.87,.48,-.24,-.75,-1][j]*w,ay=[0,0,.43,.84,1,.65,.37][j]*w
     return [[s*(x-ax),h-ay,0],[s*x,h,w*.44],[s*(x+ax),h+ay,0],[s*x,h,-w*.44]]
    }),(j,i)=>['f7faff/m','8597b6/a','506482/a','dff6ff/m'][i])
    brooch([0,46,7],5,'6fb7d6',gold)
   }else{
    rod([0,-19,0],[0,19,0],6,ink)
    block([0,0,17],44,39,11,'503e45/a',5)
    for(let j=-1;j<=1;j++){
     const x=15*j
     rod([x,-11,21],[x,13,21],6,'997350/a')
     pipe([[x,7,21],[x,11,42],[x*1.19,8,69],[x*1.32,-7,98-10*Math.abs(j)]],[6,6,4,.1],'ebf7ff/m',6)
    }
   }
  }
  return
 }
 if(!courier&&k!==158)return
 drop('body.skull','00.skull','50.tail','body.grip','50.cape','20.torso','30.skirt','10.torso')
 part('body.skull')
 at([0,y,0],()=>{
  portrait(5,k,true)
  sphere([0,12,-13],54,52,52,hair,16)
  // The fringe follows the temple. Leave the eyes, cheek markings and lids clear.
  for(const s of ss){
   const ear=[s*(courier?59:54),courier?85:91,-8]
   loft([[[s*12,38,29],[s*52,16,8],ear],[[s*11,36,-20],[s*52,18,-25],add(ear,[0,1,-6])]],courier?'eb6d25/h':'b04727/h')
   loft([[[s*22,40,28],[s*47,26,14],[s*51,75,1]],[[s*22,38,23],[s*47,26,10],[s*51,75,-3]]],'ffba98')
   pipe([[s*17,37,28],[s*40,65,11],ear],[5,4,1],cream)
   for(let j=0;j<4;j++){
    const x=23+6*j
    pipe([[s*x,37,16],[s*(x+9),22,13],[s*(x+11),-14,4],[s*(x+17),-44,-14-j*11],[s*(x+5),-57-j*6,-28-j*15]],[9,13,14,9,.3],j===1?locks:hair)
   }
   pipe([[s*6,52,20],[s*21,42,41],[s*36,23,47],[s*43,0,38],[s*38,-37,43]],[13,14,10,7,.2],hair)
   pipe([[s*6,55,23],[s*23,42,52],[s*38,22,49],[s*44,4,43]],[2,3,2,.1],locks)
   if(!courier){
    sphere([s*43,21,-35],23,22,26,hair,12)
    pipe([[s*40,21,-31],[s*63,18,-30],[s*69,-4,-44],[s*54,-31,-41]],[8,7,4,1],red)
   }
  }
  for(let j=0;j<3;j++)pipe([[-9+j*11,53,24],[-2+j*11,42,43],[8+j*11,32,50],[17+j*9,19+j*4,48]],[10,10,8,.1],j===1?locks:hair)
  if(courier){
   // The braid clears the cape and reads in profile over the shoulder.
   for(let j=0;j<8;j++){
    const x=38+j*5
    sphere([x,12-j*8,-28-j*8],15-j*.54,14,15,j%2?locks:hair,9)
    sphere([x-6,8-j*8,-34-j*8],11,10,10,j%2?hair:locks,8)
   }
   rod([74,-44,-86],[79,-48,-94],12,gold)
   pipe([[79,-48,-94],[84,-54,-109],[83,-54,-132],[77,-70,-150]],[9,18,13,1],hair)
   pipe([[-42,12,33],[-25,29,51],[1,38,59],[24,47,46],[40,42,27]],[3,10,12,13,2],locks)
  }else{
   blossom(-42,22,45,20)
   blossom(-57,12,37,10)
   for(const x of [-47,-55]){
    rod([x,17,44],[x,-18,44],1.5,gold)
    sphere([x,-21,44],4,6,4,'f43842/c')
    spike([x,-25,44],[x-3,-42,43],4,gold)
   }
  }
 })
 part('50.tail')
 for(let j=-1;j<=1;j++){
  const x=-62+j*17
  pipe([[0,78,-24],[-15,67,-69],[x,71,-102],[x-34,100+j*14,-124],[x-47,132+j*11,-138],[x-40,152+j*8,-154]],[12,24,30,25,13,.3],
   ['b9471c/h','e56220/h',j?'e96722/h':'ff8c29/h','ffd9aa/h','fff3de/h'],10)
 }
 part('10.torso')
 lathe([[77,43,35],[87,49,39],[106,49,40],[113,47,39],[147,54,42],[168,35,33]],[robe,red,gold,robe,robe],14)
 pipe([[40,164,17],[29,149,38],[3,132,46],[-33,110,39]],[7,9,9,6],cream,8,Z,.38)
 part('30.skirt')
 if(!courier)lathe([[22,70,54],[26,71,55],[31,70,54],[76,54,46],[92,44,38]],[gold,red,robe,robe],16)
 else for(const s of ss){
  at([s*28,0,0],()=>lathe([[40,22,23],[47,24,24],[58,31,34],[76,30,33],[93,25,25]],[cord,'624338/t','483235/t',robe],10))
  pipe([[s*12,92,32],[s*26,74,38],[s*43,56,31],[s*62,49,21]],[18,17,12,2],robe,8,Z,.33)
  pipe([[s*4,92,42],[s*16,68,41],[s*39,50,36],[s*62,49,21]],2,gold)
 }
 if(courier){
  part('50.cape')
  for(let j=-3;j<=3;j++)pipe([[j*9,164,-20],[j*17,137,-46],[j*23,90,-71],[j*26,61+3*j*j,-94]],[10,15,19,12],j%2?red:robe,8,Z,.4)
  part('10.torso')
  lathe([[138,61,48],[145,64,49],[157,54,45],[175,42,35]],[gold,red,'cb3341/t'],14)
  pipe([[39,163,24],[28,141,46],[2,115,46],[-48,92,34]],7,cord)
  block([-61,88,21],48,49,46,cord,7)
  block([-61,99,42],51,19,9,'b5703d/l',3)
  block([-61,92,49],10,12,5,gold,2)
  rod([-79,118,18],[-89,144,8],8,cream)
  brooch([-34,112,46],10,'60b3bd',gold)
  part('body.grip')
  rod([0,-23,0],[0,32,0],7,cord)
  // Two folds in the trail map, with a small route and a stamped compass.
  for(let j=0;j<3;j++){
   const x=-j*24
   at([x,22,8+j%2*3],()=>block([0,0,0],26,51,4,cream,1),j%2?7:-7)
  }
  pipe([[-54,12,12],[-39,16,17],[-24,29,16],[-11,22,13],[5,31,13]],1.6,cord)
  ring([-45,32,13],6,1.6,red)
  part('body.upper')
  lathe([[0,20],[11,28],[38,34],[42,34],[51,29]],[robe,red,gold,cream],10)
 }else{
  for(const [x,h,z] of [[-26,51,48],[3,62,51],[30,43,47],[41,62,37]])blossom(x,h,z,11)
  part('10.torso')
  for(const s of ss)pipe([[0,105,-39],[s*34,113,-60],[s*63,126,-57],[s*52,94,-58],[0,99,-53]],[9,19,12,18,7],red)
  part('body.upper')
  lathe([[0,21],[13,28],[44,37],[50,39],[54,40],[59,39]],[robe,robe,red,gold,robe],12)
  blossom(0,31,36,9)
  part('body.grip')
  rod([0,-14,0],[0,18,0],6,cord)
  // Bail and body hang from the palm, not from the end of a stiff pole.
  part('body.lamp')
  for(const s of ss)pipe([[0,0,0],[s*18,-4,0],[s*22,-19,0],[s*14,-26,0]],2.5,gold)
  at([0,-60,0],()=>{
   lathe([[-40,17],[-34,24],[-27,32],[0,39],[25,33],[32,22],[36,21]],[gold,red,'ff731d/e','ffb937/e',red,gold],16)
   for(let j=-2;j<=2;j++)at([0,j*10,0],()=>lathe([[-1,40-j*j*1.6],[1,40-j*j*1.6]],'c74b23/t',16))
   pipe([[-26,-17,28],[-17,-8,38],[7,1,41],[20,18,30]],2,ink)
   blossom(10,10,40,7)
   rod([0,-39,0],[0,-55,0],3,red)
   spike([0,-52,0],[0,-70,0],5,red)
  })
 }
}
