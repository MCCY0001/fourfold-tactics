// Hand-authored study pieces. All measurements share roster's anatomical space.
// Keep art selection at the pack boundary: a variant may borrow a rig, not a suit.
import {
 X,Y,Z,O,add,sub,mul,mix,norm,cross,rot,place,at,axis,bead as roundBead,pipe as sweep,plaque,
 lathe as revolve,slab,loft,block as box,rod as dowel,piece,diamond
} from '../leon_preview/sculpt.mjs'

const {cos,sin,PI,abs,max,min}=Math, tau=2*PI
const sides=[-1,1], steps=(n,fn)=>Array.from({length:n},(_,i)=>fn(i))
export const studyPacks=['h0','h1','h2','h5','u4','u32','weapons']
export const signatures=[33,34,35,38]
// These leather carriers sit *over* a cape. Both the pockets and their
// restraint weights use the same axis, from the shoulder to the lower loop.
const carriers={u4:[[38,126,-97],-22,33,14],h2:[[-45,120,-112],26,35,26]}
function mount(key,draw){
 const [origin,roll,slope]=carriers[key]
 at(origin,draw,0,roll,slope)
}
export function drape(key,id,[x,y]){
 if(id!=='50.cape'||!carriers[key])return 1
 const [p,roll,,width]=carriers[key]
 const axis=p[0]-(y-p[1])*Math.tan(roll*PI/180)
 const t=max(0,min(1,(abs(x-axis)-width)/36))
 return t*t*(3-2*t)
}

// Physical silhouettes and sockets stay put. At board distance we can
// discard individual stitches and hidden bevels, and reduce radial segments.
export let field=false
export function atDistance(draw){
 field=true
 try{draw()}finally{field=false}
}
function bead(p,w,h,d,c,n=10,m=6){
 roundBead(p,w,h,d,c,field?min(7,n):n,field?min(4,m):m)
}
function lathe(rows,c,n=12,t=0){revolve(rows,c,field?min(9,n):n,t)}
function pipe(points,widths,c,n=8,front=Z,ratio=1){
 sweep(points,widths,c,field?min(n,5):n,front,ratio)
}
function block(p,w,h,d,c,bevel=1){
 if(!field)return box(p,w,h,d,c,bevel)
 loft([-.5,.5].map(y=>[[-1,1],[1,1],[1,-1],[-1,-1]].map(([x,z])=>add(p,[x*w*.5,y*h,z*d*.5]))),c)
}
function rod(a,b,w,c,n=10,tip=w,bevel=.5){
 if(!field)return dowel(a,b,w,c,n,tip,bevel)
 sweep([a,b],[w,tip],c,min(7,n))
}

// Pigments, not texture names. The suffix selects the finish in sculpt.gdshader.
const black='231c2a', navy='132046/t', blue='2043a8/t', azure='2c62e3/t', silk='5588f0/t'
const lining='191732/t', velvet='35253a/t', teal='126477/t', jade='33b8b3/t'
const spruce='10362a/t', pine='245331/t', moss='408044/t', spring='8eba42/t'
const cream='ffdfad/b', snow='fff2eb/t', lavender='c7b4d7/h', lilac='efe4f5/h'
const mail='393449/a', iron='564759/a', steel='877e99/a', silver='c5bed1/a', satin='f2e6e4/a'
const brass='ab6226/p', gold='e7a22e/p', gilt='ffce58/p', light='ffec9b/p', copper='ba592b/p'
const hide='6f3f33/l', chestnut='955238/l', russet='b46b42/l', seam='432432/l', cord='dba764/t'
const oak='885032/w', larch='ae6736/w', bark='603428/w', gun='373343/a'
const leafGem='6eda42/c', moon='24e3ee/c', sapphire='258bff/c'
const spans=[72,79,53,0,0,50], waists=[51,61,35,0,0,35], ankles=[54,62,39,0,0,46]
const sized=(x,y,z,f)=>place(([u,v,w])=>[x*u,y*v,z*w],f)
const pin=(p,r=2.1,c=gilt)=>{
 if(!field||r>=3.4)bead(p,r,r,r,c,6,3)
}
const rib=(a,b,w,c)=>pipe([a,b],w,c,6)
const line=(pts,w,c)=>{
 if(!field||(Array.isArray(w)?max(...w):w)>=1.36)pipe(pts,w,c,5)
}
const beadwork=(a,b,n,c=cord,w=.68)=>{
 for(let i=0;i<n;i++)line([mix(a,b,(i+.08)/n),mix(a,b,(i+.70)/n)],w,c)
}
const ring=(p,r,w,c,angle=0,n=16)=>at(p,()=>{
 pipe(steps(n+1,i=>[r*cos(tau*i/n),r*sin(tau*i/n),0]),w,c,6,Z)
},angle)
function socket(p,w,h,c,yaw=0){
 at(p,()=>{
  plaque(diamond(w+1,h+1),0,4,brass,1)
  plaque(diamond(w,h),2,4,gilt,min(w*.23,2),gold)
  loft([1,.8,.16].map((t,i)=>diamond(w*.69*t,h*.71*t).map(([x,y])=>[x,y,1.8+i*w*.18])),[mail,c])
 },yaw)
}
// A peaked midrib, broad shoulders and asymmetric veins make a leaf visible edge-on.
function frond(a,b,w,root,tip,front=Z,veins=false){
 const d=sub(b,a), across=norm(cross(d,front)), face=norm(cross(across,d))
 const p=(t,x,z)=>add(add(mix(a,b,t),mul(across,w*x)),mul(face,z*w))
 const shape=[[0,.1,0],[.24,.72,.14],[.48,1,.29],[.78,.6,.21],[1,.018,.01]]
 loft(shape.map(([t,x,z])=>[p(t,-x,z*.4),p(t,0,z+.16),p(t,x,z*.4),p(t,0,z-.26)]),
   (j,i)=>i>=2?root:j<2&&i===0?root:tip)
 if(veins){
  line(shape.map(([t,,z])=>p(t,0,z+.16)),[.35,.9,.75,.4,.12],cream)
  for(let s of sides)line([p(.34,0,.39),p(.57,s*.51,.34),p(.68,s*.68,.19)],[.72,.57,.14],cream)
 }
}
// Folded cloth and curved plates. Draw rings about the thickness, so the
// bevel and the lining join at the hem even when the surface fans outward.
function panel(rows,count,point,col,depth=1.8,back=lining){
 if(field)count=min(count,12)
 const rings=rows.map((t,j)=>{
  const edge=steps(count+1,i=>point(i/count,t,j))
  return [...edge,...edge.slice().reverse().map(p=>add(p,[0,0,-depth]))]
 })
 loft(rings,(j,i)=>i<count?col(j,i):i===count||i===2*count+1?col(j,0):back,false)
 // Bridge matching vertices across the thickness, never across the concave hem.
 for(const strip of [rings[0],rings.at(-1)])loft([strip.slice(0,count+1),strip.slice(count+1).reverse()],back,false,false)
}
function strap(path,w,c,edge){
 pipe(path,w,c,8,Z,.27)
 if(!edge)return
 const pts=path.map((p,i)=>{
  const d=sub(path[min(i+1,path.length-1)],path[max(0,i-1)])
  return add(add(p,mul(norm(cross(d,Z)),w*.65)),[0,0,w*.24])
 })
 for(let i=1;i<pts.length;i++)beadwork(pts[i-1],pts[i],max(2,Math.round(Math.hypot(...sub(pts[i],pts[i-1]))/5)),edge,.55)
}
// Herald of the evacuation standard. The same raised lion repeats on the
// banner, pommel and shield. Map the embroidery onto the actual folds.
function herald(center,scale,relief=true){
 if(field&&!relief)return
 at(center,()=>sized(scale,scale,relief?1:.38,()=>{
  const face=(path,z=2,c=gilt)=>plaque(path,z,2.6,c,.55,brass)
  face([[-12,9],[-6,12],[1,9],[9,-4],[7,-9],[-2,-9],[-6,-1]])
  face([[-15,21],[-8,22],[-4,25],[-4,21],[2,17],[4,10],[-1,4],[-7,1],[-5,8],[-13,11]],3,gold)
  face([[-6,19],[-12,20],[-14,17],[-20,16],[-18,12],[-11,12],[-8,9],[-5,12]],4)
  for(let i=0;i<3;i++)face([[-7+i*4,18-i*3],[1+i*3,16-i*4],[3+i*3,9-i*4],[-5+i*4,13-i*3]],4)
  pin([-12,16.9,4.6],1,mail)
  for(const path of [
   [[-6,7],[-15,5],[-21,11]],[[-4,2],[-12,-2],[-20,1]],
   [[6,-5],[10,-13],[19,-16]],[[1,-6],[-6,-15],[-15,-16]],
   [[8,-5],[16,1],[12,12],[15,19],[21,17],[20,11],[17,9]]]){
   pipe(path.map(([x,y])=>[x,y,2]),path.length===3?[3.4,2.1,1.75]:[2,1.6,1.4,1.7,2.1,2.6,.2],gilt,6,Z,.56)
   if(path.length===3){
    const [x,y]=path[2]
    for(let i=0;i<3;i++)line([[x,y,2],[x+(x>0?1:-1)*(1.5+i),y+3-i*2,2]],[1.38,.23],light)
   }
  }
 }),0)
}
function sashBow(p,c,b){
 at(p,()=>{
  for(let s of sides)pipe([[0,0,0],[s*13,7,1],[s*21,6,4],[s*19,-2,6],[s*8,-4,6],[0,0,7]],[5,6,6,6,4,4],c,7,Z,.62)
  block([0,0,6],12,13,11,b,3)
 })
}
function tassel(p,s=1,w=1){
 at(p,()=>sized(w,w,w,()=>{
  line([[0,0,0],[s*3,-12,3],[s*7,-21,4]],2,teal)
  bead([s*7,-21,4],6,6,6,gilt,8,4)
  for(let i=-2;i<=2;i++)pipe([[s*7,-25,4],[s*9+i*2,-34,5+i%2],[s*13+i*4,-45+abs(i)*2,6],[s*15+i*5,-52+abs(i)*4,7]],[2.5,3.6,2.5,.2],i%2?'deb9d2/t':snow,6)
  rib([s*7,-25,4],[s*8,-29,5],6.3,brass)
 }))
}

// The same sheet pattern is cut from a royal standard, an infantry banner
// or a leaf mantle. The rear embroidery lives on the folds, not on a plane.
function mantle(r,guard=false){
 const elf=r===2, half=elf?52:guard?54:64, edge=elf?cream:guard?silver:gold
 const ground=elf?spruce:guard?navy:blue
 function fold(x,t){
  const s=sin(x*PI*4+.23), scallop=sin((x+.12)*PI*3)**2
  const hem=(elf?36:guard?41:29)+abs(x)**2*(elf?39:15)+scallop*(elf?15:6)
  return [x*(half+(elf?40:34)*t)+t*t*(guard?-9:12),
   161+(hem-161)*t-4*abs(x)*(1-t),
   40+78*t-14*x*x+sin(PI*t)*12+(s*5.1+cos(PI*x*6)*1.5)*(.42+t*.89)]
 }
 at(O,()=>{
  panel([0,.12,.4,.69,.89,.935,.978,1],32,(x,t)=>fold(x*2-1,t),(j,i)=>{
   const k=min(i,31-i)
   if(k===0||j===6)return edge
   if(k===2||j===4)return elf?moss:guard?blue:azure
   return i%8===4?(elf?pine:guard?blue:azure):ground
  },3,elf?pine:navy)
  for(let s of sides)line(steps(14,i=>add(fold(s*.86,i/13),[0,0,1.18])),.86,edge)
  if(!elf){
   place(([x,y,z])=>{
    let t=.45-y/124
    return add(fold(x/(half+t*34),t),[0,0,z+1.58])
   },()=>{
    herald([0,0,0],guard?.81:1.01,false)
    for(let s of sides){
     line([[0,29,0],[s*27,20,0],[s*25,-14,0],[s*14,-25,0],[0,-32,0]],1.42,gold)
     line([[s*3,-32,0],[s*12,-34,0],[s*25,-26,0]],[.25,.91,.24],gilt)
    }
   })
  }else{
   for(let i=-3;i<=3;i++){
    const a=fold(i*.21,.065),b=fold(i*.29,.63-.1*abs(i))
    frond(add(a,[0,0,1]),add(b,[0,0,8]),13,i%2?pine:moss,i%2?moss:spring,Z,true)
   }
  }
 },180)
}

function belt(r){
 const w=waists[r]+5, d=r===1?47:r===0?43:39
 const c=r===5?teal:hide,e=r===5?jade:chestnut
 lathe([[86,w-3,d-1],[88,w,d],[91,w+1,d+1],[99,w+1,d+1],[102,w,d],[103,w-2,d-1]],
  [seam,e,c,e,seam],18)
 for(const s of sides)for(let j of [1,2]){
  const theta=s*(j*.67)
  at([(w+1)*sin(theta),95,(d+1)*cos(theta)],()=>{
   if(j===2)block(O,6,17,5,e,2)
   pin([0,0,2],2,j===2?gold:brass)
  },theta*180/PI)
 }
 if(r===1)at([0,95,d+3],()=>{
  const hex=steps(6,i=>[16*sin(i*PI/3),15*cos(i*PI/3)])
  plaque(hex,2,7,gold,2.4,brass)
  plaque(hex.map(([x,y])=>[x*.72,y*.72]),3,3,mail,1)
  socket([0,0,4],8,8,'fc9224/c')
 })
 else socket([0,95,d+3],r===0?13:10,r===0?15:12,r===0?sapphire:r===2?leafGem:moon)
}
function gorget(r){
 const w=r===1?34:30
 lathe([[169,w+1,30],[181,w+1,31],[183,w-1,30],[191,w-5,28],[195,w-8,27]],
  [r===1?iron:navy,steel,r===1?seam:navy,mail],14)
 lathe([[146,w+14,39],[161,w+6,36],[166,w+8,37],[173,w+5,34],[175,w+3,31],[178,w-4,27]],
  [mail,steel,r===1?iron:navy,silver,mail],16)
}
// The basket and apron have matching loop positions even though they are
// separate wardrobe slots. The front straps pass beneath the beard.
function apronStraps(){
 for(let s of sides){
  const band=[[s*36,147,-54],[s*42,159,-32],[s*46,164,-5],[s*47,158,20],
   [s*43,141,38],[s*38,124,44],[s*34,110,44],[s*30,98,44]]
  strap(band,7.8,hide,cord)
  at([s*39,126,45],()=>{
   block(O,15,10,5,brass,1.8)
   block([0,1,3],9,6,2,seam,.5)
   rib([0,-3,4],[0,4,4],.8,gilt)
  },s*16,-s*12)
 }
 panel([0,.15,.49,.94,1],8,(u,t)=>{
  let v=2*u-1
  return [v*(32+6*t),96+27*t-4*t*(1-v*v),50+3*t-7*v*v]
 },(k,i)=>k==3||i===0||i===7?chestnut:hide,2,seam)
}
function cuirass(r,guard=false){
 const forge=r===1
 const w=waists[r]+1,top=w+9,d=forge?47:43
 const c=forge?'604143/a':guard?'6b7696/a':steel
 lathe([[84,w-1,d-8],[95,w,d-4],[108,w-2,d-4],[128,w+5,d],[147,top,d-1],[160,w+3,d-7],[165,w-3,32]],
  [lining,mail,iron,c,mail,c],16)
 for(let j=0;j<3;j++){
  const y=103+14*j, half=w+3+j*2
  const rows=[[y,half-2,d-2],[y+2,half+2,d+2],[y+5,half+3,d+2],[y+16,half+5,d+1],[y+19,half,d-2]]
  const ridge=steps(20,i=>cos(i*tau/20))
  loft(rows.map(([h,a,b])=>ridge.map((v,i)=>[
   a*sin(i*tau/20),h-(4+j*2)*max(0,v)**9+3*(1-abs(v)),v*b+(3+j*2)*max(0,v)**9])),
   (k,i)=>k===0?mail:k===1?(forge?brass:silver):k===3?iron:(i===0||i===19)&&!guard?(forge?copper:steel):c)
  for(let s of sides)pin([s*(half+3)*.588,y+8,(d+1)*.815],2.45,forge?gold:silver)
 }
 if(forge){
  apronStraps()
 }else{
  for(let s of sides){
   // Tucked behind the collar, pulled tight only at the central clasp.
   const fold=[[s*42,158,-39],[s*50,165,-19],[s*52,167,8],[s*49,162,30],
    [s*34,156,44],[s*17,151,54],[0,145,57]]
   strap(fold,11,blue)
   strap([[s*56,152,24],[s*35,145,44],[s*13,142,54],[0,145,57]],6,guard?navy:azure)
   line([[s*50,164,31],[s*35,159,46],[s*17,154,55],[0,148,59]],[1.1,1.45,1.25,.57],silk)
  }
  if(guard)strap([[44,164,-12],[44,163,22],[38,151,45],[24,133,49],[-12,111,47],[-41,91,34],[-51,85,14]],6.3,hide,cord)
  else socket([0,146,60],13,14,sapphire)
 }
 belt(r)
 gorget(r)
}
// Three curved lames per side. The upper crown rides on the original socket.
// Their lower edge is hollow so the arm can lift under the pauldron.
function spaulders(r,guard=false){
 const forge=r===1,half=spans[r],root=forge?139:148
 const c=forge?'61424a/a':guard?'7986a1/a':steel
 const band=forge?gold:gilt
 for(let s of sides){
  piece('20.pauldron'+s)
  at([s*half,root,0],()=>sized(s,1,1,()=>{
   bead([-12,-2,0],22,24,28,forge?seam:navy,10,5)
   for(let j=0;j<3;j++){
    const reach=guard?30:forge?39:37
    const a=j*6-22,b=reach+1-j*3,h=(guard?28:34)-j*11
    // Work in fractions of the actual span. The inner lames get shorter
    // and their continuously curved section must never double back.
    const w=b-a
    const sections=[[a,h-10],[a+w*.13,h-3],[a+w*.32,h+1],[a+w*.49,h+1.8],[a+w*.69,h-1],[a+w*.82,h-9],[a+w*.92,h-15+j*2],[b,h-24+j*2]]
    const point=(i,t,x,y)=>{
     const radius=(guard?30:37)+5*sin(t*PI)-3*j
     return [x-(1-cos(i))*(3+6*t),y-(1-cos(i))*radius-3*abs(sin(i)),sin(i)*radius]
    }
    const count=field?6:10
    const rings=field?[0,2,4,5,7]:[0,1,2,3,4,5,6,7]
    const arc=(t,x,y)=>steps(count+1,i=>point((i/count-.5)*3.2,t,x,y))
    loft(rings.map(k=>{
     const [x,y]=sections[k]
     const p=arc(k/7,x,y)
     return [...p,...p.slice().reverse().map(q=>add(q,[-1.5,-4.5,0]))]
    }),(k,i)=>i>count?mail:i===0||i===count-1||k===rings.length-2?(j?silver:band):k===0?iron:forge&&k===4?iron:c)
    const rim=arc(1,b,h-24+j*2)
    pipe(rim,j?1.36:2.25,j?iron:gold,6,X)
    for(let side of sides)pin(point(side*.96,6/7,b-4,h-15+j*2),2.52,band)
   }
   if(!guard&&!forge)socket([7,5,42],7.8,9,sapphire,10)
   if(forge){
    for(let i=0;i<3;i++){
     const a=(i-1)*.76
     at([10,32-42*(1-cos(a)),42*sin(a)],()=>lathe([[-4,5.1],[2,5.5],[5,3.9]],[brass,gilt],6),0,0,a*180/PI)
    }
    block([6,3,43],22,13,5,iron,2)
    for(let i of sides)pin([6+i*7,3,46],3,gilt)
   }
  }))
 }
}
function fauld(guard=false){
 // Split tabard under overlapping tassets. A small triangular slit clears the thigh.
 lathe([[54,60,37],[63,62,39],[85,53,35],[94,52,35]], [mail,navy,lining],18)
 for(let s of sides){
  at(O,()=>sized(s,1,1,()=>{
   for(let j=0;j<2;j++){
    const w=55+j*4
    panel([0,.6,.87,.96,1],7,(u,t)=>{
     const a=.31+u*1.56,d=40+7*t+j*5
     return [(w+10*t)*sin(a)+2*t,89-14*j-(22+5*sin(PI*u))*t,cos(a)*d]
    },(k,i)=>k===3?mail:k===2||i===0?(guard?gold:silver):j===1?iron:steel,5)
    pin([26+j*2,82-j*14,39+j*5],2,gilt)
   }
   panel([0,.37,.89,.96,1],5,(u,t)=>[u*(15+6*t)+t*2,90-t*(51-u*10),41+6*t-4*u+sin(u*PI)*3],
    (k,i)=>k===2||i===4?gold:k===3?navy:guard?blue:azure)
  }))
 }
}
// Degrees from +Z, shared by the base boots and every alternate pair.
export const heroToe=[8,11,6,9,12,6,10]
function boots(r,guard,width){
 const forge=r===1,elf=r===2,fox=r===5
 for(let s of sides){
  piece('40.leg'+(-s))
  const w=forge?34:elf||fox?21:guard?25:27
  const toe=forge?44:elf?41:fox?38:43
  const base=elf?hide:fox?teal:forge?iron:steel
  const trim=fox?jade:elf?russet:guard?silver:gold
  at([s*width,0,0],()=>{
   slab([[0,w-2,31,8,0,7],[2,w,34,11,0,7],[6,w,34,10,0,7],[8,w-1,33,9,0,7]],
    [black,fox?seam:mail,elf?chestnut:fox?teal:steel])
   // Raised heel, recessed arch and a rounded, independently capped toe.
   slab([[6,w-1,33,10,0,7],[13,w-2,33,11,0,7],[20,w-3,30,12,0,6,-.09],[27,w-5,22,11,0,1,-.12],[34,w-7,18,9]],
    [fox?snow:base,fox?snow:base,fox?snow:elf?hide:mail,lining])
   lathe([[19,w-6,18],[24,w-4,21],[39,w-2,22],[46,w,24],[49,w-3,22]], [base,base,trim,mail],12)
   if(fox){
    slab([[6,w-1,14,4,0,27],[10,w,14,6,0,27],[16,w-2,12,6,0,25],[21,w-4,10,5,0,21]],snow)
    for(let i of sides)at([w*(i*.412-.16*s),0,28],()=>{
     const k=i===s?12:7
     slab([[7,k,11,4],[10,k+1,12,5],[15,k,11,5],[20,k-1,9,5,0,-3]],snow)
    })
    for(let i=0;i<2;i++)pipe([[-s*17,40-i*8,4],[-s*15,34-i*8,17],[s*7,30-i*8,21],[s*17,33-i*8,9]],3.2,i?teal:jade,6,Z,.56)
    line([[-s*6,7,40],[-s*6,13,40],[-s*6,19,34]],[.75,.62,.12],seam)
   }else if(elf){
    for(let i=0;i<3;i++)strap([[-18,21+i*7,11],[0,23+i*7,25],[18,21+i*7,11]],2.8,chestnut)
    for(let i of sides)frond([0,27,24],[i*16,53,14],6,moss,spring,Z,true)
    socket([0,32,27],5,7,leafGem)
    for(let i of sides)beadwork([i*7,15,39],[i*18,10,33],4,cord)
   }else{
    for(let j=0;j<(forge?2:3);j++)at([0,0,toe-9-j*9],()=>{
     const l=w-j*2,h=16+j*5
     slab([[6,l,10,6],[h-4,l,10,6],[h,l-4,8,6],[h+1,l-5,7,5]],
      [forge?iron:steel,forge?brass:silver,forge?copper:guard?steel:j===0?blue:mail])
     for(let i of sides)pin([i*(l-5),h,1],1.82,forge?gold:silver)
    })
    at([0,43,23],()=>{
     const a=w*.65
     plaque([[0,14],[-a,7],[-a+1,-5],[0,-15],[a-1,-5],[a,7]],4,9,forge?brass:steel,2,mail)
     line([[-a+2,6,4],[0,11,4],[a-2,6,4]],1.46,forge?gold:silver)
     for(let i of sides)pin([i*(a-3),.5,4],1.78,forge?iron:silver)
    })
    if(forge)for(let i of sides)block([i*23,12,37],10,11,8,brass,2)
   }
  },s*heroToe[r])
 }
}

// The lamp is a working mining light in a hinged brass brow plate, with
// wings riveted onto the ear guards like the ones in the hero painting.
function furnaceHelm(){
 at([0,217,0],()=>{
  lathe([[10,55,54],[12,61,58],[18,62,57],[22,60,56],[38,53,51],[53,38,38],[60,16,20],[61,6,8]],
   [brass,gilt,brass,iron,'76444a/a',copper,iron],16)
  for(let i=-1;i<=1;i++)pipe([[i*39,19,56-15*abs(i)],[i*38,43,48-17*abs(i)],[i*23,58,11],[i*18,54,-26],[i*27,40,-41],[i*33,16,-45]],i?2.3:5.9,i?brass:gold,7,X,.75)
  for(let s of sides){
   for(let i=1;i<=3;i++){
    const a=i*.44
    pin([s*sin(a)*62,15,cos(a)*58],2.2,light)
   }
   at([s*54,7,7],()=>sized(s,1,1,()=>{
    plaque([[-2,14],[7,12],[13,-6],[5,-29],[-11,-19]],13,20,brass,2,iron)
    block([5,10,6],15,24,20,gold,3)
    for(let j=0;j<3;j++)at([0,17-9*j,7-j],()=>{
     const w=38-7*j
     plaque([[-3,-4],[w-10,4],[w,14-j*2],[w-4,-1],[w-12,-7],[2,-11]],7,9,j? 'e8d9d2/b':'fff0e4/b',1.7,steel)
    },0,5+j*2)
    pin([2,4,15],4,gilt)
   }))
  }
  at([0,18,56],()=>{
   plaque([[-16,9],[0,17],[16,9],[15,-6],[0,-17],[-15,-6]],5,10,gold,2.5,brass)
   rod([0,0,4],[0,0,10],12,mail,8)
   rod([0,0,9],[0,0,13],10,gold,8,9)
   bead([0,0,13],7,7,4,'ffaf37/e',8,5)
   for(let x of [-4,4])line([[x,7,15],[x,0,17],[x,-7,15]],1.12,brass)
  })
 })
}
function apron(){
 lathe([[53,72,43],[59,72,45],[77,66,46],[95,59,39]], [brass,iron,mail],16)
 panel([0,.09,.41,.83,.93,.99,1],12,(u,t)=>{
  const a=(2*u-1)
  return [a*(44+10*t),89-(52-10*a*a)*t,46+9*t-14*a*a+2*cos(a*3*PI)]
 },(k,i)=>i===0||i===11||k===0||k===4?russet:k===5?gold:hide,4,seam)
 for(let s of sides){
  line([[s*37,83,40],[s*41,54,42],[s*42,46,44],[s*27,40,52],[s*18,39,55]],.87,cord)
  pin([s*35,79,42],2.5,gilt)
 }
 at([-22,66,53],()=>{
  block(O,28,21,7,chestnut,3)
  block([0,7,4],30,7,4,seam,1)
  for(let i=0;i<2;i++){
   rod([i*11-6,1,2],[i*11-7,19,4],3.2,i?brass:steel,7)
   pin([i*11-7,19,4],3.4,i?silver:iron)
  }
  rib([-8,-9,6],[8,-9,6],1,cord)
 },-16,4)
}
function pannier(){
 // Alternate the over/under order of the eight hoops. Two straps, not a
 // vertex-deformed cape, transmit the weight to the torso.
 at([0,112,-61],()=>{
  lathe([[-43,28,20],[-37,35,23],[30,46,30],[36,45,29]], [seam,bark,hide],16)
  for(let i=0;i<7;i++){
   const h=-34+i*10
   const weave=steps(25,k=>{
    const t=k/24*tau,off=1.8*cos(k*PI+i*PI)
    return [(36+i*1.7+off)*sin(t),h,cos(t)*(24+i*1.14+off)]
   })
   pipe(weave,4.4,i%2?larch:'ca8550/w',6,Y,.75)
  }
  for(let i=0;i<12;i++){
   const a=i*tau/12
   pipe([[34*sin(a),-39,23*cos(a)],[47*sin(a),34,31*cos(a)]],3.2,oak,6)
  }
  for(let [h,w,d] of [[-38,37,25],[31,48,33]])lathe([[h-4,w-2,d-1],[h-2,w,d],[h+3,w,d],[h+5,w-2,d-1]],[iron,copper,brass],16)
  for(let i=0;i<5;i++)at([(i-2)*13,33,-4+7*(i%2)],()=>{
   lathe([[-2,11,8],[7,14,10],[16+(i%3)*4,9,8],[21+(i%3)*4,2,4]], [iron,i%2?brass:steel,i%2?gold:silver],6)
  },i*57,i*14-26)
  at([-21,0,-33],()=>{
   rod([0,-35,0],[0,56,0],5,oak,7,4.1)
   pipe([[-29,47,0],[-8,55,0],[5,55,0],[14,50,0],[23,39,0]],[2,8,9,7,.25],iron,7)
   block([1,54,0],16,15,16,steel,2)
   block([1,53,-8],9,7,4,brass,1)
  },0,17)
  for(let s of sides){
   strap([[s*37,44,34],[s*34,25,-23],[s*29,-31,-24],[s*28,-44,1]],7,hide,cord)
   block([s*32,4,-27],15,14,5,brass,1)
   block([s*32,4,-30],10,8,3,seam,1)
  }
 },0,0,-7)
}

// The open hood surrounds the white braids. Build an inner return to avoid
// seeing a paper-thin rim from behind the ears.
function cowl(){
 at([0,234,0],()=>{
  const arches=[[-87,5,12,-17],[-73,39,42,-9],[-37,59,59,1],[5,64,65,6],[36,59,61,4],[57,54,55,3]]
  const arch=([z,w,h,y],a)=>{
   const edge=z>40?1:0
   const v=cos(a),u=sin(a)
   return [u*w,y+h*v+(v>0?edge*v**12*5:0),z-abs(u)*edge*21+min(0,v)*edge*45]
  }
  const count=24
  loft(arches.map(row=>steps(count,i=>arch(row,tau*i/count))),
   (j,i)=>i%5===3?pine:j===1||j===2?spruce:pine,false)
  const rim=steps(count+1,i=>arch(arches.at(-1),tau*i/count))
  const inner=rim.map(([x,y,z])=>[x*.903,y*.89,z-4])
  loft([rim.slice(0,-1),inner.slice(0,-1),inner.slice(0,-1).map(([x,y,z])=>[x*.91,y*.94,z-38])],[moss,spruce],false)
  bead([0,-5,-48],39,43,21,spruce,12,5)
  pin([0,-17,-87],5,moss)
  pipe(rim,3.18,cream,7)
  pipe(inner,2.32,moss,6)
  for(let i=0;i<count;i+=2)beadwork(rim[i],rim[i+1],3,gilt,.8)
  for(let s of sides){
   pipe([[0,35,59],[s*19,32,56],[s*38,24,47],[s*49,13,28]],[3,4,3,2],gold,7)
   frond([s*19,32,58],[s*36,46,45],5.6,spruce,spring,Z,true)
   frond([s*29,29,52],[s*50,36,34],5,spruce,moss)
   const path=[[0,62,57],[s*16,64,30],[s*28,60,0],[s*36,47,-37],[s*26,26,-69],[0,-12,-88]]
   pipe(path,[.55,2.25,2.7,3.16,2.17,.57],moss,6)
   for(let j=0;j<2;j++)frond([s*(4+j*10),-15+j*12,-85+j*4],[s*(28+j*11),4+j*14,-78+j*11],6,moss,pine,[0,0,-1],true)
   pipe([[s*6,29,60],[s*21,29,59],[s*36,24,52],[s*44,19,41]],[1,3.8,4.6,.72],gold,7)
   frond([s*16,31,60],[s*36,40,54],4.43,moss,spring,Z,true)
  }
  socket([0,33,61],8,10,leafGem)
 })
}
function leaves(){
 for(let s of sides){
  piece('20.pauldron'+s)
  at([s*51,151,0],()=>sized(s,1,1,()=>{
   bead([-3,1,0],28,14,29,spruce,10,5)
   // Overlapping scales fan backwards from the mantle seam. On the draw
   // side keep the edge short, clear of the string and the quiver mouth.
   for(let i=-2;i<=2;i++){
    const a=i*.61
    const t=i===-2?16:0
    const p=[-15,13+3*cos(a),15*sin(a)]
    const q=[(37-(s<0?5:0))*cos(a),-17-5*cos(a)+t,37*sin(a)-9]
    frond(p,q,13-i*.6,pine,i===1?spring:moss,[cos(a),.68,sin(a)],i===1)
   }
   pipe([[-19,9,17],[-12,15,11],[3,15,4],[13,10,-8],[14,6,-19]],[5,6,6,5,2],moss,7)
   frond([-15,10,19],[14,-9,33],11,pine,moss,Z,true)
  }))
 }
}
function doublet(r){
 const fox=r===5, w=waists[r],h=150
 lathe([[81,w+1,32],[94,w,33],[113,w,34],[132,w+7,38],[h+3,w+10,41],[h+15,w,33],[h+27,27,26]],
  fox?[lining,velvet,'4f3440/t','583946/t',velvet,teal]:[spruce,pine,spruce,pine,pine,spruce],18)
 const c=fox?teal:pine,edge=fox?jade:moss
 for(let s of sides){
  line([[s*22,99,29],[s*24,119,31],[s*35,139,26],[s*39,h+8,10]],1.4,fox?chestnut:russet)
  if(!fox)strap([[s*37,h+15,19],[s*25,h+7,34],[s*9,h-2,44],[-s*11,h-16,41]],8,moss,cream)
 }
 if(!fox){
  strap([[-54,150,-53],[-46,160,-29],[-41,162,4],[-40,153,25],[-32,139,33],[-14,124,39],[6,110,38],[35,94,14]],6,hide,cord)
  socket([-8,131,44],8,11,leafGem)
 }else{
  // One folded front with a side fastening. Keep the scarf clear of the obi.
  strap([[37,154,18],[25,145,36],[8,136,43],[-10,126,40],[-28,107,25]],4,velvet,chestnut)
  socket([24,144,38],5,7,moon)
  sashBow([-22,96,34],teal,gold)
 }
 lathe([[h-1,29,35,0,-2,-.19],[h+9,41,40,0,1,-.19],[h+15,42,41,0,2,-.12],[h+22,38,39,0,1,-.07],[h+28,35,35],[h+34,30,32]],
  [c,edge,c,edge,c],16)
 if(fox){
  strap([[-36,163,14],[-19,158,38],[12,161,41],[34,165,21]],7,teal)
 }
 belt(r)
}
function splitSkirt(r){
 const fox=r===5
 const c=fox?velvet:spruce,face=fox?'55405a/t':pine
 const hem=fox?snow:cream
 lathe([[61,47,36],[71,47,37],[91,38,32]], [lining,c],16)
 // Overlap at the back, leave the front open for boots and the route token.
 for(let s of sides)for(let j=2;j>=0;j--){
  const a=s*(.26+j*.92)
  panel([0,.46,.82,.91,.982,1],7,(u,t)=>{
   const b=a+s*((1.15*u-.19)+t*.32)
   const length=fox?36+14*j+7*u+4*sin(PI*u):49+9*j-14*u+sin(PI*u)*5
   const radius=40+(fox?21:23)*t+t*sin(t*3)*3
   return [sin(b)*radius,89-length*t,cos(b)*(40+17*t)+2*cos(u*PI*3)]
  },(k,i)=>k===4?seam:k===3||i===0?hem:k===2&&j===0?(fox?teal:moss):i<=2?face:c,2.5,c)
  if(j===0&&!fox){
   const tip=[s*32,44,49]
   line([[s*11,87,42],[s*20,65,45],tip],[1,.91,.47],fox?jade:gold)
   frond(add(tip,[0,13,0]),add(tip,[s*9,3,-3]),3.5,fox?teal:moss,fox?jade:spring)
  }
 }
}
function quiver(){
 // Follow the mantle slope. Join the mouth and heel clips to the strap
 // emerging from the doublet, even when the torso slot has been changed.
 strap([[-39,158,-25],[-42,161,-44],[-47,157,-62],[-53,149,-76],[-58,143,-81]],6.5,hide,cord)
 strap([[-5,107,-26],[-12,102,-64],[-17,96,-95],[-26,90,-119]],5.1,hide,cord)
 mount('h2',()=>{
  // Rolled open mouth with a dark leather lining around the three shafts.
  lathe([[-58,15,14],[-54,21,19],[-47,20,19],[29,23,22],[36,25,24],[40,24,23],[40,20,19],[12,19,18]],
   [brass,russet,hide,gold,brass,cord,seam],14)
  for(let j of [-40,21])lathe([[j,22],[j+4,24],[j+7,22]], [seam,russet],14)
  for(let s of sides){
   pipe([[s*14,-37,-13],[s*16,0,-16],[s*17,20,-17]],1.56,cord,6)
   frond([0,-14,-22],[s*11,9,-20],4.72,brass,gilt)
  }
  for(let j=-1;j<=1;j++){
   const x=j*15-7,y=92+j*5,z=-17+j*7
   rod([j*9,13,0],[x,y,z],1.9,larch,7)
   for(let side of sides)frond([x+1,y-25,z+4],[x+side*7,y-1,z+1],4.26,cream,snow)
   rib([x+1,y-25,z+4],[x+1,y-21,z+4],2.7,gold)
  }
 })
}

// White fox. The sweep grows from the sacrum, widens through the middle
// then narrows into overlapping tufts. Nothing relies on a billboard.
function bush(){
 const spine=[[0,77,-29],[-12,68,-58],[-40,63,-86],[-68,66,-102],[-92,79,-111],[-109,99,-110],[-115,122,-102],[-109,144,-94],[-94,163,-90]]
 const widths=[13,21,31,39,44,39,30,17,.32]
 pipe(spine,widths,['ad88ab/h','b491b2/h','c1a2c1/h','cbb1ce/h','e1c6df/h','ebd6ec/h',lilac,'fff4f5/h'],14,Y,.94)
 for(let i=1;i<=5;i++){
  const axis=norm(sub(spine[i+1],spine[i-1])),first=norm(cross(axis,Z)),second=norm(cross(axis,first))
  for(let j=0;j<6;j++){
   const v=rot(first,axis,j*60+23*i),k=rot(second,axis,j*60+23*i)
   const p=add(spine[i],mul(v,widths[i]*.58)),b=add(spine[i+1],mul(v,widths[i+1]*.91))
   const e=add(add(spine[i+2],mul(v,widths[i+1]*1.14)),mul(k,6))
   pipe([p,mix(p,b,.53),b,e],[4,12,11,.27],
    [i<3?'baa0bb/h':'dac4e3/h',i<3?lavender:'e5cae3/h',i===5?'fff9f6/h':i===4?lilac:'dbc6e5/h'],7,v,.58)
  }
 }
 for(let i=-2;i<=2;i++)pipe([[-113+i*6,103,-106+i*7],[-122+i*7,122,-98+i*8],[-117+i*7,144,-93+i*9],[-94+i*6,165-4*abs(i),-86+i*10]],[7,12,8,.1],i%2?lilac:'fff8fa/h',8)
 rib([0,73,-26],[-7,71,-49],20,teal)
}
function ribbons(){
 // The ends of the obi start in the same side knot. They lie on the
 // skirt rather than hanging from the shoulder or intersecting the tail.
 strap([[-18,106,31],[-27,97,35],[-36,82,36],[-42,69,36]],7.5,teal,jade)
 strap([[-24,106,29],[-33,97,28],[-44,84,26],[-51,71,24]],5.6,jade,teal)
 tassel([-42,69,36],-1,.52)
}
function cloudSleeves(){
 for(let s of sides){
  piece('20.pauldron'+s)
  at([s*50,141,0],()=>sized(s,1,1,()=>{
  bead([1,-2,0],24,16,23,'eadad9/t',11,5)
  for(let i=-2;i<=2;i++){
   const a=i*.69
   pipe([[-10,8,13*sin(a)],[12*cos(a),6,22*sin(a)],[23*cos(a),0,26*sin(a)],[28*cos(a),-11,27*sin(a)-4]],
    [7,10,8,.18],[lavender,lilac,'fff8f8/h'],7,[cos(a),0,sin(a)],.62)
  }
  pipe([[-12,6,13],[-6,1,21],[5,-6,24],[16,-11,21]],[3.6,3.9,3.3,1.1],teal,6)
  if(s<0){
   ring([4,-9,25],4.2,1.2,gold)
   bead([4,-14,25],4.7,4.7,4.7,gilt,8,4)
   pin([4,-16,29],1.3,brass)
  }
 }))
 }
}
function sakura(){
 at([-45,245,51],()=>{
  rod([7,-9,0],[-16,19,-13],1.8,brass,6)
  for(let i=0;i<5;i++)at(O,()=>{
   pipe([[0,0,0],[0,6,1],[0,9,1],[0,11,0]],[1.5,4,3.8,1.2],i%2?'ef9caf/t':'ffccda/t',7,Z,.53)
  },0,i*72)
  pin([0,0,3],4.1,gold)
  line([[-8,0,-3],[-11,-12,-2],[-11,-18,-2]],.97,gold)
  bead([-11,-18,-2],2.5,4,2.5,moon,7,4)
 },-18,14)
}

export function hairDetails(r,guard=false){
 if(guard||r===1){
  const dwarf=r===1
  for(let j=-5;j<=5;j++){
   const a=j*.256,x=sin(a),z=-cos(a)
   const start=dwarf?54:47
   const p=(d,h)=>[x*d,h,z*d]
   pipe([p(start,18),p(start+1,-4),p(start+2,-23),p(start+8,-36),p(start-2,-48+abs(j))],[9,14,13,9,.29],
    dwarf?j%2?'872d18/h':'a13714/h':j%2?'5a2c24/h':'78402c/h',8,[x,0,z],.6)
  }
  if(dwarf)for(let s of sides){
   for(let j=0;j<3;j++){
    const x=s*(19+j*5)
    pipe([[x,-38,71],[x-s*5,-49,77],[x+s*3,-56,72],[x,-69,66]],[4.2,5.1,4,.14],j%2?'dc5218/h':'f47927/h',7)
    pipe([[x,-79,59],[x-s*6,-90,63],[x-s*3,-104+j*3,48]],[4.5,6.2,.12],j%2?'c34710/h':'ed6527/h',7)
   }
   for(let j=0;j<3;j++)pin([s*(13+8*j),-72,71+3*(j%2)],1.8,j%2?copper:light)
  }
 }else if(r===2){
  // White hair must span the opening even in the hoodless wardrobe sets.
  bead([0,31,20],43,28,31,'cdc0cf/h',15,7)
  for(let s of sides){
   for(let j=0;j<3;j++){
    pipe([[s*2,50-j*3,14],[s*11,52-j*4,31],[s*21,43-j*4,44],[s*38,30-j*3,43],[s*45,14-j*2,31]],[10,9,8,8,.26],
     j%2?'fbf2e7/h':'e5dfe9/h',7,Z,.69)
   }
   for(let j=0;j<4;j++){
    const x=s*(41-(j%2)*3),y=-16-j*11
    pipe([[x-s*6,y,53+j*2],[x+s*4,y-6,57+j*2],[x+s*6,y-13,56+j*2]],[1.5,4.8,.21],j%2?'d9cacc/h':snow,6)
   }
   for(let j=0;j<2;j++)pipe([[s*39,-65,58],[s*(37+j*7),-76,61],[s*(35+j*9),-91,56]],[4,5.3,.2],j?lilac:snow,6)
  }
 }else if(r===5){
  bead([0,40,14],39,14,28,'f1ddec/h',12,6)
  // A swept parting. The locks split, overlap and feather out at
  // different heights instead of ending in a horizontal ring at the nape.
  for(let i=-4;i<=4;i++){
   const t=i*.286,x=sin(t),z=-cos(t),fall=sin(1.9*i+.42)
   const path=[[10+x*19,50,z*8-2],[8+x*44,39,z*45-7],[x*56-4,16,z*53-12],
    [x*57-10,-15,z*59-13],[x*68-5,-38+fall*5,z*67-21],[x*76+6,-62+fall*10,z*75-30],
    [x*75+23,-74+fall*9,z*82-39]]
   pipe(path,[6.5,12,15,16,14,9,.17],
    i%2?['f9f4ff/h',lilac,'e6d9f3/h',lavender,'ddcae4/h',lilac]:['fff7fd/h',lilac,'eaddf7/h','dfd1e7/h',lilac,'fff3fa/h'],9,[x,0,z],.8)
   if(i%2)pipe(path.slice(1,6).map((p,k)=>add(p,[x*10,2-k,z*(k===4?5:12)])),[.2,1.6,1.2,1.7,.18],'fff8fb/h',6)
  }
  for(let s of sides)for(let j=0;j<3;j++){
   pipe([[s*39,7,37-j*9],[s*(48+j*3),-22,30-j*10],[s*(56+j*7),-35,16-j*10],[s*(63+j*6),-44,-17-j*13],[s*(67+j*6),-42,-47-j*15]],
    [5,11,10,7,.13],j%2?lavender:lilac,7)
  }
 }
}

// The thigh and lower leg meet at a real knee, on either side of the
// garment. Keep landmarks in post-proportions space for the leg solver.
export function legs(r,width=ankles[r]){
 const c=[navy,iron,spruce,null,null,velvet][r],w=[19,22,15,0,0,15.5][r]
 const lift=[13,10,15,0,0,14][r]
 for(let s of sides){
  const x=ankles[r]*s,hip=[x*.68,86+lift,0],ankle=[s*width,24,0]
  const knee=width===ankles[r]?[x*.93,56,13]:add(mix(hip,ankle,(hip[1]-56)/(hip[1]-24)),[0,0,13])
  piece('body.thigh'+(-s))
  pipe([hip,mix(hip,knee,.28),mix(hip,knee,.75),knee],[w*1.08,w*1.13,w,w*.9],c,12)
  bead(hip,w,w,w,c,9,4)
  piece('body.shin'+(-s))
  bead(knee,w*.98,w*.91,w,r===1?iron:c,10,6)
  pipe([knee,mix(knee,ankle,.41),ankle],[w*.93,w*1.03,w*.88],r===1?seam:c,10)
  if(r>1)for(let j of [0,1])at(add(knee,[0,-3-j*6,-2]),()=>{
   lathe([[-3,w+1],[-1,w+2],[2,w+1],[3,w-.7]], [seam,r===5?teal:hide,russet],12)
  },0,0,15)
 }
}

export function baseSet(r,clone,guard=false,width=ankles[r]){
 piece('00.skull')
 if(guard)kettle()
 else if(r===0)clone('00.skull','02')
 else if(r===1)furnaceHelm()
 else if(r===2)cowl()
 else sakura()
 piece('10.torso')
 if(r<2)cuirass(r,guard)
 else doublet(r)
 if(r<2)spaulders(r,guard)
 else if(r===2)leaves()
 else cloudSleeves()
 piece('30.skirt')
 if(r===0)fauld(guard)
 else if(r===1)apron()
 else splitSkirt(r)
 boots(r,guard,width)
 piece('50.cape')
 if(r===1)pannier()
 else if(r===5){
  ribbons()
  piece('50.tail')
  bush()
 }else{
  mantle(r,guard)
  if(r===2){
   piece('50.carry')
   quiver()
  }
 }
}

// The civil guard carries the crown's colours, but the pot helm, damaged
// rim, shorter mail and plain blade must read differently from Leon.
function kettle(){
 at([0,235,0],()=>{
  lathe([[6,63,64],[10,67,68],[13,64,64],[18,58,57],[24,56,54],[43,47,45],[54,32,31],[58,10,12]],
   [mail,gold,silver,gold,steel,iron,steel],16)
  for(let s of sides){
   for(let i=1;i<=4;i++)pin([s*57*sin(i*.39),21,56*cos(i*.39)],2.04,gilt)
   pipe([[s*49,13,15],[s*47,-9,18],[s*41,-31,23],[s*33,-44,31]],
    [10,14,11,4],[iron,steel,mail],7)
   strap([[s*40,-17,32],[s*30,-37,45],[s*16,-50,46],[0,-53,43]],4.5,hide)
   pin([s*44,-20,30],3.1,gold)
  }
  pipe([[0,18,57],[0,38,49],[0,54,32],[0,59,2]],3.9,brass,7)
  lathe([[56,14],[60,14],[64,9],[72,9]],[brass,gold,gilt],9)
  for(let j=-2;j<=2;j++){
   const x=j*6.5
   pipe([[0,69,0],[x*.52,78,-7],[x,84,-25],[x*1.13,77,-47],[x,60,-64],[x*.6,48,-74]],
    [5,7,9,8,6,.27],j%2?azure:blue,7,Y,.78)
  }
  pin([0,23,57],3,gilt)
 })
}
export function guardKit(width){
 baseSet(0,null,true,width)
 piece('body.torso')
 at([-47,91,14],()=>{
  block([0,-13,0],27,28,18,hide,4)
  block([0,-5,9],28,13,6,chestnut,3)
  block([0,-8,13],5,12,4,brass,1)
 },-30,2)
 // Two clips carry the empty scabbard on top of the banner. The upper
 // one continues the cross-body strap, the lower one runs to the belt.
 piece('50.carry')
 strap([[44,164,-12],[41,165,-37],[42,154,-59],[43,135,-91]],6.3,hide,cord)
 strap([[38,105,-19],[44,102,-57],[34,99,-90],[19,82,-121]],5.6,hide,cord)
 mount('u4',()=>{
  slab([[-86,3,6,2],[-77,11,7,3],[38,12,9,3],[45,13,9,3]], [brass,hide,gold])
  slab([[44,14,10,3],[48,14,10,3],[48.5,10,6,2],[44,10,6,2]],[brass,gilt,seam])
  for(let s of sides)line([[s*9,40,-9],[s*9,-36,-9],[s*7,-71,-8]],1.28,chestnut)
  for(let h of [-57,9]){
   block([0,h,0],26,8,20,brass,2)
   block([0,h,11],21,8,17,hide,2)
   for(let s of sides)pin([s*7,h,-10],1.86,gilt)
  }
 })
 piece('body.shield')
 const edge=[[0,73],[19,66],[22,53],[35,44],[51,44],[45,-23],[28,-53],[0,-75],[-28,-53],[-45,-23],[-51,55]]
 plaque(edge,12,15,gold,3.4,brass)
 plaque(edge.map(([x,y])=>[x*.875,y*.9]),15,6,navy,2.1,mail)
 plaque(edge.map(([x,y])=>[x*.8,y*.84]),15.6,3,blue,1.07,navy)
 // Stitches break off exactly where the leather was cut from the top corner.
 line([[18,65,11],[21,53,11],[35,44,11],[50,44,11]],2,hide)
 for(let [x,y] of [[16,56],[22,47],[33,40],[40,39]])pin([x,y,14],1.35,cord)
 for(let i=4;i<edge.length+1;i++){
  const p=edge[i%edge.length],q=edge[(i+1)%edge.length]
  const n=Math.ceil(Math.hypot(p[0]-q[0],p[1]-q[1])/15)
  for(let j=0;j<n;j++){
   const t=(j+.44)/n
   pin([.94*(p[0]*(1-t)+q[0]*t),.953*(p[1]*(1-t)+q[1]*t),12],1.96,brass)
  }
 }
 // A leather outer skin over an ash backing. The handle rivets bear
 // against the two battens. Keep space for the knuckles behind the boss.
 plaque(edge.map(([x,y])=>[x*.91,y*.91]),-.8,3,bark,1.1,hide)
 if(!field){
  for(let n=-2;n<=2;n++){
   const x=n*15
   line([[x,-63+12*abs(n),-4],[x+.4,3,-4],[x,58-12*abs(n),-4]],.76,seam)
  }
 }
 herald([0,13,16],1.26)
 for(let s of sides){
  line([[0,-51,17],[s*14,-39,17],[s*24,-26,17],[s*31,-10,17]],[1.8,1.23,1,.42],gilt)
  for(let j=0;j<3;j++){
   const x=s*(7+j*9),y=-44+j*11
   frond([x,y,17],[x-s*1,y+10,18],2.36,gold,gilt)
   frond([x,y,17],[x+s*10,y+5,18],2.39,gold,gilt)
  }
  block([0,s*25,-13],16,8,21,iron,2)
  block([0,s*28,-6],68,11,5,hide,1)
  for(let x of [-28,28])pin([x,s*28,-9],2.85,brass)
 }
 rod([0,-25,-21],[0,25,-21],5.38,chestnut,9)
 piece('body.grip')
 handle(-34,32,6.8,hide)
 block([0,32,0],54,10,17,gold,3)
 socket([0,33,10],7,8,sapphire)
 blade([[36,11,0],[56,14,0],[128,10,0],[161,.3,0]],steel,satin)
 for(let d of [0,180])at(O,()=>plaque([[0,41],[3,59],[0,109],[-3,59]],6.3,2,iron,.35),d)
}

// Leather gussets fill the wrist and elbow at the original endpoints. The
// cuff tapers away from the hand, leaving space for wrist flexion.
export function vambrace(r,guard){
 const w=[22,25,17,0,0,17][r],plate=r===0||r===1
 const soft=r===5?teal:r===2?pine:r===1?seam:navy
 const c=r===5?velvet:r===2?hide:r===1?iron:guard?'76809d/a':steel
 if(field){
  piece('body.upper')
  lathe([[-4,w*.57],[7,w],[26,w],[32,w+1],[60,w*.75]],[soft,soft,steel,soft],8)
  piece('body.lower')
  lathe([[-9,w*.69],[6,w+2],[11,w+3],[25,w],[30,w],[44,w],[49,w+1],[62,w*.68]],
   [mail,gold,c,iron,c,gilt,mail],8)
  return
 }
 piece('body.upper')
 lathe([[-4,w*.62],[3,w],[20,w*1.03],[27,w*1.07],[34,w],[51,w*.9],[61,w*.72]],
  [soft,soft,plate?iron:seam,plate?c:soft,soft,lining],12)
 bead([0,8,0],w*1.08,w,w*1.1,soft,10,5)
 lathe([[21,w],[23,w+1.4],[28,w+1.4],[29,w]], [seam,plate?silver:russet,brass],12)
 for(let y of [36,44])lathe([[y,w],[y+3,w+1.1],[y+6,w*.94]], [plate?c:soft,plate?mail:lining],10)
 piece('body.lower')
 bead(O,w*.91,w*.87,w*.91,plate?iron:soft,10,5)
 lathe([[0,w*.84],[5,w*1.13],[10,w*1.12],[18,w*1.04],[44,w*.94],[50,w*.86],[60,w*.77]],
  [mail,gold,seam,c,iron,hide],12)
 for(let i=0;i<(plate?3:2);i++){
  const y=plate?12+10*i:16+20*i,t=w*(1.12-i*.057)
  lathe([[y,t-1],[y+1,t+1],[y+4,t+1],[y+10,t-.56],[y+11,t-2]],
   [plate?silver:brass,plate?c:chestnut,plate?c:hide,plate?mail:seam],12)
 }
 for(let i=0;i<6;i++){
  const a=i*PI/3
  pin([w*1.07*sin(a),20,w*1.07*cos(a)],2.2,plate?gold:brass)
  if(!plate&&i%2===0)at(O,()=>{
   frond([0,21,w],[0,41,w],4.7,r===5?teal:brass,r===5?jade:russet)
  },60*i)
 }
 lathe([[43,w*.91],[46,w+1],[50,w+1],[54,w*.85],[59,w*.75]], [mail,plate?gold:r===5?jade:russet,brass,soft],12)
 if(r===1)at([0,28,-26],()=>{
  block(O,21,14,3,hide,1.4)
  for(let i of [-4,0,4])line([[-8,i,-1.8],[8,i,-1.8]],.79,cord)
  for(let s of sides)line([[s*3,0,-1.9],[s*3,s*4,-1.9]],.81,cord)
 })
}
export function gripHand(r,guard=false){
 const t=[1,1.07,.87,0,0,.89][r],c=r===0?guard?iron:steel:r===1?chestnut:r===2?hide:velvet
 piece('body.fist')
 if(field){
  block([-3,0,-8],30,36,18,iron)
  for(let y of [-11,1,13])pipe([[-6,y,-9],[12,y,-8],[14,y,8],[3,y,15],[-10,y,7]],6.4,steel,5)
  pipe([[-15,5,-3],[-18,9,11],[-7,12,17]],7.5,silver,5)
  return
 }
 sized(t,t,t,()=>{
  // Metacarpals form a curved saddle behind the shaft. The first and
  // second phalanx wrap its opposite side; tips turn back into the palm.
  slab([[-18,11,8,4,-4,-11],[-10,15,10,5,-4,-12],[8,16,10,5,-3,-12],[17,12,8,5,-2,-11]],seam)
  bead([-13,0,-2],7.8,18,13,c,9,5)
  for(let j=0;j<4;j++){
   const y=14.1-j*9.5,w=[4.84,5.1,4.86,4.38][j],x=1.8*j
   pipe([[2,y,-13],[13-x*.32,y+.4,-9],[16-x*.33,y+.2,0],[12,y-.6,9],[5,y-.9,14],[-4,y-.8,14],[-11+x,y-.65,9]],
    [w,w*1.14,w*1.06,w,w,w*.91,w*.59],[seam,c,c,r===0?silver:c,c,seam],8,Y)
   if(r===0)at([13-x*.24,y,5],()=>block(O,11,8.7,7,steel,2),52)
   else line([[13-x*.35,y-2.7,-7],[16-x*.33,y-2.7,1],[12,y-2.7,10]],.5,seam)
  }
  pipe([[-14,-5,-8],[-18,4,0],[-17,12,10],[-11,13,17],[-4,9,19],[-2,7,18]],[7,8,7.8,7.4,6,3.45],[seam,c,c,r===0?silver:c,c],8)
  at([0,0,-19],()=>{
   block(O,23,27,6,r===0?steel:hide,4)
   for(let j of sides)pin([j*7,9,-3],1.64,r===0?silver:brass)
  })
 })
}

// All grip meshes are in palm space. Shaft marks stop short of the second
// palm. A guard can face the camera or the enemy without a one-sided relief.
function handle(lo,hi,w,c,trim=gold){
 rod([0,lo,0],[0,hi,0],w,c,10)
 for(let y of [lo+3,hi-3])rib([0,y-3,0],[0,y+3,0],w+2.6,trim)
 const count=Math.round((hi-lo)*.64)
 for(let s of sides)line(steps(count,i=>[
  w*cos(i*.69),lo+3+(hi-lo-6)*i/(count-1),s*w*sin(i*.69)
 ]),.92,s===1?seam:russet)
}
function blade(rows,c,edge){
 const section=[[-1,0],[-.65,.61],[-.19,.96],[.12,1],[.64,.64],[1,0],[.64,-.64],[.12,-1],[-.19,-.96],[-.65,-.61]]
 loft(rows.map(([y,w,x])=>section.map(([u,z])=>[x+u*w,y,z*min(6,w*.6)])),(j,i)=>
  [0,4,5,9].includes(i)?edge:[2,7].includes(i)?silver:c)
}
function lionSword(clone,inGrip){
 clone('weapon.grip',p=>p.group.startsWith('08')&&p.name!=='Tempered blade'&&p.name!=='Guard',inGrip)
 piece('weapon.grip')
 blade([[51,11,0],[72,20,0],[82,18,0],[153,15,0],[178,12,0],[202,.13,0]],'9295ae/a',satin)
 for(let s of sides){
  const arm=[[s*7,49,0],[s*21,52,0],[s*36,54,0],[s*49,60,0],[s*52,71,0],[s*45,67,0]]
  pipe(arm,[9,10,7,6,2.5,.31],[brass,gold,gilt,gold,gilt],9)
  frond([s*15,56,2],[s*32,72,1],5,gold,light)
 }
 for(let d of [0,180])at(O,()=>{
  plaque([[-7,69],[0,57],[7,69],[4,152],[0,179],[-4,152]],6.38,2,mail,.41)
  for(let s of sides){
   const path=steps(8,i=>[(i%2?-s:s)*(4.59-i*.34),80+11*i,6.95])
   line(path,1.25,gold)
   line([[s*8,76,5.58],[s*5,152,5.81],[0,178,6.3]],[.97,.85,.17],light)
  }
  socket([0,78,7],5.9,8.3,sapphire)
  pin([0,160,6.53],1.86,sapphire)
 },d)
}
function crossweave(x,y,z,unit,c){
 at([x,y,z],()=>{
  for(let s of sides)for(let a of [-1,0,1]){
   const h=unit*(1-abs(a)*.4)
   line([[a*unit*.6-h,s*(a*unit*.6+h),0],[a*unit*.6+h,s*(a*unit*.6-h),0]],1.54,c)
  }
 })
}
function mallet(){
 handle(-119,58,8.4,hide,brass)
 lathe([[-127,5],[-124,12],[-116,13],[-110,9]], [mail,brass,copper],10)
 lathe([[28,10],[42,13],[47,19],[53,20],[64,25]], [brass,copper,brass,iron],8)
 at([0,104,0],()=>{
  block(O,104,75,68,iron,8)
  for(let s of sides){
   // Polished smithing face, darker demolition face.
   block([s*49,0,0],13,86,79,copper,5)
   block([s*57,0,0],7,84,77,brass,4)
   block([s*65,0,0],13,74,69,gun,6)
   block([s*73,0,0],7,65,60,s>0?silver:steel,5)
   for(let z of sides)for(let y of sides)pin([s*48,y*28,z*39],2.85,steel)
   at([0,0,s*34],()=>{
    block(O,82,65,7,copper,4)
    block([0,0,4],73,57,4,brass,3)
    block([0,0,6],66,52,4,'532c31/a',2)
    crossweave(0,0,8,14,copper)
    for(let side of sides){
     for(let d of sides)pin([side*35,d*25,6.55],2.9,gold)
     for(let j=-1;j<=1;j++)at([side*23,11*j,7],()=>{
      block(O,9,6,6,iron,1)
      block([0,0,3],6,3,2,'ff882c/e',.51)
     },0,side*18)
    }
    socket([0,0,10],9,12,'ffc356/e')
   },s>0?0:180)
  }
  block([0,37,0],28,10,22,copper,2)
  block([0,42,0],18,3,13,steel,.9)
 })
}
function recurve(){
 for(let s of sides){
  const pts=[[0,0,0],[6,s*27,0],[14,s*45,0],[16,s*67,0],[10,s*88,0],[-6,s*106,0],[-33,s*123,0],[-56,s*139,0],[-62,s*148,0],[-58,s*157,0],[-50,s*160,0]]
  const widths=[7,8,11,9,7,6.2,5.1,4.4,4.2,2.2,.35]
  pipe(pts,widths,[hide,brass,spruce,'186444/t',spruce,'1c5c38/w','1d5036/w',gold,gilt,light],10,Z,.74)
  for(let d of sides){
   const trim=pts.slice(1,9).map(([x,y,z],i)=>{
    const t=norm(sub(pts[i+2],pts[i]))
    return [x+d*s*t[1]*widths[i+1]*.92,y-d*s*t[0]*widths[i+1]*.92,z]
   })
   pipe(trim,1.75,d>0?gilt:gold,6)
   at([12,s*40,d*7],()=>socket(O,8.4,11.5,leafGem),d>0?0:180)
   line([[9,s*28,4*d],[20,s*53,6*d],[12,s*78,6*d],[0,s*92,4*d]],[1,1.2,1.7,.27],gold)
  }
  for(let i=0;i<3;i++){
   const x=i*2+5,y=43+i*12
   frond([x,s*y,0],[x-20+i*5,s*(y+20),1],4.7,spruce,i%2?gold:spring,Z,true)
  }
  frond([-10,s*109,0],[-32,s*115,1],4.35,brass,gilt)
  for(let i of [3,6,7]){
   const dir=norm(sub(pts[i+1],pts[i-1]))
   rod(add(pts[i],mul(dir,-2.2)),add(pts[i],mul(dir,2.2)),widths[i]+1.1,gold,8)
  }
  pin([-62,s*148,0],4.9,gilt)
 }
 handle(-24,24,7.15,hide)
 rod([3,20,2],[3,20,16],2.2,brass,7)
 // Nock, shaft, head and fletching are also the airborne mesh. The local
 // arrow tip is x=114. The hook sits 63 units behind the ammo origin.
 piece('weapon.string')
 rod(O,Y,1.09,'ffe7a6/t',6,1.09,0)
 piece('weapon.ammo')
 rod([-63,0,0],[93,0,0],2.24,larch,7)
 for(let d of [-1,1])frond([-32,0,0],[-60,d*9,0],4.7,moss,spring)
 rib([-62,0,0],[-58,0,0],3.05,cream)
 rib([83,0,0],[93,0,0],3.34,gold)
 loft([[88,2],[91,8],[98,6],[114,.15]].map(([x,w])=>diamond(w,w*.61).map(([y,z])=>[x,y,z])),[brass,steel,satin])
}
function moonBlade(){
 handle(-36,31,6.87,'683e60/l',silver)
 lathe([[-46,4],[-42,11],[-36,11],[-33,7]],[iron,silver,satin],9)
 for(let s of sides){
  pipe([[0,30,0],[s*12,31,0],[s*23,36,0],[s*29,45,0],[s*26,51,0]],[9,7,5,3,.28],[iron,silver,satin,silver],8)
  line([[0,26,6],[s*13,28,6],[s*23,34,3],[s*29,45,1]],[2,1.8,1.35,.16],gold)
 }
 blade([[28,10,0],[46,13,3],[71,15,6],[103,13,5],[129,10,0],[144,6,-8],[159,.24,-22]],'67cde2/c','daffff/c')
 for(let d of [0,180])at(O,()=>{
  const t=d?-1:1
  line([[t*3,42,5.9],[t*6,71,6],[t*5,103,6],[0,129,5.86],[-t*7,144,3.58],[-t*22,159,.09]],[2.1,1.58,1.4,1.1,.82,.19],silver)
  for(let j=0;j<4;j++){
   const x=t*[4,6,6,4][j],y=54+j*17
   line([[x-5,y+6,5],[x,y,6.43],[x+5,y+6,5]],.82,satin)
  }
  socket([0,32,9],8.8,10.74,moon)
  pin([0,-39,10],3,moon)
 },d)
 tassel([0,-43,0],1,.77)
}
export function signatureWeapon(k,clone,inGrip){
 piece('weapon.grip')
 if(k===33)lionSword(clone,inGrip)
 if(k===34)mallet()
 if(k===35)recurve()
 if(k===38)moonBlade()
}

// Siege engine. Fixed points match BoardDevices.AXLE, SPOON and STONE.
// The throwing arm, load, winding crank and each wheel are separate joints.
function beam(a,b,w,d,c){
 axis(a,b,n=>{
  block([0,n*.5,0],w,n,d,c,2)
  for(let sign of sides){
   line([[w*.24*sign,3,d*.5],[w*.19*sign,n*.33,d*.5],[w*.28*sign,n*.49,d*.5],[w*.17*sign,n*.84,d*.5]],[.2,.81,.58,.11],bark)
  }
 },X)
}
function axleWheel(s,d){
 piece('body.wheel'+d+'_'+(-s))
 at([s*88.5,52,d*89.5],()=>{
  if(field){
   const section=(z,r)=>steps(16,i=>[sin(i*PI/8)*r,cos(i*PI/8)*r,z])
   loft([section(-10,40),section(-11,52),section(11,52),section(11,46),section(11,40),section(-10,40)],
    [oak,gun,iron,larch,bark],false)
   for(let i=0;i<6;i++)at(O,()=>block(O,8,86,11,i%2?oak:larch),0,30*i)
  }else{
  for(let j=0;j<12;j++)at(O,()=>{
   const wedge=[[40,11],[50,13]]
   loft([-11,10].map(z=>wedge.flatMap(([y,w],k)=>[-1,1].map(x=>[(k===0?x:-x)*w,y,z]))),j%3?oak:larch)
   block([0,50.2,0],27,4,22,gun,1)
   if(j%2===0)block([0,48,0],5.5,8,24,iron,1)
   pin([0,45,11],2,steel)
   pipe([[0,10,0],[0,25,0],[0,41,0]],[7,4,6],j%2?bark:larch,6)
  },0,j*30)
  for(let z of [-11,11])ring([0,0,z],48.5,2.1,iron,0,24)
  }
  rod([0,0,-21],[0,0,14],16,oak,10)
  rod([0,0,11],[0,0,17],17,iron,10)
  rod([0,0,17],[0,0,23],11,brass,8)
  rod([0,0,23],[0,0,27],7,gun,6)
 },s*90)
}
export function catapult(){
 const cup=[0,225.5,-107.5]
 piece('body.torso')
 for(let i=-3;i<=3;i++)block([i*19,75,0],18.5,12,242,i%2?oak:bark,2)
 for(let s of sides){
  beam([s*66,72,-132],[s*66,72,132],24,22,larch)
  beam([s*66,90,-128],[s*66,90,128],12,22,oak)
  beam([-78,64,s*99],[78,64,s*99],18,16,oak)
  rod([-96,52,s*89.5],[96,52,s*89.5],11,gun,9)
  for(let d of sides){
   const a=[s*60,84,d*88],b=[s*53,164,0]
   beam(a,b,19,19,d>0?oak:larch)
   for(let t of [.08,.68,.88]){
    const p=mix(a,b,t),dir=norm(sub(b,a))
    axis(add(p,mul(dir,-5)),add(p,mul(dir,5)),()=>{
     block([0,5,0],22,10,22,gun,1)
     pin([0,5,s*11],2.7,steel)
    },X)
   }
   for(let z of [60,117]){
    block([s*66,76,d*z],25,44,11,gun,1)
    for(let h of [66,86])pin([s*79,h,d*z],2.42,steel)
    pin([s*66,98,d*z],2.52,brass)
   }
   block([s*66,76,d*127],23,39,11,oak,1.5)
   pin([s*66,78,d*133],3.2,iron)
  }
  beam([s*53,94,-61],[s*53,94,61],12,10,iron)
  block([s*53,154,0],30,26,38,larch,3)
  block([s*53,159,0],24,20,44,iron,2)
  rod([s*63,155,0],[s*76,155,0],17,copper,9)
  rod([s*76,155,0],[s*84,155,0],12,gun,8)
  rod([s*84,155,0],[s*87,155,0],7,steel,6)
 }
 rod([-71,155,0],[71,155,0],16,gun,10)
 for(let i of [-6,-5,-4,-3,3,4,5,6]){
  const x=i*5.5
  rod([x-2.8,155,0],[x+2.8,155,0],22,i%2?'be844d/t':cord,12,22,1.53)
 }
 // The winding gear stays on the left of the rope bed. The stop bar
 // holds the offset short end when the arm returns to rest.
 beam([-57,105,90],[57,105,90],17,12,oak)
 for(const s of sides)for(const d of sides)axleWheel(s,d)
 piece('body.winch')
 rod([-72,108,-74],[84,108,-74],7,iron,8)
 rod([-23,108,-74],[23,108,-74],14,larch,9)
 for(let j=-3;j<=3;j++)rod([j*5-2,108,-74],[j*5+2,108,-74],16,cord,10)
 for(let i=0;i<10;i++)at([75,108,-74],()=>block([0,18,0],6,9,7,iron,1),0,0,i*36)
 rod([69,108,-74],[79,108,-74],16,brass,10)
 block([81,119,-74],6,28,7,iron,2)
 rod([78,131,-74],[98,131,-74],4,larch,7)
 piece('body.haul')
 for(let side of sides){
  line([[side*5,109,-83],[side*5,200,-69]],2.4,cord)
 }
 piece('body.arm')
 const heel=[0,116,60]
 beam(heel,cup,22,24,larch)
 block([0,200,-69],26,7,27,gun,2)
 for(let t of [.037,.165,.44,.78,.88,.934]){
  axis(mix(heel,cup,t-.017),mix(heel,cup,t+.017),()=>{
   block([0,4,0],26,9,28,t<.2?copper:gun,1.27)
   for(let s of sides)pin([0,4,s*14],2.36,steel)
  },X)
 }
 for(let s of sides)beam([s*11,146,15],[s*10,203,-81],4,5,iron)
 at(cup,()=>{
  lathe([[-13,16],[-9,24],[-2,38],[3,41],[9,44],[13,43]],[gun,bark,oak,larch,gun],12)
  for(let i=0;i<12;i++)at(O,()=>{
   pipe([[0,-8,24],[0,0,40],[0,10,43]],[3.33,4.1,2.68],i%3?oak:iron,6)
   if(i%3===0)pin([0,6,43],2.73,steel)
  },30*i)
 })
 piece('body.stone')
 at([0,264.5,-107.5],()=>{
  const rock=steps(9,j=>steps(14,i=>{
   const u=j*PI/8,v=i*tau/14+.17*(j%2)
   const r=(36.25+1.24*sin(16*i+7*j))*max(.003,sin(u))
   return [r*cos(v),37*cos(u),r*sin(v)]
  }))
  loft(rock,(j,i)=>['443a44','55485a','514552','392f3b','625360'][(i*23+j*7+i*j)%5])
  for(let i=0;i<3;i++)ring(O,37.4,2.18,cord,60*i,22)
  at(O,()=>ring(O,37.2,2.32,'c08549/t',0,22),0,0,90)
  for(let s of sides)pin([0,s*37,0],4.6,cord)
 })
}


// A fitted cut at anatomical landmarks, in authored units. The shoulders,
// hand sockets, centreline of the ankle, head, equipment and ground stay
// fixed. The changing cross-section is also applied to interchangeable
// coats, breeches and boots, so a mixed set closes around the same body.
const cuts = {
 h0:{waist:.868,ribs:.968,hips:.885,sleeve:.925,boot:.924,hem:8},
 h1:{waist:.926,ribs:.98,hips:.917,sleeve:.952,boot:.949,hem:6.5},
 h2:{waist:.845,ribs:.93,hips:.85,sleeve:.883,boot:.89,hem:11},
 h5:{waist:.845,ribs:.93,hips:.85,sleeve:.883,boot:.89,hem:11},
 u4:{waist:.885,ribs:.953,hips:.895,sleeve:.914,boot:.924,hem:8}
}
export function tailor(parts,name,r,width=ankles[r]){
 const c=cuts[name]
 if(!c)return
 const smooth=(a,b,y)=>{
  const t=max(0,min(1,(y-a)/(b-a)))
  return t*t*(3-2*t)
 }
 const blend=(a,b,t)=>a+(b-a)*t
 for(const part of parts){
  const [slot,joint]=part.name.split('.')
  if(!/^(torso|pauldron-?1|skirt|shin-?1|thigh-?1|leg-?1|upper|lower)$/.test(joint))continue
  const nodes=new Map()
  const fit=([x,y,z])=>{
   if(joint==='upper'||joint==='lower'){
    const g=blend(c.sleeve,1,smooth(49,60,y)*.7)
    return [x*g,y,z*g]
   }
   if(joint.startsWith('leg')){
    const a=-Number(joint.slice(3))*width
    return [a+(x-a)*c.boot,y*(1-(1-c.boot)*.71),z*blend(c.boot,1,.41)]
   }
   if(joint.startsWith('shin')||joint.startsWith('thigh')){
    const side=-Number(joint.match(/-?1$/)[0])
    const axis=side*blend(width,ankles[r]*.68,smooth(25,99,y))
    const g=blend(c.boot,c.hips,smooth(25,80,y))
    return [axis+(x-axis)*g,y,z*g]
   }
   if(slot[0]==='2'){
    // Keep the crest of each pauldron wide and lift the inner rim slightly.
    const shoulder=spans[r]*Math.sign(x)
    const amount=1.-smooth(120,170,y)
    return [shoulder+(x-shoulder)*blend(1,c.ribs,amount),y+c.hem*.51*amount,z]
   }
   const belt=95+[13,10,15,0,0,14][r]
   const ribs=blend(c.waist,c.ribs,smooth(belt,141,y))
   const trunk=blend(c.hips,ribs,smooth(63,belt,y))
   const g=blend(trunk,1,smooth(141,162,y))
   const rise=c.hem*(1-smooth(54,belt,y))
   return [x*g,y+rise,z*blend(1,g,.65)]
  }
  for(const face of part.faces){
   const [a,b,c]=face.vs=face.vs.map(p=>{
    if(!nodes.has(p))nodes.set(p,fit(p))
    return nodes.get(p)
   })
   face.n=norm(cross(sub(b,a),sub(c,a)))
  }
 }
}


// Keepsakes use the waist seam, not a free-standing brooch in front of
// the abdomen. The smith's brick pattern belongs on the inside of a cuff.
export function keepsake(r){
 if(r===1)return
 piece('body.charm')
 const x=r===0?27:20,z=r===0?39:34
 at([x,108,z],()=>{
  strap([[0,7,-9],[0,7,2],[0,0,5],[0,-7,3],[0,-7,-6]],4.2,r===5?teal:hide)
  ring([0,-4,5],4.5,1.54,brass)
  if(r===0){
   for(let s of sides)pipe([[0,-6,5],[s*4,-14,8],[s*6,-21,13],[s*7,-37+3*s,15]],
    [3.1,4.7,5,2.5],s>0?blue:cream,6,Z,.32)
  }else if(r===2){
   frond([0,-6,6],[-7,-29,12],5.1,pine,spring,Z,true)
   frond([1,-6,6],[8,-25,13],4.6,cream,snow)
  }else{
   for(let s of sides){
    line([[0,-6,4],[s*5,-12,8],[s*6,-18-4*s,13]],1.46,'c34a56/t')
    bead([s*6,-19-4*s,14],6,7,3.4,s>0?lilac:black,8,5)
   }
  }
 },r===0?12:19)
}

// Removable back pieces use the same bare shoulder and waist sockets in every
// outfit. Rear-view coordinates in this section: +Z points away from the spine.
// A fitted frame (carry) stays on the upper body. A flag, cloak or ribbon
// (cape) is free below its top seam. Neither depends on a matching coat.
function harness(width,depth,top,low,edge=brass){
 for(const s of sides){
  const x=width*s
  strap([[x*1.14,top-5,12],[x*1.12,top+2,27],[x,top,depth-4],
   [x,top-9,depth],[x,low+6,depth],[x*.84,low,depth-6],[x*.7,low,16]],5.2,hide)
  for(const h of [top-10,low+8]){
   block([x,h,depth],13,8,6,edge,1.3)
   pin([x,h,depth+3],1.6,mail)
  }
 }
 for(const h of [top-12,low+7])rod([-width,h,depth],[width,h,depth],3.4,bark,8)
}

function royalStandard(n,c,edge){
 const pair=n===1
 piece('5'+n+'.carry')
 harness(26,56,159,98)
 for(const s of pair?sides:[-1]){
  const seat=[s*26,99,56],angle=pair?-s*14:10
  at(seat,()=>{
   // One closed heel and a separated upper collar support each pole.
   rod(O,[0,168,0],3.9,larch,9,3.3)
   lathe([[-7,6],[-4,8],[13,8],[15,6]],[brass,hide,edge],10)
   for(const h of [6,43,144,160])rod([0,h-2.4,0],[0,h+2.4,0],h<50?6.2:5.1,edge,10)
   lathe([[162,3],[172,8],[185,.25]],[brass,gilt],6)
   rod([0,154,0],[s*(pair?58:75),154,0],2.5,brass,8)
   pin([s*(pair?58:75),154,0],4,edge)
  },0,angle,13)
  const upper=add(seat,rot(rot([0,43,0],X,13),Z,angle))
  rod([s*26,147,55],upper,5.6,hide,8)
  if(!pair){
   strap([[26,111,56],[0,127,63],upper],5.4,hide,cord)
   socket([5,122,65],7,8,sapphire)
  }
 }
 piece('5'+n+'.cape')
 for(const s of pair?sides:[-1]){
  at([s*26,99,56],()=>{
   const length=pair?82:113, width=pair?54:72
   function ripple(u,v){
    const wave=sin(u*PI*3+v*1.6)*(.3+5.1*v)
    const notch=pair?15*abs(u*2-1):18*(1-abs(u*2-1))
    return [s*(3+u*width+2*v),154-(length+notch)*v,1+wave]
   }
   panel([0,.055,.31,.73,.90,.969,1],16,ripple,(j,i)=>i===0||i===15||j===0||j===5?edge:j===4?brass:c,2.4,c)
   for(let u of [.12,.5,.88]){
    const [x]=ripple(u,0)
    rod([x-2,154,0],[x+2,154,0],3.7,hide,8)
   }
   // The crest follows the same corrugation as the flag.
   place(([x,y,z])=>add(ripple(.5+x*s/width,.44-y/length),[0,0,z*.58+1.25]),()=>{
    if(pair)herald(O,.89,false)
    else{
     for(let i=-3;i<=3;i++){
      const a=i*.45
      frond([sin(a)*11,cos(a)*11,1],[sin(a)*29,cos(a)*30,1],3.8,gold,gilt)
     }
     bead([0,2,1],12,12,2,gold,10,4)
     for(let j=0;j<3;j++)line([[-23+j*5,-4-j*6,2],[0,-5-j*6,2],[23-j*5,-4-j*6,2]],1.6,edge)
    }
   })
  },0,pair?-s*14:10,13)
 }
}

function courtCape(n,c,edge){
 piece('5'+n+'.cape')
 const short=n===4, lake=n===5
 // Nightwatch wraps the shoulders. The short mantle has a V-slit for
 // riding, and the long one carries two embroidered waterlines.
 function fold(x,t){
  const pleat=sin(x*PI*4-.3+t*.45)*5
  const bottom=short?67+16*abs(x)+24*max(0,1-abs(x)*5):
   lake?21+20*x*x+5*cos(x*PI*3):35+23*abs(x)+10*x
  return [x*(55+t*(lake?48:short?33:25))+t*t*(short?-6:9),
   159+(bottom-159)*t-(1-t)*5*abs(x),
   38+(short?60:81)*t+10*sin(PI*t)-13*x*x+pleat*(.46+.85*t)]
 }
 panel([0,.09,.33,.64,.88,.93,.974,1],32,(u,v)=>fold(2*u-1,v),
  (j,i)=>j===6||i===0||i===31?edge:j===4?brass:c,2.9,short?'471e32/t':navy)
 for(const s of sides){
  strap([[s*38,153,12],[s*39,156,26],fold(s*.66,.08)],6,hide)
  socket(add(fold(s*.66,.08),[0,0,1]),5,6,edge)
 }
 if(lake){
  for(let j=0;j<2;j++)line(steps(41,i=>add(fold((i-20)*.045,.70+j*.09+.031*cos(i*PI/6)),[0,0,1])),1.4,edge)
 }
 if(short){
  for(const s of sides)line([fold(s*.9,.54),fold(s*.52,.78),fold(s*.21,.59)],2.1,edge)
 }else{
  place(([x,y,z])=>add(fold(x/73,.414-y/130),[0,0,z+1]),()=>{
   if(lake)herald(O,.92,false)
   else{
    pipe(steps(17,i=>{const a=(i-8)*.25;return [-20*cos(a),20*sin(a),1]}),
     steps(17,i=>.38+5.6*sin(PI*i/16)),silver,6,Z,.26)
    for(const [x,y,w] of [[2,8,4.6],[16,-1,3.2],[-2,-8,2.5]])at([x,y,1],()=>plaque(diamond(w,1.48*w),1.5,2,edge,.3))
   }
  })
 }
}

// A cast frame bears the weight. The stacks have open, flared collars.
// Only a firebox and raw crystals use a luminous finish.
function flue(p,rise,band){
 at(p,()=>{
  lathe([[0,9],[5,11],[9,9],[rise-8,8],[rise-6,11],[rise,11],[rise,7],[rise-11,6]],
   [iron,brass,gun,copper,band,brass,black],10)
  lathe([[rise-12,6],[rise-10,6]],black,10)
 })
}
function pressureDial(p){
 at(p,()=>{
  bead(O,11,11,5,brass,12,5)
  bead([0,0,3],8.8,8.8,3,snow,10,4)
  for(let i=-2;i<=2;i++)pin([sin(i*.73)*7,cos(i*.73)*7,5.7],.83,gun)
  line([[-2,-2,6],[3.2,5,6]],1.18,'ad3422/l')
  pin([0,0,6.6],1.64,iron)
 })
}
function foundry(n,c,edge){
 piece('5'+n+'.carry')
 harness(29,55,151,92,n===5?copper:brass)
 // Space the upper valves off the hair, with two rails under the rear case.
 const depth=n===4?96:84
 for(const s of sides){
  block([s*24,115,65],8,64,31,oak,2)
  for(const h of [99,137])rod([s*25,h,53],[s*25,h,depth-1],4.5,brass,8)
 }
 at([0,111,depth],()=>{
  if(n===4){
   // Two staggered pick heads, each shaft passing through the leather rack.
   block([0,0,-5],71,75,15,bark,4)
   for(const s of sides){
    at([s*4,7+s*5,8+s*6],()=>{
     rod([0,-55,0],[0,57,0],4.8,oak,9)
     for(const h of [-53,-37,42,55])rod([0,h-2,0],[0,h+2,0],5.6,brass,9)
     pipe([[-50,35,0],[-26,48,0],[-7,50,0],[10,50,0],[31,47,0],[43,42,0]],
      [1,6.2,7.8,7.8,7,11],s===1?silver:steel,7,Z,.75)
     block([0,50,0],16,15,14,brass,3)
     pin([0,50,7],2.4,edge)
     line([[31,48,5],[42,42,8]],2,silver)
    },0,s*33)
   }
   for(const h of [-23,23]){
    strap([[-34,h,-5],[-35,h,12],[-26,h,21],[27,h,21],[36,h,12],[34,h,-5]],7,c,edge)
    block([0,h,20],14,15,3,brass,2)
    pin([0,h,23],2.6,gilt)
   }
  }else if(n===2){
   // Faceted ore emerges from an open box with an inner lip and corner guards.
   slab([[-37,34,18,4],[-30,42,25,5],[17,44,26,5],[20,46,28,6],
    [28,46,28,6],[28,39,21,5],[10,37,18,5]],[brass,c,brass,steel,edge,iron])
   for(const s of sides)block([s*31,-6,26],6,53,5,brass,1.5)
   for(const j of [-1,1,0])at([j*21,15,7+abs(j)*4],()=>{
    const h=j===0?65:47+j*5
    lathe([[-7,9],[17,14],[h-20,11],[h,1]],[navy,'207ea3/a','68e7fb/c'],6)
    frond([4,18,13],[0,h-5,3],2.8,'4194cf/a','d6fbff/b')
   },0,-j*16,22)
   strap([[0,-36,15],[0,-31,27],[0,19,27]],8,hide)
   socket([0,0,29],9,12,'54cfff/c')
  }else if(n===3){
   // A sprung horizontal boiler, with straps under the cylinder and a feed pipe.
   block([0,-15,-6],79,54,20,iron,7)
   at([0,3,11],()=>{
    lathe([[-48,19],[-43,27],[-36,28],[36,28],[43,27],[48,19]],[brass,c,gun,c,brass],16)
    for(const h of [-30,30])rod([0,h-4,0],[0,h+4,0],30,copper,14)
   },0,90)
   flue([24,23,14],42,edge)
   pipe([[-40,-18,14],[-45,17,17],[-40,32,14],[-27,38,10],[-16,38,13],[-16,24,9]],4.6,brass,8)
   pressureDial([0,4,38])
   for(const s of sides)pin([s*29,5,41],3,edge)
  }else if(n===1){
   block(O,79,70,36,c,6)
   block([0,29,0],89,12,45,brass,4)
   for(const s of sides){
    flue([s*25,33,11],42,edge)
    block([s*30,-3,18],6,50,6,copper,2)
   }
   block([0,-10,19],48,31,6,mail,3)
   for(let j=-1;j<=1;j++)block([0,-11+j*8,23],37,3.1,2,'fe7c26/c',.83)
   pressureDial([0,15,22])
   block([0,-33,0],84,9,39,brass,3)
  }else{
   block([0,0,-8],82,64,15,iron,5)
   for(const s of sides)at([s*23,0,16],()=>{
    lathe([[-39,15],[-33,21],[-25,21],[19,21],[30,17],[35,9]],[brass,copper,c,iron,brass],12)
    flue([0,31,0],26,brass)
    for(let j=-1;j<=1;j++)block([0,j*10-3,20],22,5,4,'ff6711/c',2)
    for(const h of [-27,17])rod([0,h-2,0],[0,h+2,0],22,brass,12)
   })
   pipe([[-23,-30,11],[-23,-40,15],[-18,-44,19],[18,-44,19],[23,-40,15],[23,-30,11]],4.2,copper)
   ring([0,22,20],10,2.2,brass)
   for(const s of sides)rod([s*7,29,20],[-s*7,15,20],1.7,brass,6)
   rod([0,22,2],[0,22,23],4,brass)
  }
 })
}

// Each wing has a common root and separate membranes either side of
// the stiff radial veins. The night moth has a lower swallow tail.
function moth(s,night,c,edge){
 const root=[s*10,133,62]
 const lobes=night?
  [[[7,8],[44,45],[83,59],[130,62],[107,12],[85,-8],[19,-11]],
   [[11,-2],[74,-10],[89,-25],[95,-96],[72,-63],[42,-54],[13,-28]]]:
  [[[7,8],[33,52],[68,76],[98,79],[111,60],[107,28],[94,4],[58,-9],[11,-8]],
   [[11,-3],[56,-6],[79,-20],[74,-49],[46,-64],[24,-48],[9,-22]]]
 for(const shape of lobes){
  const border=shape.map(([x,y])=>add(root,[s*x,y,.28*x+.11*y]))
  const span=border.length-1
  const vein=(i,t)=>add(mix(root,border[i],t),[0,0,8*sin(t*PI)*sin(i*PI/span)])
  const rings=[.03,.51,.77,.91,1].map(t=>{
   const face=border.map((_,i)=>vein(i,t))
   return [...face,...face.slice().reverse().map(p=>add(p,[0,0,-2.7]))]
  })
  const dark=night?'371e5d/t':'663715/t'
  loft(rings,(j,i)=>j===3?dark:j===2?edge:j===1&&i%2===0?(night?'b376d8/t':'f2ab4d/t'):c,false)
  for(let i=0;i<=span;i++)line([root,vein(i,.51),border[i]],[2.6,1.58,1.05],dark)
  line(border,1.84,dark)
  const eye=vein(3,.64)
  for(const [z,w,h,pigment] of [[.2,9,12,dark],[1.7,6,8,edge],[3,3.3,5,night?lilac:teal]])
   bead(add(eye,[0,0,z]),w,h,1.9,pigment,8,4)
 }
}

function groveKit(n,c,edge){
 piece('5'+n+'.carry')
 harness(19,47,151,103,brass)
 if(n===1||n===3){
  for(const s of sides){
   rod([s*18,142,46],[s*10,132,64],5.4,oak,9)
   rod([s*19,110,46],[s*10,132,64],4,hide,7)
   pin([s*10,133,62],7,brass)
  }
  // The lower membrane can trail behind the runner, the hinge cannot.
  piece('5'+n+'.cape')
  for(const s of sides)moth(s,n===3,c,edge)
 }else if(n===2){
  // The star quiver seats diagonally between two broad leather loops.
  strap([[20,144,41],[32,151,68],[39,152,97]],7,hide,cord)
  strap([[-19,110,44],[-12,104,68],[-8,91,91]],6,hide)
  at([16,118,89],()=>{
   lathe([[-53,11],[-47,19],[-38,18],[28,22],[38,25],[45,25],[45,19],[22,16]],
    [brass,hide,c,hide,edge,silver,seam],14)
   for(const h of [-36,28])rod([0,h-3,0],[0,h+3,0],h<0?19:23,brass,12)
   for(const s of sides)frond([0,-33,17],[s*14,10,16],5,moss,edge)
   socket([0,3,21],7,12,'81c9fd/c')
   for(let j=-1;j<=1;j++)at([11*j,28,5-abs(j)*5],()=>{
    const reach=57-j*6
    rod(O,[0,reach,0],1.65,oak,7)
    for(const s of sides)frond([0,reach-23,0],[s*5,reach-1,0],3.7,silver,edge)
    pin([0,reach,0],2.3,edge)
   },j*25,-7*j)
  },0,-32,13)
 }else if(n===4){
  // Wicker around an open hollow. New shoots rise above the rim.
  at([0,112,64],()=>{
   lathe([[-34,23,15],[-29,28,17],[25,37,23],[29,31,17],[20,29,16]],
    [hide,bark,larch,seam],12)
   for(let j=0;j<5;j++){
    const w=28.6+2.3*j
    pipe(steps(21,k=>{
     const a=tau*k/20,d=1.4*cos(PI*(j+k))
     return [(w+d)*sin(a),-26+12.6*j,(w*.64+d)*cos(a)]
    }),j===4?4.2:3.8,j===4?c:j%2?larch:'cd9050/w',5,Y)
   }
   for(let i=0;i<10;i++){
    const a=tau*i/10
    rod([28*sin(a),-29,18*cos(a)],[38*sin(a),26,24*cos(a)],2.5,oak,6)
   }
   for(const j of [-1,1,0]){
    const sprout=[j*21,49+(j===0?16:j*7),40+4*j]
    const stem=[j*17,35,22]
    pipe([[j*14,16,5],stem,sprout],[2.8,2,1],moss)
    for(const s of sides)frond(mix(stem,sprout,.76),add(sprout,[s*(21+j*6),20,23]),11,pine,s===1?edge:spring,Z,true)
   }
  })
 }else{
  // Each peacock eye belongs to its own feather, following its shaft.
  at([0,116,60],()=>{
   for(let j=-3;j<=3;j++)at([0,0,-abs(j)*2],()=>{
    const h=111-abs(j)*7.5
    frond([0,2,0],[0,h,3],14,teal,j%2?c:'287e66/t')
    rod(O,[0,h-15,8],1.52,brass,6)
    for(const [z,w,y,pigment] of [[6,13,21,spring],[8,10,16,edge],[11,7,12,blue],[13,5,7,navy]])
     bead([0,h-17,z],w,y,3,pigment,9,5)
   },0,j*19,34)
   for(const s of sides)rod([0,0,3],[s*19,-8,-14],6,brass)
   socket([0,4,6],13,17,leafGem)
  })
 }
}

// Bell's knot and ceremonial equipment use the obi rather than a metal
// backpack. The tail root has its own lower-body joint in every variant.
function nineBrushes(){
 // The inner plumes rise behind the shoulders, and the side
 // plumes sweep out, then curl inwards. Keep the roots together.
 for(const j of [0,-1,1,-2,2,-3,3,-4,4]){
  const angle=.42*j, fringe=abs(j)%2, radius=132+17*fringe
  const fan=(width,turn,z)=>[width*sin(angle+turn),61+width*cos(angle+turn),z+abs(j)*12+10*fringe-8]
  const path=[[j*2,77,-29],[j*6,70,-65],[j*12,61,-122+abs(j)*6],
   fan(67,-.084,-150),fan(102,-.04,-162),fan(radius-8,.045,-155),fan(radius,.143,-146)]
  const colors=['a483a6/h','c09dcb/h','d4b6e1/h',lavender,lilac,'ffb3d7/h']
  pipe(path,[6,8,11,12,15,8,.37],colors,10)
  for(const side of sides)pipe(path.slice(2).map(([x,y,z],i)=>{
   const offset=side*[5,8,12,9,5][i]
   return [x+offset*cos(angle),y-offset*sin(angle),z-5-2*i]
  }),[3.5,5.2,6.7,4.5,.16],[lavender,lilac,'fff7fc/h','ffa6d8/h'],5)
  const tuft=path.slice(3).map(([x,y,z],i)=>[x-5*cos(angle),y+5*sin(angle),z-[8,15,11,3][i]])
  pipe(tuft,[5.2,7.5,5.3,.32],[lilac,'ffd5ed/h','ff99c9/h'],6)
  pipe([path[3],fan(93,.074,-154),fan(radius-16,.17,-146)],[6,6.8,.2],[lavender,lilac],6)
 }
}
function parasol(c,edge){
 // Closed oiled paper canopy. Alternate ridge and valley radii along
 // the bamboo ribs and bind the folded paper a third of the way up.
 const base=[-89,96,73],angle=64,slope=6
 const support=h=>add(base,rot(rot([0,h,0],X,slope),Z,angle))
 for(const [height,x] of [[-55,-17],[-33,-31]]){
  const point=support(height)
  strap([[x,107,24],[x-14,101,46],point],6.4,hide)
 }
 at(base,()=>{
  rod([0,-77,0],[0,91,0],3.4,larch)
  rod([0,-78,0],[0,-60,0],5.5,teal)
  for(const h of [-76,-60,76,85])rod([0,h-2,0],[0,h+2,0],5.8,edge,9)
  const rows=[[-18,27],[-13,28],[10,19],[18,18],[53,13],[74,5]]
  const point=([y,r],j)=>{
   const a=tau*j/24
   const w=r*(j%2?.69:1)
   return [sin(a)*w,y,cos(a)*w]
  }
  loft(rows.map(row=>steps(24,j=>point(row,j))),(k,i)=>k===0?teal:k===4?edge:(i%4<2?snow:i%2?edge:c))
  for(let i=0;i<24;i+=2)line(rows.map(row=>point(row,i)),.69,brass)
  for(const [h,w] of [[-55,6],[-33,6]])rod([0,h-4,0],[0,h+4,0],w,hide,12)
  rod([0,8,0],[0,15,0],20,'aa374b/t',12)
  at([-18,10,0],()=>tassel(O,1,.73),0,-angle,-slope)
 },0,angle,slope)
}
function moonWheel(n,c,edge){
 const r=n===2?31:33
 // Hang the wheel at the free hip, below the ends of the hair.
 for(const s of sides)pipe([[-22+8*s,108,24],[-47+7*s,99,51],[-76+14*s,103,78]],3.6,brass,7)
 at([-76,77,78],()=>{
  ring(O,r,4.3,n===2?edge:bark,0,32)
  if(n===2){
   pipe(steps(20,i=>{const a=i/19*4.27+1.82;return [25*cos(a),25*sin(a),1]}),
    steps(20,i=>.9+sin(i/19*PI)*7.8),'a7cbfa/a',7,Z,.49)
   line([[0,31,0],[1,11,4]],1.4,cord)
   socket([1,6,4],6,8,moon)
   tassel([1,0,6],1,.37)
  }else{
   for(let j=-1;j<=1;j++){
    const a=j*1.29
    const x=sin(a)*r,y=cos(a)*r
    rod([x,y,0],[x,y-11,5],1.6,edge,6)
    at([x,y-22,6],()=>{
     lathe([[-17,5],[-13,9],[-11,13],[10,13],[13,9],[16,5]],
      [brass,c,'ffae50/c',c,brass],8)
     for(const s of sides)rod([s*8,-12,9],[s*8,11,9],1.44,hide,6)
     line([[0,-15,0],[0,-22,0]],[2,3.8],c)
    })
   }
  }
  for(const s of sides)pin([14*s,28,1],5.4,brass)
 })
}
function moonKit(n,c,edge){
 piece('5'+n+'.tail')
 if(n===5)nineBrushes()
 else bush()
 piece('5'+n+'.carry')
 at(O,()=>{
  strap([[-31,108,10],[-23,110,34],[-4,111,42],[23,108,35],[31,107,11]],6.4,c)
  if(n===4)parasol(c,edge)
  else if(n===2||n===3)moonWheel(n,c,edge)
  else{
   const base=n===1?[-23,116,42]:[0,118,43]
   at(base,()=>{
    const thread=i=>{
     const a=i*tau/48
     return [21*sin(2*a),14*sin(3*a+.72),3+4*cos(5*a)]
    }
    pipe(steps(49,thread),3.2,c,7)
    line(steps(49,i=>add(thread(i),[0,0,2.7])),.8,edge)
    socket([0,0,8],6,7,n===5?moon:gold)
    if(n===1)for(const s of sides)tassel([s*13,-9,5],s,.78)
   })
  }
 },180)
}

export function alternateBack(r,n,base,trim){
 const c=base.slice(0,6)+'/t'
 const edge=trim.slice(0,6)+'/p'
 if(r===5)return moonKit(n,c,edge)
 at(O,()=>{
  if(r===0){
   if(n===1||n===3)royalStandard(n,c,edge)
   else courtCape(n,c,edge)
  }else if(r===1)foundry(n,base.slice(0,6)+'/a',edge)
  else if(r===2)groveKit(n,c,edge)
  else throw Error('No study pattern for hero '+r)
 },180)
}
