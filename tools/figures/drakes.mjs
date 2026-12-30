// Neck roots, wing shoulders and jaw hinges are authored in the same +Z
// space as the animated joints. Profiles are in sculpt units, not tile sizes.
import {piece as part,at,add,mix,pipe,lathe,loft,X,Y} from '../leon_preview/sculpt.mjs'
const ss=[-1,1], {sin,PI}=Math
const fang='ffecd0', ink='110f21/i'
const breeds={
 // hide, scale, belly, crown, membrane, iris, head height, forward reach
 82:['234576','497db2/a','afdbef','a8edff/c','3f6aa3','49ffff/e',197,122],
 97:['772723','c23d28','e7ad69','451a2a/a','c84730','ffac2d/e',175,142],
 161:['6987b3','9ebedf','e1f6ff','d0eeff/c','7199c9','43e5ff/e',143,106],
 165:['214585','2672c6','8ad8ff','ffc242/g','397ed1','49eeff/e',179,85],
 167:['302350','624995/a','bea6e8','bca7ee/c','6945ab','eb91ff/e',166,139],
 168:['99401e','f2951c/a','ffe9a1','ffce43/g','e3641d','fff667/e',242,85]
}
export function drake(k,{sphere,spike,leaf,scale,tint}){
 const [hide,plate,belly,horn,web,eye,h,z]=breeds[k]
 const nest=k===165,kit=k===161||nest,storm=k===167,sun=k===168,red=k===97
 const airborne=storm||sun||red
 const chest=kit?104:storm?175:sun?153:red?156:124
 const base=kit?47:57
 const root=kit?32:38
 part('body.torso')
 // Pelvis, tapered waist and rib cage. The long crest follows the spine.
 const hip=chest-(sun?42:storm?-21:13)
 pipe([[0,hip,-113],[0,hip,-75],[0,hip+2,-34],[0,chest,22],[0,chest,51],[0,chest,83]],
  [14,base*.79,base*.71,base,base*.96,base*.53],hide,14,Y,1.05)
 for(let j=0;j<7;j++){
  const height=hip+(chest-hip)*j/6, d=-80+21*j
  spike([0,height+base*.58,d],[0,height+base*(1.04+j*.056),d-34],11+j*.52,j%3?plate:horn)
  for(const s of ss)leaf([s*base*.68,height+26,d],[s*base*.89,height-13,d-18],15,plate,X)
 }
 // The tail starts inside the hip socket. The hatchling curls around the egg.
 part('body.tail')
 const tail=nest?[[0,hip,-67],[-61,65,-87],[-102,32,-27],[-110,23,91],[-73,20,153],[0,19,174],[59,21,151],[85,25,109]]:
  [[0,hip,-64],[7,hip-3,-118],[31,hip-16,-158],[64,hip-44,-182],[96,hip-53,-195],[130,hip-29,-198],[154,hip+7,-186]]
 pipe(tail,nest?[28,32,26,22,18,12,7,.2]:[31,27,21,17,13,8,.2],hide,10)
 for(let j=1;j<tail.length-1;j++){
  const p=tail[j]
  spike(add(p,[0,8,0]),add(p,[4,35-j*2,-11]),10-j,plate)
 }
 if(!nest)leaf(tail[5],add(tail[6],[6,20,3]),17,horn)
 for(const s of ss)for(const i of ss){
  part('body.hoof'+i+'_'+s)
  const front=i>0,x=s*(kit?35:43)
  const a=[x*.71,front?chest:hip,front?48:-61]
  const b=[x*1.37,a[1]-39,front?25:-29]
  let c=[x*1.3,35,front?81:-92], paw=[x*1.31,16,front?91:-73]
  if(airborne){
   const lead=storm?66:red?-4:32
   c=[x*1.58,front?chest-66:hip-72,front?51+lead:-113]
   paw=add(c,[s*7,-16,front?22:-12])
  }
  if(nest&&front){
   c=[s*46,102,104]
   paw=[s*28,96,128]
   b[0]=s*62;b[1]=100;b[2]=74
  }
  pipe([a,b,c,paw],[front?24:33,front?23:29,14,17],hide,10)
  sphere(b,front?21:28,front?21:32,28,plate)
  spike(b,add(b,[s*13,19,-36]),11,horn)
  sphere(paw,20,15,20,plate)
  for(let j=-1;j<=1;j++){
   const p=add(paw,[j*11,-2,10])
   const reach=front?1:airborne?-1:1
   pipe([p,add(p,[j*3,3,12*reach]),add(p,[j*7,airborne||nest?-22:-10,26*reach])],[8,6,.2],fang,7)
  }
 }
 if(nest){
  part('body.torso')
  lathe([[10,16,15,0,101],[21,39,34,0,101],[50,47,45,0,101],[78,44,41,0,101],[108,28,26,0,101],[116,6,6,0,101]],
   ['9f4516','ed891c','ffbc39','ffc857','ffdd78'],16)
  for(const s of ss){
   pipe([[0,95,132],[s*14,78,140],[s*9,67,144],[s*28,44,139],[s*21,22,130]],[1,2.3,1.7,2,.1],'fff1b3/e')
   pipe([[s*9,67,144],[s*28,71,134],[s*37,56,129]],[2,1,.1],'fff1b3/e')
  }
 }
 part('body.skull')
 const neck=[[0,chest,32],[0,chest+16,66],[0,h-18,z-41],[0,h,z]]
 pipe(neck,[base*.9,base*.81,kit?28:35,38],hide,14)
 for(let j=0;j<5;j++){
  const p=mix(neck[1],neck[3],j/5),r=34-1.7*j
  for(const s of ss){
   leaf(add(p,[0,-10,r]),add(p,[s*r,-16,4]),13,belly,Y)
   spike(add(p,[s*19,18,-13]),add(p,[s*(44+j*3),33,-55]),13,j%2?plate:horn)
  }
 }
 const size=nest?1.05:kit?.84:1
 const pitch=storm?22:sun?-12:nest?10:7
 function head(fn){at([0,h,z],()=>scale(size,size,size,fn),0,0,pitch)}
 head(()=>{
  // Tapered nasal bridge, nostrils and overhanging zygomatic ridges.
  sphere([0,1,0],52,45,52,hide,14)
  const snout=nest?68:96
  pipe([[0,2,9],[0,3,38],[0,-6,snout-22],[0,-7,snout-5],[0,-13,snout]],
   [43,36,24,21,14],plate,12,Y,.61)
  pipe([[0,37,7],[0,26,43],[0,11,snout-22],[0,6,snout-6]],[11,10,7,1],horn,7)
  for(const s of ss){
   pipe([[s*5,6,48],[s*22,12,44],[s*41,20,31],[s*59,31,-5]],[1,8,11,1],hide)
   const socket=[s*31,nest?9:6,nest?44:43]
   at(socket,()=>{
    sphere([0,0,0],nest?17:16,nest?16:10,6,ink)
    sphere([0,-1,2],nest?14:13,nest?14:7,6,eye)
    sphere([0,0,7],nest?8:2,nest?11:6,2,ink)
    sphere([-3,3,8],nest?4:2,nest?4:2,1.8,'ffffff/e')
   },s*34,s*(nest?5:22))
   pipe([[s*10,nest?20:10,50],[s*28,nest?29:19,45],[s*46,nest?32:29,27],[s*66,42,-17]],[2,8,12,.25],plate,8)
   pipe([[s*22,-10,50],[s*40,-4,36],[s*57,10,3],[s*79,24,-37]],[3,8,12,.2],belly,8)
   sphere([s*13,1,snout-9],6,4,8,ink)
   for(let j=0;j<(nest?1:4);j++){
    const d=snout-6-j*12
    spike([s*(14+j*4),-14,d],[s*(14+j*4),nest?-22:-27-(j===1?9:0),d+3],4.5,fang)
   }
   const peak=storm?109:sun?83:red?61:92
   const crown=[[s*27,24,2],[s*43,39,-23],[s*51,peak*.63,-48],[s*50,peak*.85,-69],[s*40,peak,-95]]
   if(storm)crown[3]=[s*76,64,-67]
   pipe(crown,[19,17,12,7,.2],[plate,horn,horn,tint(horn,1.21)],9)
   for(let j=0;j<3;j++){
    const p=[s*(37-j*4),6-j*12,-6]
    pipe([p,add(p,[s*17,3,-22]),add(p,[s*(41-j*5),16-j*12,-74])],[14,15,.1],j===1?horn:plate,7)
   }
   if(sun)for(let j=0;j<5;j++)featherRay([s*(4+j*8),32-j*5,-17],[s*(13+j*17),107-j*10,-100+j*4],j%2?'ff5b12/c':horn)
  }
  if(!nest)spike([0,33,14],[0,72,-36],14,horn)
  function featherRay(a,b,c){pipe([a,add(mix(a,b,.51),[0,7,0]),b],[10,12,1],c,7)}
 })
 part('body.jaw')
 head(()=>{
  const d=nest?65:91
  pipe([[0,-15,8],[0,-27,33],[0,-30,d-19],[0,-28,d]],[36,31,23,15],[hide,plate,belly],12,Y,.38)
  pipe([[0,-18,13],[0,-23,45],[0,-24,d]],[29,26,14],'4c192d/i',10,Y,.21)
  for(const s of ss){
   spike([s*20,-28,d-11],[s*22,-17,d-7],5,fang)
   if(!nest)spike([s*22,-31,26],[s*32,-59,3],9,belly)
  }
 })
 for(const s of ss){
  part('body.wing'+(-s))
  const wide=storm?218:sun?227:red?215:kit?139:184
  const top=sun?317:storm?269:red?279:kit?212:296
  const shoulder=[s*root,chest+24,23],elbow=[s*wide*.58,top-19,-6]
  // Scalloped membranes bow between the actual fingers, with a thick leading edge.
  const ends=[[root,chest-18,-77],[wide*.46,chest-46,-136],[wide*.72,chest-22,-151],[wide*.87,chest+21,-129],[wide,chest+62,-93],[wide,top,-63]]
  if(storm)ends[5]=[wide,top-35,-18]
  if(nest)ends[5]=[wide*.89,top-37,-25]
  const edge=ends.map(([x,h,z])=>[x*s,h,z])
  for(let j=0;j<5;j++){
   const a=edge[j],b=edge[j+1]
   const rows=[]
   for(const t of [0,.22,.5,.78,1]){
    const mid=add(mix(a,b,t),[0,10*sin(PI*t),0])
    const begin=j===0?mix(shoulder,elbow,t):elbow
    const curve=add(mix(begin,mid,.44),[0,0,-6*sin(PI*t)])
    rows.push([begin,curve,mid,add(mid,[0,0,-3]),add(curve,[0,0,-3]),add(begin,[0,0,-3])])
   }
   loft(rows,(j%2?web:tint(web,.87))+'/t',false)
   pipe([elbow,mix(elbow,a,.44),a],[7,4,1],plate,7)
   spike(a,add(a,[s*6,-11,-9]),4,horn)
  }
  pipe([shoulder,elbow,edge[5]],[20,13,2],plate,10)
  spike(elbow,add(elbow,[s*9,22,14]),8,horn)
 }
}
