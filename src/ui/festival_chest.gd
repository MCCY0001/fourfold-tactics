extends RefCounted
## The lock is fixed across all nine painted poses. Light and particles run
## on the game clock, independently of the pose rate and without gameplay RNG.
const GOLD=preload("res://assets/festival/reward_chest.png")
const CURSED=preload("res://assets/festival/cursed_chest.png")
const D=preload("res://data/cards.gd")
const RELEASE=.71
const REBOUND=.21
const DARK_RELEASE=1.54
const FLIGHT=.49
const DARK_GAP=.16
const DARK_READY=DARK_RELEASE+2*DARK_GAP+FLIGHT

# Anchor the seam over the front lock. The art is not evenly spaced in the atlas.
static func sprite(h,p,w,dark,frame,opacity):
	var col=frame%3
	var row=frame/3
	var pivot=Vector2([214,628,1045][col],[209,615,1059][row]) if dark else Vector2([220,624,1029][col],[232,637,1046][row])
	var crop=Rect2(pivot-Vector2(191,225),Vector2(386,388)) if dark else Rect2(pivot-Vector2(157,202),Vector2(310,344))
	var scale=w/(333. if dark else 262.)
	var rect=Rect2(p+(crop.position-pivot)*scale,crop.size*scale)
	h.draw_texture_rect_region(CURSED if dark else GOLD,rect,crop,Color(1,1,1,opacity))

# The player has already opened this chest to choose a pack. Bounce that
# same open pose once, then move it out of the way of the treasure descriptions.
static func rebound(h,t,tint):
	var bounce=sin(PI*clampf(t/(REBOUND*2.),0.,1.))
	var settle=smoothstep(REBOUND,REBOUND+.49,t)
	var p=Vector2(800,752.-38.*bounce+102.*settle)
	draw(h,p,160.+22.*bounce-88.*settle,false,100.,tint)
	if bounce>.01:haze(h,p-Vector2(0,10),Vector2(104,38),tint.lightened(.48),bounce*.78)

static func haze(h,p,extent,color,power):
	h.draw_texture_rect(h.shadow_map,Rect2(p-extent,extent*2),false,Color(color,clampf(power,0.,1.)))

static func ray(h,p,tip,width,tint,power):
	var side=(tip-p).normalized().orthogonal()*width
	var c=Color(tint,power)
	var uv=PackedVector2Array([Vector2(0,.46),Vector2(1,.46),Vector2.ONE,Vector2(0,1)])
	h.draw_polygon(PackedVector2Array([p-side*.22,p+side*.22,tip+side,tip-side]),PackedColorArray([c]),uv,h.shadow_map)

static func star(h,p,width,tint,alpha):
	if width<1.6:
		h.draw_circle(p,.7,Color(tint,alpha),true,-1,true)
		return
	var shape=PackedVector2Array([Vector2(0,-1),Vector2(.16,-.16),Vector2(.66,0),Vector2(.16,.16),
		Vector2(0,1),Vector2(-.16,.16),Vector2(-.66,0),Vector2(-.16,-.16)])
	h.draw_set_transform(p,0,Vector2.ONE*width)
	h.draw_colored_polygon(shape,Color(tint,alpha))
	h.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

# t is negative while sealed. Keep the lock still until the player commits.
static func draw(h,p,w,dark,t,tint,opacity=1.):
	var reduced=h.m.profile.reduced_motion
	var time=0. if reduced else h.m.tick
	var duration=DARK_RELEASE if dark else RELEASE
	var u=t/duration
	var charge=smoothstep(0.,.55,u)*(1.-smoothstep(.55,.79,u))
	var lid=smoothstep(.32 if dark else .1,.98,u)
	var flash=smoothstep(.56,.93,u)*(1.-smoothstep(.98,1.52,u))
	var pulse=.5+.5*sin(time*2.6)
	var frame=roundi(lid*8.)
	var base=p+Vector2(0,w*.39)
	haze(h,base,Vector2(.76,.14)*w,Color("080311"),opacity*.96)
	haze(h,p,Vector2.ONE*w*(.92+flash*.44),tint,(.31+.12*pulse+.34*charge+.45*flash)*opacity)
	if not reduced:
		p.y-=w*.019*sin(PI*lid)
		for j in 16:
			var f=fposmod(time*(.23+.026*(j%5))+j*.618,1.)
			var mote=p+Vector2((.38+.21*absf(sin(j*43.)))*(1 if j%2 else -1)+.032*sin(time*3+j),.32-f*.92)*w
			var strength=sin(f*PI)*opacity
			if strength>.08:star(h,mote,(.006+.005*(j%3))*w*strength,tint.lightened(.48),strength*.87)
	sprite(h,p,w,dark,frame,opacity)
	if reduced:return
	var lock=p+w*(Vector2(-.101,.153) if dark else Vector2(.127,.155))
	haze(h,lock,Vector2(.14,.12)*w,tint,(.13+.12*pulse+.57*charge)*opacity)
	if charge>.02:
		haze(h,lock,Vector2(.3,.016)*w,Color("fff1da"),charge*.95*opacity)
		star(h,lock,w*.065*charge,Color.WHITE,opacity)
	if flash<.01:return
	var mouth=p-Vector2(0,w*.045)
	for j in 13:
		var dir=Vector2.from_angle(-1.57+.104*(j-6)+.05*sin(j*51.+time*3.))
		var reach=w*(.38+.39*absf(sin(j*13.)))*flash
		var source=mouth+Vector2((j-6)*w*.036,0)
		ray(h,source,source+dir*reach,w*.083,tint.lightened(.37),opacity*flash*.64)
	haze(h,mouth,Vector2(.48,.125)*w,tint.lightened(.58),flash*opacity*.95)
	haze(h,mouth,Vector2(.36,.04)*w,Color.WHITE,flash*opacity)

# Common items have a soft glow. Higher tiers gain sparks, crystal facets,
# amber light shafts and finally a crimson and gold starburst.
static func arrival(h,p,r,q,age):
	var tint=Color(D.TINT[q])
	var t=clampf(age/(.65+q*.105),0.,1.)
	var pulse=sin(t*PI)
	haze(h,p,Vector2.ONE*r*(1.2+q*.16),tint,.23+.08*q+(.28+.05*q)*pulse)
	if t>=1. or q==0 or h.m.profile.reduced_motion:return
	if q>=3:
		for j in (12 if q==4 else 7):
			var a=Vector2.from_angle(TAU*j/(12 if q==4 else 7)+.31*t) if q==4 else Vector2.from_angle(-PI*.5+(j-3)*.17)
			var beam=Color("ffdb73") if q==4 and j%2 else tint
			ray(h,p-a*r*.16,p+a*r*(1.33+.66*pulse+.2*cos(24.*j)),r*.145,beam,.92*pulse)
	for j in [0,5,9,15,22][q]:
		var dir=Vector2.from_angle(j*2.4+.49*t)
		var point=p+dir*r*(.42+.83*t+.22*sin(j*5.7))
		var shine=pulse*(.61+.39*sin(t*14.+j*8.))
		if shine<.05:continue
		var c=tint.lightened(.6)
		if q==2:
			h.jewel(point,shine*r*.069,Color(c,shine))
		else:
			star(h,point,shine*r*(.035+.018*q),c,shine)
			if q==4:star(h,point,r*.034*shine,Color("ffe286"),shine)
