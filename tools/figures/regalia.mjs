// Hero wardrobe variants, in the same local space as the corresponding
// permanent slot. Keep head and shoulder details on the garment's joint.
import {Y,Z,O,at,add,pipe,plaque,block,rod,lathe,shell,bead,diamond} from '../leon_preview/sculpt.mjs'

const {sin,cos,PI,abs}=Math
const sides=[-1,1]
const bone='ffecca/b', leather='673727/l', bronze='ae5e27/m', iron='37384c/m', snow='dcf1ff/a'

export function regalia({tint,ring,leaf,feather,spike,brooch}){
 function blossom(p,c,e,size,turn=0){
  at(p,()=>{
   for(let j=0;j<5;j++){
    const a=2*PI*j/5
    leaf(O,[size*sin(a),size*cos(a),2],size*.32,j%2?c:tint(c,1.23))
   }
   bead([0,0,3],size*.28,size*.28,3,e,7,4)
  },turn)
 }
 function tassel(p,c,e,height){
  at(p,()=>{
   rod(O,[0,-height*.58,0],1.8,e,6)
   lathe([[-height,5],[-height*.58,3],[-height*.49,4],[-height*.4,2]],[c,e,c],7)
  })
 }

 function headdress(r,n,c,e){
  switch(r){
   case 0:
    if(n===1){
     for(const s of sides){
      leaf([s*11,33,49],[s*40,62,25],13,e)
      pipe([[s*15,29,54],[s*34,35,49],[s*48,43,33]],[5,7,.6],bronze)
     }
    }else if(n===4){
     for(let j=-1;j<=1;j++)pipe([[j*5,59,3],[j*8,79,0],[j*11,88,-24],[j*9,71,-51],[j*11,38,-78]],[6,8,10,8,.22],j?'ab2529/t':'eb4941/t',7)
    }else if(n===2||n===5){
     for(const s of sides)for(let j=0;j<3;j++)leaf([s*36,20+j*5,36],[s*(82-10*j),34+j*16,-7],10,n===2?snow:'63d397/c')
    }else if(n===3){
     for(const s of sides)for(let i=0;i<3;i++)leaf([s*(8+13*i),32,49-i*4],[s*(10+19*i),83-i*10,17],12,e)
    }
    break
   case 1:
    if(n===1||n===4){
     shell(-150,150,18,[[15,58,56],[27,59,56]],[leather])
     for(const s of sides)at([s*25,20,55],()=>{
      ring(O,17,4.5,e)
      bead(O,15,15,5,n===4?'f77024/c':'66ccff/c',12,5)
      pipe([[-9,2,4],[-5,8,5],[1,10,4]],[.1,1.8,.14],snow)
     },s*19)
     block([0,20,59],17,7,6,bronze,1)
    }else if(n===3){
     ring([0,32,58],19,4,e)
     bead([0,32,58],17,17,9,'29cddb/c',10,6)
     for(const s of sides)rod([s*38,31,20],[s*55,56,17],8,bronze,8)
    }else for(let i=-2;i<=2;i++)spike([i*12,44,22],[i*18,83-abs(i)*11,10],11,i%2?e:c,5)
    break
   case 2:
    for(const s of sides){
     if(n===4){
      pipe([[s*41,24,41],[s*60,40,26],[s*64,66,13],[s*56,79,11]],[6,5,3,.2],leather)
      spike([s*61,48,23],[s*82,62,12],4,leather)
     }else if(n===3||n===5){
      if(s===-1||n===3)blossom([s*36,28,53],c,e,19,s*22)
      if(n===5&&s===-1)tassel([-51,25,45],c,e,31)
     }else for(let i=0;i<4;i++)leaf([s*(7+10*i),32,57-5*i],[s*(18+i*11),58-3*i,44-5*i],7,n===1?e:snow)
    }
    break
   case 3:
    for(const s of sides){
     const flame=n===5?'56deff/c':n===1?'ff6223/c':e
     for(let j=0;j<(n===4?1:3);j++){
      const x=s*(9+j*14)
      pipe([[x,26,44-j*4],[x*1.16,48,38-j*4],[x*1.4,54+n*4-j*4,17],[x*1.27,64+n*5-j*6,-11]],[6,9,6,.2],[iron,c,flame],6)
     }
    }
    break
   case 4:
    if(n===2||n===4){
     for(let j=0;j<(n===2?5:2);j++)feather([-37,26,31],[-89+j*15,57+j*9,-26],10,j%2?bone:c)
    }else for(const s of sides){
     pipe([[s*3,24,57],[s*24,26,51],[s*43,23,30],[s*52,17,3]],[7,8,7,3],leather)
     for(let j=0;j<(n===1?1:3);j++)pipe([[s*(8+13*j),22,55-j*6],[s*(13+j*14),40,50-j*5],[s*(12+j*18),57-4*j,37-j*6]],[6,7,.2],bone)
     if(n===5)pipe([[s*34,23,41],[s*45,1,41],[s*38,-23,43]],[7,11,3],bone,6)
    }
    break
   case 5:
    // The comb sits below the ear bowl. No spikes through the top of the head.
    for(const s of sides){
     if(n===4&&s>0)continue
     const p=[s*48,18,38]
     rod(p,[s*66,43,14],2.4,e,7)
     if(n===2||n===3){
      if(n===3)blossom(p,c,e,15,s*32)
      const x=s*59
      rod(p,[x,8,35],1.5,e)
      at([x,3,35],()=>lathe([[-13,3],[-10,6],[-8,8],[5,8],[9,5],[11,4]],[bronze,e,n===2?'f6bd52/g':'ff7545/c',e,bronze],9))
      tassel([x,-8,35],c,e,18)
     }else if(n===1){
      for(const t of sides)leaf(p,[s*(51+13*t),32,35-t*6],9,c)
      tassel(p,c,e,22)
     }else if(n===5){
      ring(p,12,2.6,e,s*32)
      for(let j=-1;j<=1;j++)leaf(p,[s*(62+j*6),21+j*10,21],6,c)
     }else blossom(p,c,e,16,s*34)
    }
    break
   case 6:
    for(const s of sides){
     if(n===1||n===3){
      const p=[s*48,44,-19]
      pipe([p,[s*53,65,-22],[s*47,75,-30],[s*51,85,-36]],[7,6,4,.3],e)
      spike([s*52,61,-21],[s*66,72,-20],5,c)
     }else for(let j=0;j<(n===4?1:3);j++)spike([s*(13+j*11),41,20-j*14],[s*(17+j*16),75-j*7,-16-j*12],9,n===4?snow:e,5)
    }
    break
   case 7:
    for(const s of sides){
     if(n===1||n===3)at([s*46,22,36],()=>{
      rod(O,[0,-24,0],2,e)
      lathe([[-34,3],[-28,7],[-13,7],[-9,5]],[e,'79edff/c',e],6)
     })
     if(n===2||n===5)leaf([s*28,30,43],[s*64,67,-4],14,e)
     if(n===3)for(let j=0;j<3;j++)leaf([s*(6+j*13),41,40-j*5],[s*(10+j*17),84-j*9,24-j*5],9,e)
    }
    break
  }
 }

 // Different load-bearing shapes per profession. Coordinates are relative
 // to the shoulder socket so left and right remain independently poseable.
 function pauldron(r,n,s,c,e){
  const outward=(x,y,z)=>[s*x,y,z]
  const soft=r===2||r===7
  const w=(soft?29:r===4?42:37)+[0,1,0,3,-5,0][n]
  const depth=w+(soft?2:5)
  const h=[0,21,19,25,15,21][n]
  const tone=n===4&&r!==6?leather:c
  lathe([[-15,w-3,depth-3],[-11,w+2,depth+1],[-5,w+2,depth+1],[h*.5,w-3,depth-3],[h,w*.62,depth*.65],[h+3,7,9]],
   [iron,n===4?bronze:e,tone,tint(tone,1.13),tone],soft?10:12)
  if(r===0){
   if(n===1||n===3){
    // A lion mask with a raised muzzle, low mane and two swept ears.
    at(outward(9,1,depth),()=>{
     for(let j=-2;j<=2;j++)leaf([j*6,5,-3],[j*10,-22+abs(j)*5,1],7,bronze)
     for(const t of sides){
      leaf([t*9,7,2],[t*17,20,-1],8,e)
      pipe([[t*2,6,6],[t*8,10,7],[t*14,9,2]],[2,3,.3],e)
     }
     bead([0,0,2],12,11,8,e,9,5)
     block([0,-5,10],14,9,6,bronze,2)
     plaque(diamond(5,3),14,3,iron)
    },s*18)
   }else if(n===4)plaque([[-16,11],[18,11],[16,-11],[2,-25],[6,-5],[-6,-15],[-16,-8]],depth+1,6,c,2,e)
   else for(let j=0;j<4;j++)leaf(outward(12,6,28-j*9),outward(58-j*7,24+j*6,-6-j*9),10,n===2?snow:e)
  }else if(r===1){
   if(n===3){
    at(outward(6,0,depth),()=>{
     ring(O,18,3.7,e)
     for(let j=0;j<6;j++)at(O,()=>block([7,1,0],15,4,5,bronze,1),0,j*60)
     bead([0,0,2],6,6,4,'8deaff/c',8,4)
    },s*18)
   }else if(n===2){
    for(let i=-1;i<=1;i++)spike(outward(21,4,17*i),outward(47,39-11*abs(i),21*i),11,'77dafa/c',5)
   }else if(n!==4){
    for(let j=0;j<(n===5?3:2);j++){
     const p=outward(24,28+6*j,12-17*j)
     rod(outward(21,2,p[2]),p,8,iron,9)
     rod(p,add(p,[0,5,0]),10,bronze,9)
     rod(add(p,[0,5,0]),add(p,[0,6,0]),6,'1b1927',9)
    }
   }
  }else if(r===2){
   for(let j=-2;j<=2;j++){
    const t=j*.61
    const start=outward(0,17,9*sin(t))
    const tip=outward((n===5?54:42)*cos(t),[0,-17,18,-20,-10,12][n]-4*j,44*sin(t))
    leaf(start,tip,n===4?8:12,j%2?tint(c,1.35):e,Y)
   }
   if(n===3)for(let j=0;j<3;j++)blossom(outward(9+8*j,10-8*j,30-j*3),c,e,10,s*14)
  }else if(r===3||r===6){
   for(let j=-1;j<=1;j++){
    const p=outward(16,10,23*j)
    if(r===3){
     pipe([p,outward(32,19,25*j),outward(51,41-abs(j)*10,28*j),outward(48,56-abs(j)*12,29*j)],[11,12,6,.14],
      n===4||n===1?bone:n===3?'db2347/c':n===5?'73cfff/c':c,6)
    }else if(n===2||n===5)spike(p,outward(54,43-abs(j)*8,30*j),13,n===5?'efbaff/c':'9debff/c',5)
    else for(let i=0;i<(n===3?3:1);i++)leaf(outward(8+8*i,22-i*7,20*j),outward(47+6*i,n===4?37:-9-i*11,32*j),15,i%2?e:tint(c,1.24),Z)
   }
  }else if(r===4){
   for(let i=-3;i<=3;i++){
    const t=i*.45
    feather(outward(-6,22,11*sin(t)),outward(51*cos(t),-16-3*abs(i),55*sin(t)),17,i%2?tint(c,.77):c,Y)
   }
   if(n===2||n===4){
    for(let j=-1;j<=1;j++)pipe([outward(5,9,43),outward(13+j*6,3,48),outward(17+j*11,-12,45)],[.4,3,.2],e,6)
   }else for(let j=-1;j<=1;j++){
    const y=n===5?41:-27
    pipe([outward(27,14,j*24),outward(47,9,j*28),outward(61,y*.5,j*28),outward(60,y,j*24)],[8,11,7,.19],bone)
   }
  }else{
   for(let j=-2;j<=2;j++){
    const end=outward(39-3*abs(j),-26+9*sin(j+n),17*j)
    if(n===4)at(end,()=>block(O,12,29,3,'efd4af/t',1),s*31,j*11)
    else pipe([outward(0,12,5*j),outward(26,11,11*j),end,add(end,[s*9,-13,-12])],[6,11,7,.23],[c,e,c],7)
   }
   if(n===1||n===3||n===5)brooch(outward(7,1,depth),11,'8fedff',e,s*13)
  }
 }
 return {headdress,pauldron}
}
