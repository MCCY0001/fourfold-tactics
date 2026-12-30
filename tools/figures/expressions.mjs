import {mapVertices,loft,pipe} from '../leon_preview/sculpt.mjs'

// Shape keys are absolute positions. Only facial triangles are split out for
// animation. The static head, helm and hair never enter the blend shape buffer.
export const channels=['Blink','Focus','Strike','Hurt','LookLeft','LookRight']
export const targets=new WeakMap()
export function morph(project,draw,keys=channels){
 mapVertices((p,toModel)=>{
  const base=toModel(project(p,'Rest'))
  targets.set(base,keys.map(key=>toModel(project(p,key))))
  return base
 },draw,(center,ring,mean)=>{
  // The cap is triangulated around a generated point. It follows its ring.
  targets.set(center,keys.map((_,k)=>mean(ring.map(v=>targets.get(v)[k]))))
 })
}
const {abs,min,max,cos,PI,pow}=Math
const clamp=(x,a,b)=>min(b,max(a,x))
const strong=r=>[1,3,4,6].includes(r)

// Local x runs from tear duct to temple. Fold the lids to the same curved
// seam; clip iris, catchlight and sclera behind it as the lashes meet.
export function eyeRig(r,s,ox,oy,depth=()=>0,side=s,ling=false){
 const hard=strong(r),spectral=r===7
 const height=ling?.82:[1,.66,1,.62,.71,1,.73,1][r]
 const slope=ling?.133:[0,.095,0,.175,.118,0,.16,0][r]
 const span=ling?1.075:[1,1.08,1,1.09,1.08,1,1.11,1][r]
 return (part,draw)=>morph(([px,py,z],key)=>{
  const x=(px*s-ox)*span
  let y=py-oy
  const outer=clamp(x/14,-1,1)
  let dx=0,dy=0,dz=0
  const focus=key==='Focus',strike=key==='Strike',hurt=key==='Hurt',blink=key==='Blink'
  const look=key==='LookLeft'?-1:key==='LookRight'?1:0
  const slit=blink?1:hurt?[.91,.76,1,.52,.68,.99,.58,1][r]+s*.13:0
  const close=clamp(slit,0,1)
  if(part==='brow'){
   // Inner brow compresses during a strike. Pain raises the medial end
   // more on one side, especially on the archer and the fox.
   const weight=focus?.85:strike?1:0
   dy=-(hard?3.3:.15)+(hard?2.2:0)*outer
   dy+=weight*((hard?3.6:4.4)*outer-2.5)
   if(r===5&&focus)dy+=s*2.4
   if(hurt)dy+=(hard?2.2:4.7)*(1.-outer)+s*1.9-2.7
   if(blink)dy-=1.15
   dy+=look*s*.86
   dx=-weight*1.7
   if(hard)y=12+(y-12)*1.15
  }else{
   const seam=-2.7+3.1*outer*outer+outer*1.55
   if(part==='iris'){
    dx=side*look*[1.7,1.1,2.3,1.35,1.1,2.54,1.05,1.12][r]
    if(strike||focus)dx-=hard?1.55:.84
    if(hard)y*=.89
    if(r===6)y-=1.55
    dy+=hurt?1.2:-abs(look)*.22
   }
   let narrow=focus?(r===2&&s<0?.71:.37):strike?(hard?.13:.26):0
   if(focus&&r===5&&s===1)narrow=.08
   if(strike&&r===7)narrow=-.28
   if(strike&&r===4)narrow=-.19
   const line=part==='lash'
   if(line){
    const crease=clamp(1.6+x*.42,1,7.8)
    y=y*height+x*slope
    y+=narrow*(3*outer-3.8)
    y=y*(1-close)+(seam+.44*(py-oy-crease))*close
    dz=close*(spectral?1.5:0)
   }else{
    let open=y*height+x*slope-narrow*max(0,y*.78)+(narrow*outer*2.5)
    if(part==='iris'&&narrow>0)open=min(open,5.6*height+x*.24-narrow*3.)
    y=(open+dy)*(1.-close)+seam*close
    dy=0
    dz=-(spectral||r===6?11:4.8)*pow(close,3)
    if(r===7&&part==='iris'&&strike)dy+=.5
   }
  }
  const ax=(ox+x+dx)*s,ay=oy+y+dy
  return [ax,ay,z+depth(ax,ay)-depth(px,py)+dz]
 },draw)
}

// Ribbon cross sections follow the jaw, including the raised lower lip,
// dark cavity, teeth and tongue. The lips meet in the neutral shape.
export function mouth(r,depth,ling=false){
 const width=ling?10.6:[12,16,8.5,16,25,9][r]
 const center=[-28.3,-28,-29,-29,-30.7,-28][r]
 const open=[9,9,3.4,10,17,6.4][r]
 const color=['832c32','512219','903e41','521326','382118','962843'][r]
 const curve=(x,key)=>{
  const t=x/width,u=abs(t),edge=1.-t*t
  let y=center
  if(ling)y+=2.48*t*t+1.48*t-.47*cos((u-.28)*PI*1.5)
  else if(r===5)y+=2.5*u*u+(t>0?1.1*t:0)-.93*cos((u-.34)*PI*1.5)
  else if(r===3)y+=1.8*t-.5*t*t
  else if(r===4)y-=2.8*u
  else y-=1.2*t*t
  let h=.16,w=1.
  if(key==='Focus'){
   y-=r===5?-t*2.:u*1.84
   w=r===3?1.14:.88
   h=[1.2,2.2,.25,3.7,3.3,.93][r]
  }
  if(key==='Strike'){
   h=open
   w=[1.,1.,.82,1.1,.99,1.17][r]
   y+=(r===5||r===3?u*3.2:-t*t*2)+edge*(r===4?3.:1.4)
  }
  if(key==='Hurt'){
   w=.86
   y=center-3.4*t*t+t*1.5+.7
   h=[4.8,5.8,5.1,4.4,6.,4.4][r]
  }
  const top=y+edge*h*.22
  return [x*w,top,max(.07,h*edge)]
 }
 const segments=Array.from({length:21},(_,i)=>width*(i/10-1))
 const layer=(lo,hi,d,c)=>morph(([x,t,z],key)=>{
  const [xx,y,h]=curve(x,key)
  const yy=y-h*t
  return [xx,yy,depth(xx,yy)+z]
 },()=>{
  const row=fn=>segments.map(x=>[x,typeof fn==='function'?fn(x/width):fn,d])
  loft([row(lo),row(hi)],c+'/i',false,false)
 })
 layer(0,1,1.28,'401325')
 layer(.03,t=>.31+(r===3||r===4?.42*max(0,1-abs(abs(t)-.61)*12):0),1.51,'fff0d8')
 if(r!==2)layer(t=>.68+.29*t*t,.98,1.54,'e86169')
 for(let side of [0,1]){
  morph(([x,t,z],key)=>{
   const [xx,y,h]=curve(x,key)
   const yy=y-h*side+t
   return [xx,yy,depth(xx,yy)+z]
  },()=>pipe(segments.map(x=>[x,0,1.95]),segments.map(x=>(side?.55:.93)*(1.13-.94*(x/width)**2)),color+'/i',7,[0,0,1],.4))
 }
}
