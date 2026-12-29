// Leon • build the independent figure as a standard glTF binary. No packages required.
// Dimensions in source-art pixels. +Z is the front of the figure. +Y is up.
import fs from 'node:fs'
import {fileURLToPath} from 'node:url'
const direct=fs.realpathSync(process.argv[1])===fs.realpathSync(fileURLToPath(import.meta.url))
if(direct)process.chdir(fileURLToPath(new URL('.',import.meta.url)))
const {PI,sin,cos,pow,max,min,round,abs,sqrt}=Math,D=PI/180,TAU=2*PI
const X=[1,0,0],Y=[0,1,0],Z=[0,0,1],O=[0,0,0]
const add=(a,b)=>[a[0]+b[0],a[1]+b[1],a[2]+b[2]], mul=(a,f)=>[a[0]*f,a[1]*f,a[2]*f],sub=(a,b)=>add(a,mul(b,-1))
const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],cross=([x,y,z],[a,b,c])=>[y*c-z*b,z*a-x*c,x*b-y*a],len=v=>Math.hypot(...v),norm=v=>mul(v,1/(len(v)||1))
const mix=(a,b,t)=>add(mul(a,1-t),mul(b,t))
const rot=(v,k,d)=>add(add(mul(v,cos(d*D)),mul(cross(k,v),sin(d*D))),mul(k,dot(k,v)*(1-cos(d*D))))
const arr=(n,f)=>Array.from({length:n},(_,i)=>f(i))
const frame=(p,x=X,y=Y,z=Z)=>v=>add(p,add(mul(x,v[0]),add(mul(y,v[1]),mul(z,v[2]))))
let convert=p=>p,group='Body',pieces=[],part,mesh
function place(fn,make){let old=convert;convert=v=>old(fn(v));make();convert=old}
// Capture vertices in the active local frame before the triangle builder
// decides winding. All shape keys then share the neutral triangulation.
let mapCenter=null
export function mapVertices(bind,draw,center){
 const parent=convert,previous=mapCenter
 mapCenter=center
 convert=v=>bind(v,parent)
 try{draw()}finally{convert=parent;mapCenter=previous}
}
function at(p,make,ry=0,rz=0,rx=0){place(v=>add(p,rot(rot(rot(v,X,rx),Z,rz),Y,ry)),make)}
function section(name,f){let old=group;group=name;f();group=old}
function piece(name){part={name,group,faces:[]};pieces.push(part)}
// Colors are chosen for a warm key and a violet bounce. /m, /g, /c, /e = metal, gilt, crystal, luminous.
const steel='aca1b6/m',silver='d5cbdd/m',bright='fff2e8/m',steelD='736578/m',steelB='51465e/m',edge='2a2233',iron='3b3340/m',deep='1d1927',under='34293a',hide='633522',strap='925133',seam='371a17'
const gold='ffb810/g',goldL='ffdc34/g',shine='fff398/g',goldO='e67c05/g',goldD='9b4809/g',goldB='6f300c/g',blue='1b47d8',azure='225ef6',blueD='11246a',blueB='13183f'
const skin='ffac7b',skinL='ffc69d',blush='e97c50',skinD='b44529',brown='572317',choc='351419',chestnut='813015',copper='a84118',coffee='2a1213'
const yaw=30*D,rt=[cos(yaw),0,sin(yaw)],fw=[-sin(yaw),0,cos(yaw)]
// Reference-plane coordinates with a chosen camera depth, for precise articulated poses.
function ref(x,y,d){return add(add(mul(rt,x-248),mul(fw,d)),mul(Y,(401-y+.106*d)/.9944))}
function triangle(a,b,c,color,pivot=null){
 let n=cross(sub(b,a),sub(c,a));if(dot(n,n)<1e-10)return
 if(pivot&&dot(n,sub(a,pivot))<0){[b,c]=[c,b];n=mul(n,-1)}
 part.faces.push({vs:[a,b,c],n:norm(n),color})
}
const mean=pts=>mul(pts.reduce(add,O),1/pts.length)
function facet(pts,col,center){for(let i=1;i<pts.length-1;i++)triangle(pts[0],pts[i],pts[i+1],col,center)}
function loft(rings,col,caps=true,wrap=true){
 rings=rings.map(r=>r.map(convert))
 let centers=rings.map(mean),n=rings[0].length
 let paint=(j,i)=>typeof col=='function'?col(j,i):Array.isArray(col)?col[max(0,min(col.length-1,j))]:col
 for(let j=0;j<rings.length-1;j++){
  let a=rings[j],b=rings[j+1],pivot=mix(centers[j],centers[j+1],.5)
  for(let i=0;i<(wrap?n:n-1);i++){let k=(i+1)%n;facet([a[i],a[k],b[k],b[i]],paint(j,i),pivot)}
 }
 if(caps)for(let j of [0,rings.length-1]){let a=rings[j],b=centers[j?j-1:1]
 if(mapCenter)mapCenter(centers[j],a,mean)
 for(let i=0;i<n;i++)triangle(centers[j],a[i],a[(i+1)%n],paint(j?j-1:0,i),b)}
}
const rounded=(w,d,b=0)=>{b=max(.001,min(w-.001,d-.001,b));return [[w-b,d],[-w+b,d],[-w,d-b],[-w,-d+b],[-w+b,-d],[w-b,-d],[w,-d+b],[w,d-b]]}
const oval=(w,d,n=12,t=0)=>arr(n,i=>[sin((i+t)*TAU/n)*w,cos((i+t)*TAU/n)*d])
function lathe(rows,col,n=12,t=0){loft(rows.map(([y,w,d=w,x=0,z=0,k=0])=>oval(w,d,n,t).map(([u,v])=>[x+u,y+k*v,z+v])),col)}
function slab(rows,col){loft(rows.map(([y,w,d,b,x=0,z=0,k=0])=>rounded(w,d,b).map(([u,v])=>[u+x,y+v*k,v+z])),col)}
function block(p,w,h,d,c,b=1,t=Math.min(b,h*.23)){
 w/=2;d/=2;h/=2;b=min(b,d*.8,w*.8);t=min(t,w*.4,d*.4,h*.65)
 at(p,()=>slab([[-h,w-t,d-t,b*.75],[-h+t,w,d,b],[h-t,w,d,b],[h,w-t,d-t,b*.75]],c))
}
// Relief on XY with a faceted bevel. Polygon winds CCW looking from +Z.
function plaque(path,z,depth,c,bevel=0,side=c){
 let mid=mean(path.map(([x,y])=>[x,y,0])),minR=min(...path.map(([x,y])=>Math.hypot(x-mid[0],y-mid[1])))
 let ring=(h,b)=>path.map(([x,y])=>[x+(mid[0]-x)*b/minR,y+(mid[1]-y)*b/minR,h])
 let rows=[ring(z-depth,0),ring(z-bevel,0)]
 if(bevel)rows.push(ring(z,bevel))
 loft(rows,bevel?[side,c]:c)
}
function bead(p,w,h,d,c,n=10,m=6){
 lathe(arr(m+1,i=>{let a=PI*(i/m-.5);return [p[1]+sin(a)*h,max(.01,w*cos(a)),max(.01,d*cos(a)),p[0],p[2]]}),c,n)
}
function axis(a,b,f,guide=Z){
 let y=norm(sub(b,a));if(abs(dot(guide,y))>.97)guide=X
 let x=norm(cross(y,guide)),z=cross(x,y);place(frame(a,x,y,z),()=>f(len(sub(b,a))))
}
function rod(a,b,r,c,n=10,r2=r,bev=.5){
 axis(a,b,l=>{let t=min(bev,l*.24,r*.4,r2*.4);lathe([[0,r-t],[t,r],[l-t,r2],[l,r2-t]],c,n)})
}
function pipe(points,widths,colors,n=8,face=Z,ratio=1){
 let prev=face
 loft(points.map((p,i)=>{
  let y=norm(sub(points[min(points.length-1,i+1)],points[max(0,i-1)])),x=norm(cross(y,abs(dot(y,prev))>.985?X:prev)),z=norm(cross(x,y));prev=z
  let w=Array.isArray(widths)?widths[i]:widths
  return oval(w,w*ratio,n,.5).map(([a,b])=>frame(p,x,y,z)([a,0,b]))
 }),colors)
}
function diamond(w,h=w){return [[0,h],[-w,0],[0,-h],[w,0]]}
function jewel(p,w,h,depth=6,tilt=0){
 at(p,()=>{
  plaque(diamond(w+1,h+1),-1.2,4,goldB,1.4)
  plaque(diamond(w,h),1.1,4,gold,2.2,goldO)
  plaque(diamond(.713*w,.727*h),1.7,1.4,shine,.68)
  plaque(diamond(.647*w,.666*h),2,1.3,blueB,.53)
  let rim=diamond(w*.584,h*.606).map(([x,y])=>convert([x,y,2])),apex=convert([-w*.09,h*.06,depth])
  for(let i=0;i<4;i++)triangle(rim[i],rim[(i+1)%4],apex,['30cfff/c','1465eb/c','09329b/c','159df5/c'][i],convert([0,0,0]))
 },tilt)
}
function band(p,w,h,d,b,col){at(p,()=>slab([[-h/2,w-1,d-1,b],[-h/2+1,w,d,b],[h/2-1,w,d,b],[h/2,w-1,d-1,b]],col))}


// Head. An angular jaw, receding temples and individually shaped eyelids.
section("01 • Leon",()=>at([-4,235,1],()=>{
 piece("Jaw")
 slab([[-48,28,21,4,0,24],[-46,32,24,5,0,22],[-43,34,28,5,0,20],[-14,39,39,10,0,10],[4,40,44,11,0,5],[26,42,44,12,0,1],[37,34,38,11]],(j,i)=>j===0?skinD:j===1?blush:i===0?skinL:skin)
 for(let s of [-1,1]){
  piece(s<0?'Temple.L':'Temple.R')
  at([s*45,-17,21],()=>{
   block([0,0,0],23,22,16,skin,4,3)
   plaque([[-6,3],[-4,7],[4,7],[6,1],[4,-6],[-3,-6]],8.5,1.2,blush,1)
   plaque([[-5,1],[-2,5],[4,5],[0,-1],[1,-4],[-4,-4]],8.9,.5,skinD)
  },s*58)
  piece(s<0?'Eye.L':'Eye.R')
  at([s*16.4,-5.5,49.15],()=>{
   let flip=p=>p.map(([x,y])=>[s*x,y])
   plaque(flip([[-10,-7],[8,-8.5],[13,-5],[12,6],[-10,3]]),.5,1,'e68b61',0)
   plaque(flip([[-10,-5],[8,-6.5],[11,-4],[11,6],[-10,3]]),1,1.1,'ffefe2',.35)
   at([2.1,-.05,1.2],()=>{
    block([0,0,0],12,13,2,'204575',1.4,1)
    block([0,-1,1],10,10,1,'178de4/c',1,.5)
    block([.4,1,1.6],6.8,9,.8,'0b2953',.65)
    block([.55,-4.8,2],6.7,1.85,.7,'46e7ff/e',.4)
    block([-2.55,1.0,2.1],2.65,2.65,.7,'ffffff/e',.35)
   })
   plaque(flip([[-11,1],[11,4],[13,6],[11,8],[-11,4]]),4.3,4,'35131b',.1)
   plaque(flip([[-12,4],[12,7],[15,14],[12,17],[-11,11]]),5.1,5,choc,1.4,coffee)
   plaque(flip([[-12,7],[13,11],[12,16],[-11,11]]),5.75,1.1,brown,.48)
  })
 }
 piece("Expression")
 let nose=[[-5,-13.9,49.35],[7,-13.9,49.35],[1,-19.5,50.2],[.5,-13.7,55],[0,-10,49.6]].map(convert)
 for(let [a,b,c,col] of [[0,2,3,blush],[2,1,3,'df6140'],[0,3,4,'ffd193'],[3,1,4,skin]])triangle(nose[a],nose[b],nose[c],col)
 pipe([[-13,-28,48.45],[-11,-27,48.6],[-.3,-26.6,48.6],[10,-27,48.6],[13,-28.4,48.45]],[.4,1.06,1.23,1.1,.33],'722a24',7)
 pipe([[-8,-29.5,48.5],[.5,-28.6,48.66],[9,-29.46,48.48]],[.1,.58,.15],'ffda9d',6)
 // The undercut is solid; each outer lock bends around the skull.
 piece("Hair • undercut")
 lathe([[-49,31,24,0,-18],[-42,46,36,0,-16],[-21,51,38,0,-17],[7,58,48,0,-8],[37,54,52,0,-3],[54,36,36,-1,-4],[58,5,5]],choc,16)
 for(let s of [-1,1])at([s*39,0,30],()=>{
  plaque([[-10,15],[-10,-7],[-4,-17],[7,-17],[12,17]],8,17,choc,2.5)
 },s*48)
 // Crown
 section("02 • Crown",()=>{
  piece("Golden circlet")
  slab([[17,46,49,13,0,3],[19,49,51,14,0,3],[21,49,52,14,0,3],[32,49,52,14,0,3],[34,48,51,14,0,3]], [goldB,goldO,gold,goldL])
  jewel([0,29.5,56],22,23.3,8)
 })
 piece("Hair • sculpted locks")
 function lock(points,w,shade=0,face=Z){
  let colors=[[coffee,choc,brown,chestnut,brown],[choc,brown,chestnut,copper,chestnut],[choc,'692813','913011','b64a19','732811']][shade]
  let curve=[points[0]],radii=[w[0]]
  for(let i=1;i<points.length-1;i++){
   let p=points[i],a=points[i-1],b=points[i+1]
   for(let k of [-1,1]){
    let prev=k<0?a:b,next=k<0?b:a
    curve.push(add(mix(p,prev,.24),mul(sub(p,next),.068)))
    radii.push(w[i]*.78+w[i+k]*.23)
   }
  }
  curve.push(points.at(-1));radii.push(w.at(-1))
  pipe(curve,radii,(j,i)=>colors[(i==7||i==0)?(j===0?2:3):i===1||i===6?2:i===2||i===5?1:0],8,face,.86)
 }
 // Layered nape and side curls. Reverse side has its own feathering.
 for(let j=0;j<3;j++){
  for(let i=0;i<9;i++){
   let a=(84+24*i+j*11)*D
   if(i===8&&j===2)continue
   let radial=t=>[sin(t),0,cos(t)]
   let point=(ang,r,y)=>add(mul(radial(a+ang*D),r),[0,y,-5])
   if(j===0&&(i===0||i===8))continue
   lock([point(12,49,7+j*23),point(3,54,-1+j*23),point(-3,57,-12+j*23),point(-10,58,-22+j*23),point(-17,53,-34+j*23),point(-23,48,-38+j*23)],[9,16,16,14,8,1.2],(i+j)%2,radial(a))
  }
 }
 for(let i=0;i<=8;i++){
  let a=98+20.5*i
  at([0,0,-5],()=>{
   lock([[13,24,49],[5,12,55],[0,4,58],[-11,0,54],[-16,-9,50],[-18,-13,44]],[7,13,12,10,8,.8],1)
   lock([[11,-12,48],[5,-23,52],[-4,-27,52],[-8,-37,50],[-15,-45,44],[-17,-47,39]],[6,13,14,11,7,1],0)
  },a)
 }
 // Substantial overlapping curls form the front sweep.
 for(let s of [-1,1]){
  at([0,0,0],()=>{
   lock([[-6,12,42],[-4,20,51],[6,20,54],[14,10,53],[22,5,48],[23,-4,40]],[4,11,13,12,9,1],1)
  },s*82)
 }
 // Cropped, swept forelocks, lifted on the crown.
 for(let j=0;j<5;j++){
  let z=-38+j*18,r=1-.00029*(z+1)**2,h=58-.007*(z+4)**2
  lock([[45*r,h-35,z],[31*r,h-11,z],[16*r,h+2,z],[1,h+2,z],[-16*r,h-5,z],[-34*r,h-22,z],[-54*r,h-28,z],[-59*r,h-38,z]],[4,15,17,16,16,13,8,1],1+j%2,Y)
 }
 lock([[15,36,43],[7,52,40],[-5,59,39],[-16,58,38],[-30,41,39],[-43,36,38],[-56,27,28],[-62,19,17]],[5,13,14,14,15,13,9,2],2,[0,.6,.8])
 lock([[-2,32,46],[-11,43,49],[-24,44,48],[-33,36,46],[-40,28,44],[-55,24,33],[-67,10,22]],[3,10,12,13,12,11,1],1)
 lock([[-20,26,51],[-24,30,54],[-32,26,55],[-37,17,54],[-47,14,48],[-49,0,39],[-54,-5,29]],[3,8,11,10,10,8,1],0)
 lock([[-22,38,30],[-41,29,34],[-57,22,23],[-62,8,16],[-68,1,6],[-70,-2,-12]],[6,14,15,13,10,1],1,[-.8,.3,.5])
 lock([[-38,12,26],[-51,7,24],[-59,-3,17],[-62,-14,5],[-64,-19,-11],[-58,-28,-18]],[3,11,11,10,8,1],0,[-1,.1,.6])
 lock([[6,36,39],[18,44,39],[30,39,40],[40,26,37],[48,17,28],[53,5,12]],[6,13,14,13,10,2],1)
 lock([[23,22,47],[30,26,50],[38,18,45],[44,7,41],[47,-2,35],[49,-10,32]],[2,9,10,9,8,1],0)
 lock([[38,17,31],[47,18,28],[55,4,22],[60,-6,13],[57,-21,6]],[5,13,14,9,1],1,X)
 lock([[16,51,27],[12,64,28],[2,68,31],[-7,64,37],[-12,54,45],[-16,48,46]],[2,9,10,9,7,1],2)
 lock([[-9,50,28],[-20,59,31],[-32,54,32],[-40,44,35],[-46,42,36],[-53,41,35]],[2,9,10,11,10,1],1)
 lock([[-20,33,44],[-26,34,51],[-35,30,55],[-40,21,54],[-48,17,51],[-51,16,45]],[4,8,10,11,9,1],1)
 lock([[-26,42,30],[-38,42,44],[-49,34,42],[-53,24,45],[-63,21,41]],[3,11,12,11,1],1)
 lock([[-51,24,15],[-58,17,28],[-62,7,31],[-70,0,29],[-73,-9,17]],[4,12,12,12,1],0,[-1,.2,.6])
 lock([[-30,9,39],[-35,14,47],[-40,13,51],[-45,4,49],[-48,-3,44],[-53,-3,39]],[4,9,10,9,6,1],0)
 lock([[-52,22,16],[-60,22,17],[-64,17,20],[-67,7,20],[-72,0,17],[-76,-3,11]],[2,12,13,13,9,1],1,[-.55,.4,.7])
 lock([[-51,-3,9],[-55,0,17],[-61,-5,22],[-63,-14,19],[-69,-19,11],[-68,-24,5]],[2,11,13,12,10,1],0,[-.6,.2,.75])
 // Short curls interrupt the broad sweep above the ears.
 for(let s of [-1,1]){
   at([0,0,-4],()=>{
    lock([[-6,34,43],[-4,37,54],[7,36,61],[14,24,61],[17,17,54],[21,15,43]],[5,12,14,12,9,1],1)
    lock([[-24,20,45],[-18,23,57],[-5,21,63],[0,11,64],[9,7,63],[12,1,54]],[7,13,13,11,8,1],1)
   },s*79)
 }
 lock([[-54,31,6],[-51,32,24],[-57,29,37],[-62,18,37],[-66,10,30],[-64,7,23]],[6,11,12,10,7,1],1,[-.6,.5,.5])
 lock([[-41,18,30],[-43,21,40],[-52,16,47],[-54,7,45],[-61,3,39],[-63,0,28]],[6,10,11,10,7,1],0,[-.6,.4,.6])
 lock([[-30,48,10],[-38,52,23],[-46,47,30],[-49,38,32],[-56,33,26],[-63,28,18]],[5,12,12,11,8,1],2,Y)
 lock([[24,54,2],[16,64,17],[7,64,23],[-1,55,30],[-12,51,36],[-24,50,37]],[7,13,13,13,10,1],1,Y)
},8.5))


// Torso and kit
section("01 • Leon",()=>{
 piece("Neck")
 lathe([[154,26,26],[180,26,25],[191,26,25]],under)
 lathe([[160,22,21],[196,22,20]],skin)
 piece("Gambeson")
 lathe([[53,43,30],[70,54,38],[104,45,35],[136,62,43],[151,62,41],[170,40,33]],under,12,.5)
})
// Section of elliptical armor, with a true return on the inside
function shell(a,b,n,profile,colors,dip=()=>0,thick=3){
 let grid=profile.map(([y,w,d,offset=0])=>arr(n+1,i=>{let t=(a+(b-a)*i/n)*D;return [sin(t)*w,y+dip(t,i/n,y),cos(t)*d+offset]}))
 let other=grid.map(row=>row.map(([x,y,z])=>add([x,y,z],mul(norm([x,0,z]),-thick))))
 grid=grid.map(r=>r.map(convert));other=other.map(r=>r.map(convert))
 for(let j=0;j<grid.length-1;j++)for(let i=0;i<n;i++){
   let quad=g=>[g[j][i],g[j][i+1],g[j+1][i+1],g[j+1][i]]
   let u=quad(grid),v=quad(other),m=mean([...u,...v])
   facet(u,typeof colors==='function'?colors(j,i):colors[j],m)
   facet(v,iron,m)
   for(let k=0;k<4;k++)if((!k&&!j)||(k==1&&i==n-1)||(k==2&&j==grid.length-2)||(k==3&&!i)){
    let l=(k+1)%4;facet([u[k],u[l],v[l],v[k]],k===2?goldL:goldD,m)
   }
 }
}
section("03 • Breastplate",()=>{
 piece("Lamellar cuirass")
 lathe([[92,43,32],[108,46,34],[130,51,35],[144,55,38],[155,55,35],[167,43,30],[170,35,31]],[iron,steelD,iron,steelD,steel,steelD],14)
 for(let j=0;j<3;j++)shell(-77,77,10,[[113+14*j,52+4*j,39+j*3],[116+14*j,53+4*j,40+j*3],[127+14*j,53+j*4,39+j*3],[129+14*j,51+j*4,37+j*3]],[iron,j==0?steelD:steel,steelD],t=>-10*cos(t)+2*abs(sin(t)))
 piece("Sapphire gorget")
 lathe([[145,38,32],[160,37,32],[173,35,31],[179,31,29]], [blueD,steelB,steelD])
 for(let s of [-1,1]){
   shell(s===-1?-87:2,s===-1?-2:87,7,[[143,66,47],[147,66,50],[159,63,49],[161,61,47]],[blueD,blue,azure],t=>18*abs(sin(t))-11)
   pipe([[s*3,151,47],[s*29,157,45],[s*45,162,30],[s*53,163,14]],[6,8,8,5],blue,8)
 }
 jewel([0,151,53],17,18.6)
 piece("Belt")
 lathe([[95,50,40],[98,53,42],[109,54,42],[112,51,39]],[seam,hide,strap],16)
 for(let t=-135;t<=180;t+=45)if(t){let a=t*D;at([sin(a)*52,103,cos(a)*42],()=>block(O,5,14,5,strap,1),t)}
 jewel([0,103,49],15,16)
})
section("04 • Tassets",()=>{
 piece("Tabard")
 shell(-20,20,4,[[64,56,44],[68,57,45],[97,51,38]],[blueB,blueD],a=>abs(sin(a))*14)
 for(let i=0;i<4;i++){
  let start=17+90*i
  if(i==1||i==2)start=96+(i-1)*87
  if(i==3)start=265
  piece('Flared skirt.'+i)
  let end=[95,179,264,343][i]
  let prof=[[58,66,54],[61,68,56],[72,64,53],[74,62,52],[92,53,41],[96,51,40]]
  shell(start,end,8,prof,(j,k)=>j===0?goldD:j===1||k===0||k===7?gold:j===2?goldL:j===3?steelD:steelB,(a,t,y)=>(1-Math.min(t,1-t)*2)*-2+4*abs(sin(a)))
  shell(start+8,end-8,6,[[72,62,53],[74,64,54],[90,54,43],[93,52,42]],(j,k)=>j==0?goldO:j==1?(k%3==1?steel:steelD):steel,()=>4)
  for(let a of [start+2,end-2])shell(a-2.8,a+2.8,1,[[62,69,57],[71,66,54],[93,55,43],[95,53,42]],[goldO,gold,goldL],()=>1)
 }
})
// Fluted cape, with hand-cut scallops and an inset gold stripe.
section("05 • Mantle",()=>{
 piece("Kingfisher cloak")
 const R=24,L=12
 const cape=(j,i,depth)=>{
  let u=i/R*2-1,v=j/L
  let a=u*PI*4.0+.16*sin(v*4+u*3),side=abs(u)
  let x= u*(56+52*v)+v*(-36+sin(v*4)*7)
  let y=176-147*v+side*side*(35*v-6)+v*v*(2.8*cos(a)+3*sin(u*5)) - ((i==4||i==5||i==R-4||i==R-5)?v**8*9:0)
  let z=-41-69*sin(v*1.19)+side*side*(21+15*v)+cos(a)*(6+6*v)-6*v+depth
  return convert([x,y,z])
 }
 for(let j=0;j<L;j++)for(let i=0;i<R;i++){
  let sheet=t=>[cape(j,i,t),cape(j,i+1,t),cape(j+1,i+1,t),cape(j+1,i,t)]
  let f=sheet(0),b=sheet(4),m=mean([...f,...b])
  let trim=i===4||i===R-5
  facet(f,trim?gold:i%6===3?'2e5dff':blue,m)
  facet(b,trim?goldO:i%6===2?blue:blueD,m)
  for(let k=0;k<4;k++)if(k==0&&j===0||k==1&&i===R-1||k==2&&j===L-1||k==3&&i===0){
   let l=(k+1)%4;facet([f[k],f[l],b[l],b[k]],trim?gold:blue,m)
  }
 }
})
// Legs and sabatons. Feet are turned out separately.
for(let s of [-1,1]){
 let hip=[s*30,83,0],knee=[s*46,49,3],ankle=[s*54,16,3]
 section('01 • Leon',()=>{
  piece("Breeches."+s)
  rod(hip,knee,24,under,10,21)
  rod(knee,ankle,20,deep)
  at(knee,()=>block([0,0,2],38,25,36,iron,7,4),s*16)
 })
 section("06 • Sabatons",()=>{
  piece("Greave."+s)
  axis(ankle,knee,l=>{
   lathe([[-6,19,19],[4,20,21],[10,21,22],[12,24,25],[15,24,25],[30,24,24],[32,22,23]],[iron,steelD,iron,steelB,steel,silver],12,.5)
   shell(-69,69,5,[[10,24,24],[13,25,26],[28,25,26],[31,24,25]],(j,i)=>j===0?steelB:j===1?(i%2===0?steel:steelD):silver,()=>0,3)
  })
  piece("Sole."+s)
  at([s*54,0,0],()=>{
   slab([[0,25,31,10,0,7],[2,28,34,11,0,7],[8,28,34,11,0,7],[10,26,33,10,0,7]],[edge,iron,steelD])
   slab([[8,27,33,11,0,7],[18,26,32,10,0,7],[24,22,29,9,0,5],[29,14,15,6,0,2]],[steelD,steel,steelD])
   piece("Cobalt toe."+s)
   slab([[8.4,26,18,8,0,24],[17,26,17,8,0,24],[23.5,22,15,7,0,23],[26,15,11,4,0,20]],(j,i)=>i===0?blue:steel)
   slab([[9,12.2,12,3,0,31],[18,11.7,11.5,3,0,31],[23.6,10,12,2,0,27],[25.8,8.6,9,2,0,23]],[blue,azure,blue])
   pipe([[-26,11,15],[-24,22.5,17],[-15,28.5,22],[0,30,24],[15,28.5,22],[24,22.5,17],[26,11,15]],2,iron)
  },s*20)
 })
}


// Arched pauldrons. A crown ridge, fluted steel plates and raised gilt returns.
for(let s of [-1,1]){
 let shoulder=[s*73,149,1]
 section("01 • Leon",()=>{
  piece("Upper arm."+s)
  let elbow=s<0?ref(151,287,36):ref(322,277,-32)
  let cuff=s<0?ref(165,320,61):ref(336,274,-6)
  rod(shoulder,elbow,24,under,12,20)
  axis(shoulder,elbow,l=>{
   lathe([[4,27],[17,28],[20,26],[22,24],[30,24],[35,25],[39,24]],[iron,steelB,edge,iron,steelB,edge],12)
  })
  bead(elbow,22,21,23,iron)
  axis(elbow,cuff,l=>{
   lathe([[-8,22],[-6,25],[1,25],[4,22],[6,20]],[goldD,gold,goldL,steelB],12)
   lathe([[2,23],[6,27],[10,27],[20,25],[26,24],[l,20]],[silver,steel,steelD,steel,steelB],12,.5)
   for(let j=0;j<3;j++){
    let y=7+9*j,w=26.5-j*1.1
    lathe([[y-1,w-2],[y,w+1],[y+7,w+.5],[y+8,w-.5]], [silver,j==1?steel:steelD,steelB],12,.5)
   }
   lathe([[l-6,21],[l,23],[l+6,21]],[steelB,deep],12)
  })
 })
 section("07 • Pauldrons",()=>at(shoulder,()=>{
  piece("Arched spaulder."+s)
  let rows=[[-33,31,23],[-30,40,32],[-20,46,42],[-7,48,44],[5,47,43],[16,45,40],[26,42,34],[30,36,26],[31,34,23]]
  function arch(z,w,h,dy=0){return arr(13,i=>{
   let a=((i-6)*14)*D;return [w*sin(a),h*cos(a)-10-.16*z+dy,z]
  })}
  function panels(rows,paint,thickness){
   let curves=rows.map(([z,w,h])=>arch(z,w,h).map(convert))
   let lower=rows.map(([z,w,h])=>arch(z,w-thickness,h-thickness,-2).map(convert))
   for(let i=0;i<12;i++)for(let j=0;j<rows.length-1;j++){
    let corners=r=>[r[j][i],r[j][i+1],r[j+1][i+1],r[j+1][i]]
    let f=corners(curves),b=corners(lower),m=mean(f.concat(b))
    facet(f,paint(j,i),m);facet(b,iron,m)
    for(let k=0;k<4;k++)if(!k&&!j||k===2&&j===rows.length-2||k===3&&!i||k===1&&i==11){
     let l=(k+1)%4;facet([f[k],f[l],b[l],b[k]],paint(0,0)===steelD?iron:(k==2?goldD:goldO),m)
    }
   }
  }
  panels(rows,(j,i)=>j===3?steelB:j<3?steelD:j===4?steel:j==5?silver:iron,6)
  panels([[-15,46,43],[-13,50,47],[-11,51,48],[-1,51,48],[1,50,47],[3,47,44]],j=>[goldB,goldL,gold,goldL,goldO][j],4)
  panels([[24,42,35],[25,44,37],[26,44,37],[35,42,31],[36,41,30],[38,39,28]],j=>[shine,goldL,gold,goldO,goldD][j],6)
  for(let i of [0,12]){
   pipe(rows.slice(0,-2).map(([z,w,h])=>arch(z,w,h)[i]),4.5,gold,8,Y)
  }
  pipe(arch(17,45,39),.62,bright,6)
  pipe(arch(-10,51,48),.86,shine,6)
  at([s*-30,20,13],()=>jewel(O,13,12,5),s*-35,0,-31)
 },s*58,-s*7,0))
}
// Mallet-like articulated gauntlet of the free hand
section("01 • Leon",()=>{
 piece("Left gauntlet")
 at(ref(170,339,70),()=>{
  bead([0,2,1],22,21,19,steelB)
  lathe([[3,17,16],[9,20,17],[16,20,16],[18,18,15]],[steelD,steelD,steel],12)
  for(let i=0;i<4;i++){
   let x=(i-1.5)*10.8,offset=i===0?4:i==3?2:0
   pipe([[x,13-offset,5],[x,10-offset,12],[x,-2+offset,15],[x,-11+offset,12],[x,-14+offset,5],[x,-12+offset,1]],[5.6,6,6,6,5,4],[silver,steel,steelD,steel,iron],8)
   at([x,6+offset*.3,16.9],()=>block(O,10.5,19,10.8,steel,1.55,1.4),0,0,16)
   at([x,-7+offset*.4,17.3],()=>block(O,10.5,11,9,steelD,2,1.1),0,0,-26)
  }
  pipe([[18,12,8],[24,7,14],[23,-3,18],[19,-6,22],[17,-7,24]],[10,10,9,8,6],[iron,steel,steelB,steelD],8)
 },-2,24,-9)
})
// The sword has a full lenticular cross-section, stepped fuller and faceted lion hilt.
const hilt=ref(365,229,19),tip=ref(442,103,29),swordY=norm(sub(tip,hilt))
const swordZ=norm(sub(fw,mul(swordY,dot(fw,swordY)))),swordX=norm(cross(swordY,swordZ))
const swordSpace=frame(hilt,swordX,swordY,swordZ)
section("08 • Lionheart",()=>place(swordSpace,()=>{
 piece("Tempered blade")
 let bladeProfile=[[0,7],[.26,5.6],[.68,5.5],[1,0],[.68,-5.5],[.26,-5.6],[0,-7],[-.26,-5.6],[-.68,-5.5],[-1,0],[-.68,5.5],[-.26,5.6]]
 loft([[8,13,.8],[26,18,1],[114,21,1],[117,20,.97],[len(sub(tip,hilt)),.04,.01]].map(([y,w,t])=>bladeProfile.map(([a,z])=>[a*w,y,z*t])),(j,i)=>['9587a3/m','766b89/m','c5b5c6/m','f2e2f0/m','c5b8cf/m','aaa4c0/m','878299/m','91869c/m','aea4b9/m','fff3ec/m','d3bdd1/m','faeafa/m'][i])
 for(let side of [0,180])at(O,()=>{
  plaque([[-2.1,28],[0,22],[2.1,28],[1,114],[0,120],[-1,114]],7.1,1.8,steelD,.2)
  pipe([[-19,115,.45],[-6,115,5.92],[0,121,6.35],[7,115,5.92],[19,115,.45]],.72,silver,5)
 },side)
 piece("Grip")
 rod([0,-90,0],[0,1,0],6.4,blueD)
 for(let j=0;j<9;j++)rod([0,-85+8*j,0],[0,-82+8*j,0],7.1,blue,10)
 lathe([[-90,8],[-86,10],[-83,10],[-80,7]], [goldO,gold,goldL])
 piece("Sapphire counterweight")
 at([0,-98,0],()=>{
  lathe([[-13,5],[-10,12],[-5,16],[8,14],[13,8]],[goldD,goldO,gold,goldL],8)
  for(let a of [0,180])at(O,()=>jewel([0,0,14.7],12,13,5),a)
 })
 piece("Guard")
 plaque([[-40,-7],[-38,3],[-22,10],[0,11],[22,10],[38,3],[40,-7],[31,-10],[14,-7],[-14,-7],[-31,-10]],8,17,gold,2.8,goldO)
 for(let s of [-1,1]){
  at([s*35,-1,0],()=>block(O,12,19,21,gold,3,2),0,s*-10)
  at([s*27,0,0],()=>block(O,4,17,20,goldL,1.7,1.1),0,s*-10)
 }
 for(let deg of [0,180])at(O,()=>{
  piece("Lion mask."+deg)
  bead([0,2,9],21,22,7,goldB,12)
  for(let i=0;i<14;i++){
   let a=TAU*i/14,p=(r,z,da)=>[sin(a+da)*r,cos(a+da)*r+1,z]
   pipe([p(10,14,0),p(15,17,.02),p(18,17,.08),p(20+(i%2)*2,14,.15),p(22+(i%2)*2,10,.20)],[3.5,5.1,5.4,4.2,.6],[goldD,gold,goldL,goldO],7)
  }
  bead([0,3,18],13,14,5,goldO,9,7)
  bead([0,6,21],11,8,4,gold,9,6)
  for(let s of [-1,1]){
   plaque([[s*15,9],[s*14,17],[s*5,11]],18,6,goldL,1.3)
   bead([s*8,-1,21],5.5,8,4,gold,7,5)
   pipe([[s*12,6,22],[s*7,6,26],[s*2,3,26.5]],[2.7,3.5,2.1],goldL)
   bead([s*6,1.7,25.8],2.65,1.69,1.6,choc,7,4)
   bead([s*4,-6,26.3],5,5,3,goldL,8,5)
  }
  bead([0,2,24],3.4,7.5,3.7,goldL,8)
  bead([0,-3.4,29],4.4,2.5,1.7,goldB,6,4)
  bead([0,-11,23],6,6,4,gold,8)
 },deg,18)
}))
section("01 • Leon",()=>{
 piece("Sword gauntlet")
 // Offset the palm behind the shaft. Three ridged knuckles curl over the grip.
 at(ref(350,271,20),()=>{
  bead([-1,0,-3],24,25,20,iron,10)
  block([1,0,2],39,44,28,edge,9,5)
  for(let j=0;j<3;j++){
   let y=13-13*j
   pipe([[19,y,-3],[19,y,9],[14,y,14.6],[5,y,16.8],[-4,y,16.5],[-9,y,10]],[5.9,6.7,6.9,6.9,6.6,5.6],[steelB,steelD,steel,silver,steelD],8,Y)
   at([6,y,18],()=>block(O,16,11,10.6,steel,2.6))
  }
  pipe([[-17,-4,0],[-19,6,8],[-18,15,12],[-13,20,15],[-6,19,16],[-6,14,16]],[7,8.1,8,7.5,7.1,5.1],[steelB,steelD,steel,silver,steel],8)
 },-30,-20,0)
})


// Bake soft occlusion on the assembled meshes. Orthographic software shadow maps
// sample the surrounding sphere. No camera images or reference pixels are used.
function bake(pieces,samples=64){
const verts=[],byPos=new Map(),faces=pieces.flatMap(p=>p.faces)
for(let f of faces){f.ids=f.vs.map(p=>{
 const key=p.map(x=>round(x*100)).join(',')
 if(!byPos.has(key)){byPos.set(key,verts.length);verts.push({p,n:O,occ:0,weight:0,key:0,kw:0})}
 let id=byPos.get(key),v=verts[id];v.n=add(v.n,f.n)
 return id
})}
for(let v of verts)v.n=norm(v.n)
function shade(){
 const res=768,orig=[4,155,5],pix=res/545,sz=res*res,depth=new Float32Array(sz),q=new Float32Array(verts.length*3)
 for(let k=0;k<samples;k++){
  let a=k*2.399963,h=2*(k+.5)/samples-1,r=sqrt(1-h*h),d=[r*cos(a),h,r*sin(a)],right=norm(cross(Y,d)),up=cross(d,right)
  depth.fill(-9999)
  let ptr=0
  for(let v of verts){let p=sub(v.p,orig);q[ptr++]=dot(p,right)*pix+res/2;q[ptr++]=dot(p,up)*pix+res/2;q[ptr++]=dot(p,d)}
  for(let f of faces){
   let a=f.ids[0]*3,b=f.ids[1]*3,c=f.ids[2]*3
   let x=q[a],y=q[a+1],z=q[a+2],x2=q[b],y2=q[b+1],x3=q[c],y3=q[c+1]
   let i0=Math.ceil(min(x,x2,x3)),i1=Math.floor(max(x,x2,x3)),j0=Math.ceil(min(y,y2,y3)),j1=Math.floor(max(y,y2,y3))
   let ux=x2-x,uy=y2-y,vx=x3-x,vy=y3-y,div=ux*vy-uy*vx
   if(div<.0001)continue
   let uz=(q[b+2]-z)/div,vz=(q[c+2]-z)/div
   for(let j=j0;j<=j1;j++){
    let u=(i0-x)*vy-(j-y)*vx,v=(j-y)*ux-(i0-x)*uy
    for(let i=i0;i<=i1;i++,u+=vy,v-=uy)if(u>=0&&v>=0&&u+v<=div){
     let idx=j*res+i;depth[idx]=max(depth[idx],z+u*uz+v*vz)
    }
   }
  }
  let key=pow(max(0,dot(d,[-.72,.65,.245])),6)
  for(let i=0;i<verts.length;i++){
   let v=verts[i],w=max(0,dot(d,v.n));if(!w)continue
   let dz=depth[round(q[3*i+1])*res+round(q[3*i])]-q[3*i+2]
   let b=dz>1.25?max(.44,1-dz/110):0
   v.occ+=w*b;v.weight+=w;v.key+=w*key*b;v.kw+=w*key
  }
 }
}
if(!process.argv.includes('--quick'))shade()
if(direct)console.log(pieces.length+' parts, '+faces.length+' triangles, '+verts.length+' control points')
// Face-local distances to hard edges for the enamel/glint shader.
const borders=new Map()
function edgeKey(a,b){return min(a,b)*1000000+max(a,b)}
for(let f of faces)for(let j=0;j<3;j++){
 let k=edgeKey(f.ids[(j+1)%3],f.ids[(j+2)%3])
 if(!borders.has(k))borders.set(k,[])
 borders.get(k).push(f)
}
function bevelField(f,j,v){
 let a=(j+1)%3,b=(j+2)%3
 let neighbors=borders.get(edgeKey(f.ids[a],f.ids[b]))
 let diff=neighbors.find(g=>g!==f)
 if(diff&&dot(diff.n,f.n)>.968)return 1
 if(j!==v)return 0
 let e=norm(sub(f.vs[b],f.vs[a]))
 return len(cross(e,sub(f.vs[j],f.vs[a])))/64
}
return {verts,bevelField,faces}
}
export {X,Y,Z,O,add,sub,mul,mix,frame,rot,cross,dot,norm,len,place,at,axis,bead,pipe,plaque,lathe,slab,loft,block,rod,piece,section,jewel,shell,diamond,ref,pieces,bake,swordSpace}
if(direct){
const {verts,bevelField}=bake(pieces)
// Use standard per-vertex linear RGB plus material properties, editable under named part nodes.
let gltf={asset:{version:"2.0",generator:"Fourfold Tactics • Leon sculpt"},scene:0,scenes:[{nodes:[],name:"Leon"}],nodes:[],meshes:[],materials:[],accessors:[],bufferViews:[],buffers:[]}
let chunks=[],bytes=0
function accessor(data,k,pos=false){
 let buf=Buffer.from(new Float32Array(data).buffer)
 let bufferView=gltf.bufferViews.push({buffer:0,byteOffset:bytes,byteLength:buf.length,target:34962})-1
 let info={bufferView,componentType:5126,type:'VEC'+k,count:data.length/k}
 if(pos){info.min=arr(k,()=>Infinity);info.max=arr(k,()=>-Infinity)
 for(let i=0;i<data.length;i++){let a=i%k;info.min[a]=min(info.min[a],data[i]);info.max[a]=max(info.max[a],data[i])}}
 chunks.push(buf);bytes+=buf.length
 return gltf.accessors.push(info)-1
}
const paints={s:['Satin',0,.7],m:['Tempered steel',.42,.38],g:['Chased gold',.39,.32],c:['Sapphire',.31,.22],e:['Glint',.0,.28]}
for(let [name,metallicFactor,roughnessFactor] of Object.values(paints))gltf.materials.push({name,pbrMetallicRoughness:{metallicFactor,roughnessFactor},doubleSided:true})
const toLinear=v=>v<=.04045?v/12.92:pow((v+.055)/1.055,2.4)
for(let name of [...new Set(pieces.map(p=>p.group))]){
 let children=[]
 gltf.scenes[0].nodes.push(gltf.nodes.push({name,children})-1)
 for(let p of pieces.filter(p=>p.group==name)){
  let primitives=[]
  for(let [material,type] of Object.keys(paints).entries()){
   let pos=[],ns=[],colors=[],uv=[],uv2=[]
   for(let f of p.faces){
    let [hex,kind='s']=f.color.split('/')
    if(kind!==type)continue
    let rgb=hex.match(/../g).map(a=>parseInt(a,16)/255)
    for(let vi=0;vi<3;vi++){
     let i=f.ids[vi];uv.push(bevelField(f,0,vi),bevelField(f,1,vi))
     let v=verts[i],occ=v.occ/(v.weight||1),shadow=v.key/max(.8,v.kw)
     uv2.push(bevelField(f,2,vi),Math.min(1,occ*.86+shadow*.29))
     let q=type==='e'?1:max(.33,1-.63*occ-.28*shadow)
     pos.push(...mul(v.p,.01));ns.push(...f.n)
     colors.push(...rgb.map((c,k)=>toLinear(c*min(1,q+(1-q)*[.01,.015,.15][k]))))
    }
   }
   if(pos.length)primitives.push({attributes:{POSITION:accessor(pos,3,true),NORMAL:accessor(ns,3),COLOR_0:accessor(colors,3),TEXCOORD_0:accessor(uv,2),TEXCOORD_1:accessor(uv2,2)},material})
  }
  if(!primitives.length)continue
  let mesh=gltf.meshes.push({name:p.name,primitives})-1
  children.push(gltf.nodes.push({name:p.name,mesh})-1)
 }
}
gltf.buffers.push({byteLength:bytes})
let json=JSON.stringify(gltf),info=Buffer.from(json+' '.repeat((4-Buffer.byteLength(json)%4)%4))
function u32(...values){return Buffer.from(new Uint32Array(values).buffer)}
fs.writeFileSync('viewer/Leon.glb',Buffer.concat([u32(0x46546c67,2,28+info.length+bytes,info.length,0x4e4f534a),info,u32(bytes,0x004e4942),...chunks]))

}
