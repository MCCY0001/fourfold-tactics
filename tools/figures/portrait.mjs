// Curved portrait shell. Reproject the eyelids, iris, linework and cheek
// markings onto the same changing cross section as the chin and brow.
import {loft,pipe,bead} from '../leon_preview/sculpt.mjs'
import {eyeRig,mouth} from './expressions.mjs'
const {sin,cos,PI,abs,max,sqrt,pow}=Math
const ink=c=>c+'/i'
const step=(n,f)=>Array.from({length:n},(_,i)=>f(i/n))
const tau=2*PI
export function portrait(r,job=0,detail=false,field=false){
 const fox=r===5, warrior=r!==2&&!fox
 const ling=fox&&!job
 const chin=ling?-48:fox?-46:-49
 const contour=warrior?[
  [-49,5,33,8],[-47,16,30,14],[-41,26,24,24],[-34,34,17,35],
  [-22,41,11,45],[-14,44,8,49],[-5,45,8,50],[7,46,7,50],
  [18,46,5,49],[31,43,4,47],[42,37,3,41],[50,25,3,30],[54,5,2,12]]:[
  [chin,3,37,6],[chin+2,12,34,12],[-39,21,30,20],[-32,30,23,30],
  [-24,37,17,39],[-15,42,13,45],[-6,44,11,48],[6,45,10,49],
  [19,45,9,49],[32,42,7,47],[43,35,6,41],[51,24,4,32],[56,6,4,12]]
 // Troops have their own cheek plane and a narrower taper into the chin.
 // The eye, mouth and tattoo projections sample this exact contour below.
 if(job&&[0,2,5].includes(r)){
  const narrow=[5,31,55,58,73,76,158].includes(job)
  for(let row of contour){
   const y=row[0],t=Math.min(1,max(0,(-y-6)/39))
   row[1]*=1-(narrow?.27:.16)*t
   row[0]-=t*(narrow?5:3)
   row[2]+=t*3.7
  }
 }
 // Tuck the unseen cranium under the triangular crown, without touching the eyes.
 if([5,8,55].includes(job))for(let row of contour){
  const t=Math.min(1,max(0,(row[0]-10)/28))
  row[1]*=1-.45*t
  row[3]*=1-.25*t
 }
 // Keep hair and the brow guard proud of the forehead.
 if(r===0||r===1){
  for(let row of contour){
   let u=Math.min(1,max(0,(row[0]-6)/15))
   row[2]-=u*3
   row[3]-=u*(r===1?5.4:4.3)
   row[1]*=1-u*.043
  }
 }
 // A continuous forehead / orbital socket / zygoma / chin surface. Project
 // all eyelid and lip poses through the same function, including side glances.
 const relief=(x,y)=>{
  if(!detail)return 0
  const at=(cx,cy,w,h)=>max(0,1-((abs(x)-cx)/w)**2-((y-cy)/h)**2)**2
  return 2.8*at(24,-15,17,12)-1.35*at(20,-3,15,8)+1.8*at(18,7,19,9)
       +1.7*at(0,-33,20,13)+1.1*at(0,-9,7,18)
 }
 const curve=(w,d,x)=>d*sqrt(max(0,1-pow(abs(x)/w,2.35)))
 const profile=(x,y)=>{
  let b=contour.findIndex(v=>v[0]>=y)
  if(b<0)b=contour.length-1
  let [ay,aw,az,ad]=contour[max(0,b-1)],[by,bw,bz,bd]=contour[b],f=(y-ay)/(by-ay||1)
  return az+(bz-az)*f+curve(aw+(bw-aw)*f,ad+(bd-ad)*f,x)+relief(x,y)
 }
 const rows=contour.map(([y,w,z,d])=>step(field?24:detail?48:36,t=>{
  let x=w*sin(t*tau)
  return [x,y,z+(cos(t*tau)<0?-1:1)*curve(w,d,x)+(cos(t*tau)>0?relief(x,y):0)]
 }))
 const tone=['ffdab5','ffc18b',null,'ec433d','a6c731'][r]
 const shade=['ffb58c','f08b51',null,'b32236','769718'][r]
 loft(rows,(j,i)=>{
  if(!detail)return warrior?((j<2||i>8&&i<27?shade:tone)+'/f'):j<2?'ffe5e5/f':i>8&&i<27?'ffebe5/f':fox?'fff8f3/f':'fffaf7/f'
  const shadow=j<2||(field?i>5&&i<18:i>11&&i<36)
  return (warrior?(shadow?shade:tone):shadow?'f5bda9':fox?'ffe1cf':'ffe6d6')+'/f'
 })
 const map=(x,y,d)=>[x,y,profile(x,y)+d]
 // Very shallow relief for clean silhouettes, including at side angles.
 function patch(points,z,color){
  let cx=0,cy=0
  for(const [x,y] of points){cx+=x/points.length;cy+=y/points.length}
  let rings=(field?[1,.57,.01]:[1,.76,.48,.2,.01]).map(t=>points.map(([x,y])=>map(cx+(x-cx)*t,cy+(y-cy)*t,z)))
  loft(rings,ink(color),false)
 }
 function oval(x,y,w,h,z,color){
  patch(step(field?9:22,t=>[x+w*cos(t*tau),y+h*sin(t*tau)]),z,color)
 }
 function stroke(points,widths,z,color){
  pipe(points.map(([x,y])=>map(x,y,z)),widths,ink(color),field?4:7,[0,0,1],.47)
 }
 if(detail){
  const w=r===1?9.2:warrior?6.5:4.5
  const flesh=warrior?tone:fox?'ffdac4':'ffdfce'
  const ridge=[[-21,.34,-.3],[-19,.96,3.8],[-16,1,warrior?8.6:6.2],[-12,.78,warrior?6:4],[-6,.58,2.8],[3,.76,-.34]]
  loft(ridge.map(([y,a,d])=>step(12,t=>{
   let x=w*a*sin(t*tau)
   return map(x,y,(d+1)*cos(t*tau)-1)
  })),(j,i)=>(j<1?(warrior?shade:'f0a997'):flesh)+'/f')
  for(let s of [-1,1])stroke([[s*w*.23,-19.4],[s*w*.54,-19],[s*w*.82,-18.1]],[.16,.51,.13],2.44,r===1?'a65433':warrior?'bc6550':'dc8d7b')
  stroke([[-w*.3,-15.7],[0,-15.4],[w*.37,-15.8]],[.1,.46,.08],warrior?8.68:6.23,'fff2d8')
  if(warrior)stroke([[-6,-34.1],[-2,-34.8],[5,-34.2]],[.14,.61,.15],.87,'eb976f')
 }
 for(let s of [-1,1]){
  let ox=warrior?19.6:fox?18.8:18.5,oy=warrior?-5.5:fox?-6:-5
  let pt=(x,y)=>[s*(ox+x*(detail&&role==='iris'?.87:1)),oy+y*(detail&&r!==1?.9:1)]
  const rig=eyeRig(r,s,ox,oy,profile,s,ling)
  let role='white'
  const draw=fn=>role?rig(role,fn):fn()
  let shape=(v,d,c)=>draw(()=>patch(v.map(p=>pt(...p)),d,c))
  let line=(v,w,d,c)=>draw(()=>stroke(v.map(p=>pt(...p)),w,d,c))
  let eye=(x,y,w,h,d,c)=>draw(()=>oval(...pt(x,y),w,h,d,c))
  if(detail){
   role='lash'
   line([[-10,6],[-3,9],[6,11],[11,10]],[.1,.65,.84,.12],1.6,warrior?'c97551':'d48e82')
   role='white'
  }
  if(warrior){
   const fiend=r===3,orc=r===4
   const [rim,base,light,spark,pupil]=[
    ['102749','1856be','11adff','8ff5ff','0a1c3d'],
    ['582011','a5370a','ff8712','ffe870','301529'],null,
    ['62202d','eb430c','ffb31f','fff671','300f27'],
    ['551722','c62217','ff641a','ffdd45','220f21']][r]
   let contour=[[-12,.4],[-8,4],[-2,6],[7,8],[13,7],[12,2],[10,-3],[7,-6],[-2,-7],[-9,-5]]
   shape(contour.map(([x,y])=>[x*1.075,y*1.18-.35]),.59,fiend?'7a1229':orc?'495112':'ca774f')
   shape(contour,1.04,fiend?'330d21':orc?'ffde95':r===1?'ffefd8':'fff9ed')
   role='iris'
   eye(-.8,.55,7.55,7.63,1.47,rim)
   eye(-.82,.55,6.25,6.7,1.81,base)
   eye(-.75,-1.6,5.8,4.65,2.12,light)
   shape([[-5,-3],[-2,-4.6],[1,-4.8],[4,-3.4],[3,-5.3],[-1,-6],[-4,-5.2]],2.45,spark)
   eye(-.8,1.4,fiend?1.27:orc?2.15:r===1?2.8:3.35,fiend?6.1:5.3,2.78,pupil)
   if(r===0){
    eye(-.6-s*2.8,2.5,2.1,1.94,3.21,'ffffff')
    eye(-.9+s*3.2,-2.9,1.1,.9,3.15,spark)
   }else eye(-.3-s*2.7,2,1.02,.93,3.21,spark)
   const brow=['542323','b1390e',null,'50162a','38411a'][r]
   role='lash'
   line([[-13,.5],[-9,3.6],[-2,5.9],[6,7.6],[12,7.2],[16,9]],[.25,1.22,1.65,1.9,2.05,.13],3.52,'29132a')
   role='white'
   line([[3,-6.9],[7,-6],[10,-4],[12,1]],[.2,.62,.91,1.41],2.28,fiend?'4d121d':'613336')
   role='brow'
   if(r===0)line([[-14,8],[-10,9],[-1,12.3],[9,16],[16,15.5]],[.7,2.15,3.58,3.76,.17],2.25,brow)
   else{
    shape([[-16,9],[-10,6],[2,10],[14,15],[18,21],[5,19],[-6,14],[-14,13]],3.29,r===1?'712616':orc?'28311a':'430f23')
    shape([[-14,12],[2,17],[18,21],[11,20],[14,19],[1,15],[-11,10]],3.69,r===1?'c94913':orc?'596420':'87132d')
    line([[-16,14],[-14,17],[-12,21]],[.43,1,.15],1.21,fiend?'aa1424':orc?'657814':'bc6d46')
   }
   role=null
   if(orc||fiend){
    shape([[3,-11],[17,-7],[13,-13],[6,-15]],1.05,fiend?'b81f38':'bb2523')
    if(orc)shape([[8,-16],[14,-14],[9,-21]],1.1,'c42b23')
   }else{
    if(r===0)eye(6,-12,7.5,1.45,.73,'ffc8a8')
    else for(let j=0;j<2;j++)line([[4,-8-j*3],[12,-6-j*3],[15,-5-j*3]],[.1,.8,.2],1.08,'bb6029')
    if(r===0)line([[7,-10],[9,-13],[13,-17]],[.25,.76,.2],1.32,'e88975')
   }
   continue
  }
  let outline=fox?[[-12,-1],[-9,4],[-4,7],[2,9],[9,10],[14,10],[11,4],[9,-3],[5,-7],[0,-8],[-6,-7],[-10,-4]]:
    [[-12,1],[-7,5],[1,8],[8,9],[13,8],[11,2],[8,-4],[4,-7],[-3,-8],[-9,-6]]
  shape(outline.map(([x,y])=>[x*1.045,y*1.11-.5]),.64,'dc9999')
  shape(outline,1.03,'fffefe')
  role='iris'
  let iris=fox?['6a2632','bf4816','ff9516','ffe66b','371128']:['134034','087764','21cc83','bdff7c','102638']
  if(job===96)iris=['633623','b9631b','ebaa3c','fff395','502029']
  eye(-.6,.6,8.15,8.72,1.39,iris[0])
  eye(-.6,.35,7.08,7.65,1.69,iris[1])
  eye(-.65,-2.05,6.36,5.11,2.01,iris[2])
  shape([[-6,-3],[-3,-4],[-.5,-4.6],[3,-3.7],[5,-2.9],[3,-5.5],[0,-6.6],[-3,-6]],2.26,iris[3])
  eye(-.7,1.4,fox?1.75:3.55,fox?6.1:5.6,2.56,iris[4])
  eye(-.75-3*s,3.1,2.55,2.3,2.97,'ffffff')
  eye(-.7+3.8*s,-2.3,1.1,1.37,2.94,'ffffd9')
  role='lash'
  let black=fox?'641631':'352339'
  line([[-12,-1],[-10,3],[-5,6],[1,8],[7,9],[11,9],[15,11],[17,14]],[.25,1.2,1.8,2.2,2.4,2.2,1.2,.1],3.25,black)
  shape([[7,8],[13,10],[17,13],[15,7],[9,2]],3.31,black)
  line([[11,6],[15,6],[18,9]],[1.3,1.1,.1],3.41,black)
  role='white'
  line([[3,-7],[7,-6],[10,-3],[12,2]],[.2,.8,1,1.6],2.16,fox?'8e2840':black)
  role='brow'
  line([[-11,7],[-3,11],[4,12],[10,12]],[.12,.74,.86,.2],1.04,'f5b9ac')
  if(fox){
   line(ling?[[-12,13+s],[-5,17+s],[3,18.5],[12,17]]:job===96?[[-12,12],[-5,16],[3,21],[11,21]]:[[-12,14],[-5,17],[3,20],[11,19]],[.28,1.27,1.6,.25],1.2,'995365')
  }else{
   line([[-14,10],[-10,11],[-3,15],[5,19],[12,18]],[.65,1.85,2.36,1.6,.16],1.2,'795048')
  }
  role=null
  // Cheek warmth stays localized. Taper the two red strokes towards the nose.
  eye(5,-12,9.8,2.65,.66,fox?'ffd6d3':'ffe7e4')
  if(!fox)for(let j=0;j<3;j++)line([[1+j*2.6,-12.8],[2+j*2.6,-10.9]],.48,.93,'ffb2af')
  if(fox){
   shape([[.2,-11],[15,-8.2],[18,-7],[16,-12],[11,-13.3]],1.31,'ef3944')
   shape([[3,-15.5],[14.5,-15],[12,-19.8]],1.23,'ce1d3b')
  }
 }
 if(warrior){
  if(r===0||r===3){
   let dark=r===0?'b15540':'8b1726'
   if(!detail){
    bead([0,-17,56.5],4.4,3.9,4.35,r===0?'ffcc9e/f':'ff5244/f',9,5)
    stroke([[-4,-18],[-1,-20],[2,-19.5],[4,-18]],[.15,.76,.56,.14],3.8,dark)
   }
   mouth(r,profile)
  }
  if(r===3||r===4)for(let s of [-1,1]){
   pipe([[s*39,-8,18],[s*57,-6,13],[s*74,6,6],[s*86,17,1]],[15,15,9,.3],tone+'/f',10,[0,0,1],.75)
   pipe([[s*45,-8,29],[s*57,-6,24],[s*74,5,12],[s*80,11,5]],[5,8,5,.1],r===3?'8a1c34/f':'688223/f',8,[0,0,1],.43)
  }
  if(r===0||r===1)for(let s of [-1,1]){
   bead([s*43,-12,20],10,14,9,tone+'/f',10,7)
   bead([s*47,-11,26],5,8,4,shade+'/f',9,6)
  }
  return
 }
 // A small real nose bridge and a simple warm mouth line.
 if(!detail){
  bead([0,-18,57.25],2.25,2.1,2.05,'fff1e9/f',10,5)
  stroke([[-1.8,-19.3],[.2,-20.2],[1.25,-19.7]],[.15,.68,.15],2.49,'e8a38f')
 }
 mouth(r,profile,ling)
 if(!fox)for(let s of [-1,1]){
  pipe([[s*36,-8,23],[s*57,-6,19],[s*79,5,10],[s*102,18,0]],[18,15,9,.3],'fff0df/f',10,[0,0,1],.75)
  pipe([[s*47,-10,33],[s*59,-7,31],[s*79,4,17],[s*95,13,5]],[5,9,5,.1],'ffae98/f',8,[0,0,1],.45)
 }
}

