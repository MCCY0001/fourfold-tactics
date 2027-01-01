extends RefCounted
## Reuse the existing brass shapes and the game's Chinese typeface. Callers
## own the hit rectangles. Only the inset is displaced during a press.
const Metal = preload("res://src/ui/ornaments.gd")
const NAVY = Color("091829")
const INSET = Color("10263a")
const HOVER = Color("1e4055")
const LINE = Color("476079")
const TEAL = Color("6de2ce")
const CHOSEN = Color("134654")
const BRASS = Color("d8ab65")
const GOLD = Color("ffd786")
const CREAM = Color("fff3d6")
const SUB = Color("b6ccda")
const QUIET = Color("8ca1b4")
const SUCCESS = Color("8de8b2")
const DANGER = Color("ff9380")
const ARMOR = Color("a9deff")
const TITLE = 42
const SECTION = 26
const BODY = 21
const NOTE = 18
const BUTTON = 24
const PRESS = .13
const SHEET = Rect2(0, 0, 1600, 900)

enum Role { NORMAL, PRIMARY, DANGER_ACTION, TOGGLE, SECONDARY, EXIT }
enum Nav { BACK, HOME, RETURN_TO, PLAIN }


static func label(h, text, x, baseline, width, size = BODY, color = CREAM, centered = false, strong = false):
	var face = h.bold if strong else h.reading
	var align = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	var actual = size
	if width > 0:
		while actual > 16 and face.get_string_size(text, align, -1, actual).x > width:
			actual -= 1
	h.draw_string(face, Vector2(x, baseline), text, align, width, actual, color)


static func tick(h, p, size, color = TEAL):
	var a = Vector2(-.82, 0.)
	var b = Vector2(-.23, .56)
	var c = Vector2(.87, -.60)
	h.draw_polyline(PackedVector2Array([p + size*a, p + size*b, p + size*c]), color, maxf(2., size*.29), true)


static func check_seal(h, p, radius = 15.):
	h.draw_circle(p, radius+2., NAVY, true, -1., true)
	h.draw_circle(p, radius, TEAL, true, -1., true)
	tick(h, p, radius*.72, NAVY)


static func edge(h, r, color, size = 19., thick = 2.):
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var p = r.get_center() + r.size*.5*Vector2(sx, sy)
			h.draw_polyline(PackedVector2Array([
				p - Vector2(size*sx, 0), p - Vector2(5*sx, 0),
				p - Vector2(0, 5*sy), p - Vector2(0, size*sy)
			]), color, thick, true)


# A stepped brass casting with an inset enamel face. Coordinates are in
# canvas pixels so the highlight stays thin on both signs and buttons.
static func plaque(h,rect,hot=false,pressed=false,tint=TEAL,muted=false,wine=false):
	var r=rect
	var rim=Color("96785a") if muted else (tint if hot else Color("e4a24e"))
	var bright=Color("b5a28a") if muted else (tint.lightened(.53) if hot else Color("fff1b2"))
	var dark=Color("34242c") if muted else (tint.darkened(.69) if hot else Color("754124"))
	var bevel=minf(r.size.y*.24,14.)
	Metal.cut(h,Rect2(r.position+Vector2(0,5),r.size),bevel+1,Color("100c1bca"))
	if pressed:r.position.y+=3
	Metal.cut(h,r.grow(1.),bevel+1,Color("20141c"))
	Metal.cut(h,r,bevel,dark)
	Metal.cut(h,Rect2(r.position,r.size-Vector2(0,3)),bevel,rim)
	Metal.cut(h,r.grow(-2.),bevel-2,Color("432a23"))
	Metal.cut(h,r.grow(-3.),bevel-3,Color("0b1324"))
	var face=r.grow(-5.)
	var fill=Color("1d2430") if muted else (Color("153d4d") if hot else Color("102136"))
	if wine:fill=Color("742736") if hot else Color("501e2b")
	if pressed:fill=fill.darkened(.26)
	Metal.cut(h,face,bevel-4,fill)
	var a=face.position
	var b=face.end
	var top=Color("345474") if not hot else tint.darkened(.58)
	if wine:top=Color("ca6951") if hot else Color("a74a45")
	if muted or pressed:top=fill
	var span=bevel-4
	var mid=face.get_center().y
	h.draw_polygon(PackedVector2Array([a+Vector2(0,span),a+Vector2(span,0),Vector2(b.x-span,a.y),Vector2(b.x,a.y+span),Vector2(b.x,mid),Vector2(a.x,mid)]),PackedColorArray([top,top,top,top,fill,fill]))
	h.draw_line(a+Vector2(span,1),Vector2(b.x-span,a.y+1),Color(bright,.34),1.)
	h.draw_line(Vector2(a.x+span,b.y-1),b-Vector2(span,1),Color("06111c"),2.)
	for side in [-1,1]:
		var pos=Vector2(r.get_center().x+r.size.x*.5*side,r.position.y)
		var along=Vector2(-side,0)
		var down=Vector2.DOWN
		var ledge=pos+along*bevel
		h.draw_line(ledge,ledge+along*r.size.x*.29,bright,1.5)
		h.draw_line(ledge,pos+down*bevel,bright,2.)
		h.draw_line(pos+down*bevel,pos+down*(r.size.y-bevel),rim,1.5)
		var rivet=pos+along*8+down*(r.size.y*.5)
		h.jewel(rivet,4.,dark)
		h.jewel(rivet-Vector2(0,1),2.6,bright)
		if r.size.y>50.:
			var p=pos+down*r.size.y
			h.draw_polyline(PackedVector2Array([p-down*(bevel+7)+along*4,p-down*bevel+along*4,p-down*4+along*bevel,p-down*4+along*(bevel+11)]),rim,2.)
	if hot:
		var rim_rect=Rect2(r.position,r.size-Vector2(0,3))
		rim_light(h,rim_rect,bevel,bright)


static func rim_phase(t):
	# Peak speed at the two long-edge midpoints, ease into both ends.
	return t+.72*sin(2.*TAU*t)/(2.*TAU)


static func rim_light(h,r,bevel,bright):
	if h.m.profile.reduced_motion or not h.m.profile.flash:
		return
	var phase=rim_phase(fposmod(h.m.tick/3.6,1.))
	var p=rim_point(r,bevel,phase)
	var half=r.size.x*.5-bevel
	var across=absf(p.x-r.get_center().x)/maxf(1.,half)
	var strength=1.-smoothstep(.18,.99,across)
	if strength<=0.:return
	var peak=1.-smoothstep(.0,.40,across)
	var alpha=strength*(.45+.55*peak)*(.66 if h.m.profile.flash==1 else 1.)
	var frost=Color("c1f6ff").lerp(Color.WHITE,peak)
	var length=minf((1.-across)*half,10.+34.*peak)
	var span=Vector2(length,4.+peak*4.)
	h.draw_texture_rect(h.shadow_map,Rect2(p-span,span*2.),false,Color("66dbff",alpha*.72))
	for side in [-1,1]:
		var tail=p+Vector2.RIGHT*side*length
		h.draw_polygon(PackedVector2Array([p+Vector2.UP*1.6,tail,p+Vector2.DOWN*1.6]),
			PackedColorArray([Color(frost,alpha),Color(bright,0.),Color(frost,alpha)]))
	preload("res://src/ui/wordmark.gd").star(h,p,3.+peak*4.5,Color(frost,alpha))


# Walk the enamel rim clockwise at uniform speed, including its four bevels.
static func rim_point(r,bevel,phase):
	var points=Metal.outline(r,bevel)
	var top=points[0].distance_to(points[1])
	var corner=points[1].distance_to(points[2])
	var side=points[2].distance_to(points[3])
	var perimeter=2.*(top+side+2.*corner)
	var remaining=fposmod(top*.5+phase*perimeter,perimeter)
	for i in points.size():
		var next=points[(i+1)%points.size()]
		var span=points[i].distance_to(next)
		if remaining<=span:return points[i].move_toward(next,remaining)
		remaining-=span
	return points[0]


static func field(h,r,selected,hot,pressed=false):
	plaque(h,r,selected or hot,pressed,TEAL if selected else GOLD)


static func panel(h, r, tint = BRASS):
	Metal.cut(h, Rect2(r.position + Vector2.DOWN * 5., r.size), 15., Color("020916a0"))
	Metal.cut(h, r, 15., tint.darkened(.34))
	Metal.cut(h, r.grow(-1.5), 14., Color("0b1c2cfb"))
	h.draw_line(r.position + Vector2(16,1), Vector2(r.end.x - 16,r.position.y+1), tint, 1.6)
	edge(h, r, tint, 22., 2.)


static func primary(h, r, text, hot = false, pressed = false, size = 29, arrow = false):
	var offset = 3. if pressed else 0.
	var top = Rect2(r.position + Vector2.DOWN*offset, r.size - Vector2.DOWN*offset)
	var inset = Color("dda34e") if pressed else (Color("ffe5a2") if hot else Color("f9c66d"))
	if hot:
		h.draw_texture_rect(h.shadow_map, r.grow(23), false, Color("ffbb5344"))
	Metal.cut(h, Rect2(r.position+Vector2.DOWN*4., r.size), 15, Color("050c18c4"))
	Metal.cut(h, top, 15, BRASS)
	Metal.cut(h, top.grow(-2), 13, Color("57371e"))
	Metal.cut(h, top.grow(-4), 12, Color("be7934"))
	Metal.cut(h, top.grow_individual(-4,-4,-4,-7), 12, inset)
	var a = top.position + Vector2(16,5)
	h.draw_line(a, Vector2(top.end.x - 16, a.y), Color("fff1c0"), 2.)
	var p = top.get_center()
	var ink = Color("302015")
	if not arrow and r.size.x>=104:
		for side in [-1,1]:
			var stud=p+Vector2(side*(r.size.x*.5-14),0)
			Metal.stud(h,stud,3.6,BRASS)
			h.draw_line(stud+Vector2(-side*7,-3),stud+Vector2(-side*7,3),Color("ba7836"),1.6)
	var gap = 38 if arrow else (19 if r.size.x>=104 else 10)
	label(h,text,top.position.x+gap,p.y+size*.34-1,top.size.x-2*gap,size,ink,true,true)
	if arrow:
		var point = Vector2(top.end.x-43, p.y-1)
		h.draw_polyline(PackedVector2Array([point-Vector2(6,9),point+Vector2(3,0),point-Vector2(6,-9)]),ink,3.5,true)
		h.diamond(Vector2(top.position.x+41,p.y-1),6.,ink)


# Keep the full touch target even when the top bar needs a shorter face.
static func navigation(h,id,r,text,icon=Nav.BACK,size=BUTTON,inset=0):
	h.buttons[id]=r
	var hot=r.has_point(h.mouse) or h.keyboard_id==id
	var pressed=h.pressing(id)
	var face=r.grow_individual(0,-inset,0,-inset)
	plaque(h,face,hot,pressed)
	var center=face.get_center()+Vector2(0,2 if pressed else -1)
	var gap=0 if icon==Nav.PLAIN else size+10
	var width=minf(r.size.x-36-gap,h.bold.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)
	var x=roundf(center.x-(width+gap)*.5)
	if icon!=Nav.PLAIN:
		var p=Vector2(x+size*.5,center.y)
		var tint=TEAL if hot else GOLD
		var d=size*.41
		if icon==Nav.HOME:
			h.draw_polyline(PackedVector2Array([p+Vector2(-d,0),p+Vector2(0,-d),p+Vector2(d,0)]),tint,3.,true)
			h.draw_rect(Rect2(p+Vector2(-.74*d,0),Vector2(1.48*d,d)),tint)
			h.draw_rect(Rect2(p+Vector2(-.24*d,.36*d),Vector2(.48*d,.7*d)),NAVY)
		else:
			var tip=p+Vector2(-d,0)
			h.draw_polyline(PackedVector2Array([tip+Vector2(.84*d,-.84*d),tip,tip+Vector2(.84*d,.84*d)]),tint,3.5,true)
			h.draw_line(tip,p+Vector2(d,0),tint,3.5,true)
			if icon==Nav.RETURN_TO:
				h.draw_line(p+Vector2(d,-d),p+Vector2(d,1.75),tint,3.5,true)
	label(h,text,x+gap,center.y+size*.34,width,size,CREAM,true,true)


static func secondary_face(h,r,hot,pressed,enabled,selected=false):
	var face=Rect2(r.position+Vector2.DOWN*(2 if pressed else 0),r.size)
	var rim=GOLD if hot else (TEAL if selected else LINE)
	var fill=HOVER if hot else (CHOSEN if selected else INSET)
	Metal.cut(h,face,9.,rim if enabled else LINE.darkened(.4))
	Metal.cut(h,face.grow(-1.5),8.,NAVY if pressed or not enabled else fill)


static func button(h, id, r, text, role = Role.NORMAL, selected = false, enabled = true, size = BUTTON):
	if enabled:
		h.buttons[id] = r
	var hot = enabled and r.has_point(h.mouse)
	var pressed = enabled and h.pressing(id)
	if role == Role.PRIMARY and enabled:
		primary(h,r,text,hot,pressed,size)
		return
	var ink = CREAM if enabled else QUIET
	var x = r.position.x
	var width = r.size.x
	if role == Role.SECONDARY:
		hot = hot or (enabled and h.keyboard_id == id)
		secondary_face(h,r,hot,pressed,enabled,selected)
		if hot: ink = GOLD
	elif not enabled:
		plaque(h,r,false,false,TEAL,true)
	elif role in [Role.EXIT,Role.DANGER_ACTION]:
		plaque(h,r,hot,pressed,DANGER if role==Role.DANGER_ACTION else GOLD,false,true)
		ink=Color("fff0d5")
	else:
		field(h,r,selected,hot,pressed)
		if role == Role.TOGGLE:
			var p = Vector2(x+24,r.get_center().y)
			h.draw_circle(p,11.,TEAL if selected else QUIET,false,2.,true)
			if selected:
				tick(h,p,8.)
			x += 36
			width -= 44
		if selected:
			ink = TEAL
	label(h,text,x+6,r.get_center().y+size*.34+(2 if pressed else 0),width-12,size,ink,true,selected or hot)


static func input_style(control: LineEdit, face: Font, size = BODY):
	control.add_theme_font_override("font", face)
	control.add_theme_font_size_override("font_size", size)
	control.add_theme_color_override("font_color", CREAM)
	control.add_theme_color_override("font_placeholder_color", SUB)
	control.add_theme_color_override("caret_color", GOLD)
	control.add_theme_color_override("selection_color", CHOSEN)
	for state in ["normal", "focus"]:
		var frame = StyleBoxFlat.new()
		frame.set_border_width_all(2 if state == "focus" else 1)
		frame.bg_color = NAVY
		frame.border_color = GOLD if state == "focus" else LINE
		frame.set_corner_radius_all(4)
		frame.content_margin_left = 12.
		frame.content_margin_right = 12.
		control.add_theme_stylebox_override(state, frame)


# Keep one active hit map. A press behind a sheet cannot submit a choice.
static func shade(h, bounds, tint = BRASS):
	h.buttons.clear()
	h.draw_rect(SHEET, Color("030c19d1"))
	panel(h, bounds, tint)


static func tabs(h, id, r, text, selected, size = BODY):
	button(h,id,r,text,Role.NORMAL,selected,true,size)
	if selected:
		var p = Vector2(r.get_center().x,r.end.y)
		h.draw_line(p - Vector2(19,0),p + Vector2(19,0),TEAL,3.)


static func pager(h, r, index, total, prev_id, next_id):
	if total <= 1:
		return
	var w = minf(68., r.size.x * .28)
	button(h,prev_id,Rect2(r.position,Vector2(w,r.size.y)),"‹",Role.NORMAL,false,index > 0,32)
	label(h,"%d / %d" % [index+1,total],r.position.x+w,r.get_center().y+7,r.size.x-w*2,BODY,SUB,true)
	button(h,next_id,Rect2(r.end.x-w,r.position.y,w,r.size.y),"›",Role.NORMAL,false,index+1 < total,32)


static func badge(h, r, text, color = GOLD, size = NOTE):
	Metal.cut(h,r,6.,Color("081629f2"))
	label(h,text,r.position.x+4,r.get_center().y+size*.34,r.size.x-8,size,color,true,true)
