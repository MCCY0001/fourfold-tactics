extends RefCounted
## The dial only displays the side already chosen by the battle.
const Icons = preload("res://src/ui/festival_icons.gd")
const CENTER = Vector2(800,420)
const GOLD = Color("edb95f")
const LIGHT = Color("fff1b1")
const BRONZE = Color("865328")
const INK = Color("081527")


static func glow(h,p,r,ink):
	h.draw_texture_rect(h.shadow_map,Rect2(p-Vector2.ONE*r,Vector2.ONE*2.*r),false,ink)


static func gather(h,side,t):
	var start=h.m.board_c[h.g.heroes[side].z]+Vector2.UP*26
	var color=h.BLUE if side==0 else h.RED
	var bend=Vector2(0,-72 if side==0 else 72)
	var alpha=smoothstep(0.,.12,t)*(1.-smoothstep(.72,1.,t))
	if alpha<.01: return
	for i in 13:
		var v=smoothstep(0.,.9,t-i*.015)
		var p=start.lerp(CENTER,v)+bend*sin(v*PI)
		var weight=alpha*(1.-i/13.)
		glow(h,p,37.,Color(color,weight*.53))
		h.draw_circle(p,1.+4.*weight,Color(LIGHT,weight),true,-1.,true)


static func portrait(h,side,first,enter,reveal,still):
	var race=h.g.heroes[side].race
	var ink=h.BLUE if side==0 else h.RED
	var won=reveal if side==first else 0.
	var direction=side*2-1
	var p=CENTER+Vector2.RIGHT*direction*(443.+(0. if still else 38.*(1.-enter)))
	var rim=ink.lerp(LIGHT,won)
	glow(h,p,216.,Color(ink,enter*(.23+.57*won)))
	# Crossfade the portrait independently of the board and the dial.
	var radius=99.+(0. if still else 5.*won)
	h.draw_circle(p,radius+11,Color(INK,enter),true,-1.,true)
	h.draw_circle(p,radius+9,Color(rim,enter),false,2.,true)
	Icons.portrait(h,race,p,radius,enter)
	for sign_x in [-1,1]:
		h.jewel(p+Vector2.RIGHT*(radius+9)*sign_x,8.,Color(rim,enter))
	h.mid(h.H.ALL[race].name,p.x-145,p.y+164,290,29,Color(ink,enter),true)
	if won>0.:
		h.mid("先手",p.x-145,p.y-139,290,28,Color(LIGHT,won),true)


static func face(h,angle,accent,alpha):
	# Brass bezel, blue and red enamel, then a raised compass rose.
	h.draw_circle(Vector2.ZERO,189.,Color(INK,alpha),true,-1.,true)
	h.draw_circle(Vector2.ZERO,135.,Color(Color("11283f"),alpha),true,-1.,true)
	for ring in [[183.,BRONZE,4.],[180.,LIGHT,3.],[176.,GOLD,5.],[140.,BRONZE,3.],[137.,GOLD,3.]]:
		h.draw_circle(Vector2.ZERO,ring[0],Color(ring[1],alpha),false,ring[2],true)
	for s in 2:
		var a=PI*(1-s)
		var color=h.BLUE if s==0 else h.RED
		h.draw_arc(Vector2.ZERO,169,a-1.48,a+1.48,72,Color(color.darkened(.38),alpha),5.,true)
		h.draw_arc(Vector2.ZERO,127,a-1.48,a+1.48,72,Color(color,.54*alpha),1.5,true)
		glow(h,Vector2.from_angle(a)*94.,94.,Color(color,.20*alpha))
	for i in 48:
		var a=i*TAU/48.
		var d=Vector2.from_angle(a)
		var main=i%4==0
		var hot=1.-smoothstep(0.,.29,absf(angle_difference(angle,a)))
		var color=Color(GOLD.lerp(Color.WHITE,hot),alpha)
		h.draw_line(d*(143 if main else 154),d*163,color,3. if main else 1.5,true)
		if main:
			h.jewel(d*180,6.5+hot*2.,color)
	for i in 16:
		var d=Vector2.from_angle(i*TAU/16.)
		var point=d*(121. if i%4==0 else (97. if i%2==0 else 74.))
		for edge in [-1,1]:
			var base=d*41.+d.orthogonal()*edge*15.
			var shade=Color("345673") if edge>0 else Color("1c3b59")
			h.draw_colored_polygon(PackedVector2Array([Vector2.ZERO,base,point]),Color(shade,alpha))
	for s in [-1,1]:
		var p=Vector2.RIGHT*s*181.
		var color=h.BLUE if s<0 else h.RED
		h.diamond(p,18.,Color(INK,alpha))
		h.diamond(p,15.,Color(GOLD,alpha))
		h.jewel(p,12.,Color(color,alpha))

	# A tapered, counterweighted hand with a dark silhouette over the ticks.
	var dir=Vector2.from_angle(angle)
	var normal=dir.orthogonal()
	var tip=dir*215.
	var tail=-dir*103.
	for side in [-1,1]:
		var wing=normal*side
		var edge=PackedVector2Array([tail,-dir*78.+wing*21.,-dir*43.+wing*12.,dir*51.+wing*23.,dir*139.+wing*10.,dir*126.+wing*26.,tip])
		var paint=LIGHT if side>0 else BRONZE
		h.draw_colored_polygon(edge,Color(paint,alpha))
		h.draw_polyline(edge,Color(INK,alpha),2.5,true)
		h.draw_colored_polygon(PackedVector2Array([dir*43.,dir*48.+wing*18.,dir*176.]),Color(accent if side>0 else accent.darkened(.5),alpha))
	h.jewel(-dir*78.,9.,Color(accent,alpha))
	h.draw_circle(Vector2.ZERO,47.,Color(INK,alpha),true,-1.,true)
	h.draw_circle(Vector2.ZERO,43.,Color(GOLD,alpha),false,5.,true)
	h.draw_circle(Vector2.ZERO,36.,Color(LIGHT,alpha),false,1.6,true)


static func draw(h,hand):
	var t=hand.elapsed
	var first=h.g.first_side
	var still=h.m.profile.reduced_motion
	var enter=smoothstep(.09,.56,t)
	var reveal=smoothstep(hand.BRAKE,hand.REVEAL,t)
	var accent=GOLD.lerp(h.BLUE if first==0 else h.RED,reveal)
	var fade=1.-smoothstep(hand.LOT_TIME-.2,hand.LOT_TIME,t)
	h.draw_rect(h.ThemeKit.SHEET,Color(Color("061022"),.86*enter))
	if not still and t<hand.SPIN:
		for s in 2: gather(h,s,t/hand.SPIN)
	var light=smoothstep(.14,.4,t)
	glow(h,CENTER,339.,Color(accent,.43*light*fade))
	if enter>0.:
		h.mid("决定先后手",0,136,1600,38,Color(h.CREAM,enter*fade),true)
		h.wings(Vector2(800,122),132,105,Color(GOLD,enter*fade))
		for s in 2: portrait(h,s,first,enter*fade,reveal,still)
	var open=smoothstep(.25,.56,t)
	if open>.01 and fade>.01:
		var scale=1. if still else (.18+.82*open+.115*sin(open*PI))*(.86+.14*fade)
		h.draw_set_transform(CENTER,0.,Vector2.ONE*scale)
		var angle=hand.angle_at(first,hand.REVEAL if still else t)
		face(h,angle,accent,open*fade)
		hand.crystal(h,Vector2.ZERO,28.,open*fade)
		h.draw_set_transform(Vector2.ZERO)
	if reveal>0.:
		h.mid("你是先手" if first==0 else "你是后手",0,731,1600,42,Color(accent,reveal*fade),true)
