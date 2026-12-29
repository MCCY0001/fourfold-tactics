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

enum Role { NORMAL, PRIMARY, DANGER_ACTION, TOGGLE, LINK }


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


static func field(h, r, selected, hot, pressed = false):
	var color = CHOSEN if selected else (HOVER if hot else INSET)
	var rim = TEAL if selected else (GOLD if hot else LINE)
	Metal.cut(h, r, 10., rim)
	Metal.cut(h, r.grow(-2. if selected or hot else -1.), 9., color.darkened(.20) if pressed else color)
	if selected:
		h.draw_line(r.position + Vector2(3,12), Vector2(r.position.x+3,r.end.y-12), TEAL, 4.)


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
	var gap = 38 if arrow else 12
	label(h,text,top.position.x+gap,p.y+size*.34-1,top.size.x-2*gap,size,ink,true,true)
	if arrow:
		var point = Vector2(top.end.x-43, p.y-1)
		h.draw_polyline(PackedVector2Array([point-Vector2(6,9),point+Vector2(3,0),point-Vector2(6,-9)]),ink,3.5,true)
		h.diamond(Vector2(top.position.x+41,p.y-1),6.,ink)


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
	if role == Role.LINK:
		ink = (GOLD if hot else SUB) if enabled else QUIET
		if hot:
			Metal.cut(h,r,9.,Color("35546b77"))
	elif role == Role.DANGER_ACTION:
		Metal.cut(h,r,10.,DANGER.darkened(.3))
		Metal.cut(h,r.grow(-1.5),9.,Color("753534") if hot else Color("45282c"))
		ink = Color("ffe1d3")
	elif not enabled:
		Metal.cut(h,r,10.,Color("162334"))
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
