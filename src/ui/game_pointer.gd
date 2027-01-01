extends RefCounted

# Double each pixel of the enamelled arrow. Using the OS cursor keeps the
# tip on the input position even when a 3D frame takes longer to render.
enum Mode { IDLE, HOT, PRESS, DRAG, AIM }
const TIP = Vector2(1, 1)
const ARROW = [
	"##",
	"#W##",
	"#WWG##",
	"#WGGYG##",
	"#WGWWGYG##",
	"#WGWCCGYG##",
	"#WGWCCCGGYG##",
	" #WGCCBBBGGYG##",
	" #WGCBBDDDGGGGY##",
	" #WGBBDDGGGGGGGGY#",
	" #WGBDDGGW########",
	"  #WGDDGWGY#",
	"  #WGDGWGCGY#",
	"  #WGGG#YGBGY#",
	"  #WGG# #YGBGY#",
	"   #GG#  #YGWGY#",
	"   #G#    #YGGY#",
	"   ##      #YY#",
	"            ##"
]
const RETICLE = [
	"        ###",
	"        #G#",
	"     ####W####",
	"    #GGG#W#GGG#",
	"   #G#  #Y#  #G#",
	"  #G#    #    #G#",
	"  #G#         #G#",
	"  #G#         #G#",
	"####Y#       #Y####",
	"#GWWY#   W   #YWWG#",
	"####Y#       #Y####",
	"  #G#         #G#",
	"  #G#         #G#",
	"  #G#    #    #G#",
	"   #G#  #Y#  #G#",
	"    #GGG#W#GGG#",
	"     ####W####",
	"        #G#",
	"        ###"
]
const PALETTE = [
	["adf5ff","2699ee","154384"],
	["ffffff","57ffe2","079ca9"],
	["fff6b2","ffa948","b84217"],
	["ffffff","ce96ff","6738b8"],
	["fff6ae","ff9851","b53329"]
]
var icons = {}
var current = -1
var held = false
var ripples = []


static func icon(mode):
	var colors = {"#": Color("081528"), "W": Color("fff9de"), "G": Color("ffc85b"), "Y": Color("a55720")}
	for i in 3:
		colors["CBD"[i]] = Color(PALETTE[mode][i])
	var bitmap = Image.create(40,40,false,Image.FORMAT_RGBA8)
	var shape = RETICLE if mode == Mode.AIM else ARROW
	if mode == Mode.AIM:
		colors.G = colors.B
		colors.Y = colors.D
	for y in shape.size():
		for x in shape[y].length():
			var ink = shape[y][x]
			if ink != " ":
				bitmap.fill_rect(Rect2i(x*2,y*2,2,2),colors[ink])
	return ImageTexture.create_from_image(bitmap)


func reset():
	if current >= 0:
		Input.set_custom_mouse_cursor(null)
		current = -1
	held = false
	ripples.clear()


func mode_at(h, pos):
	var m = h.m
	if m.dragging_view or (m.can_inspect() and m.dragging):
		return Mode.DRAG
	if held:
		return Mode.PRESS
	if h.button_at(pos) != "":
		return Mode.HOT
	if m.opening_hand.active and m.opening_hand.card_at(pos) >= 0:
		return Mode.HOT
	if m.can_inspect() and m.wait <= 0 and m.g.side == 0:
		if h.card_at(pos) >= 0:
			return Mode.HOT
		var z = m.action_cell(pos)
		if z >= 0:
			if z in m.aim or z in m.marks or (not m.g.steps.is_empty() and z in m.bonus_targets()):
				return Mode.AIM
			if z in m.focus_path or z in h.g.units:
				return Mode.HOT
	return Mode.IDLE


func input(e, reduced):
	var touch = e is InputEventScreenTouch
	if touch:
		if e.index != 0: return
	elif e is InputEventMouseButton:
		if e.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]: return
		if e.button_index == MOUSE_BUTTON_LEFT:
			held = e.pressed
	else:
		return
	if reduced or (touch and e.canceled):
		return
	var cancel = not touch and e.button_index == MOUSE_BUTTON_RIGHT
	if cancel and not e.pressed: return
	if ripples.size() >= 6: ripples.pop_front()
	ripples.append([e.position,Time.get_ticks_msec(),cancel,e.pressed])


func draw(h):
	if not h.m.handheld and DisplayServer.get_name() != "headless":
		var mode = mode_at(h,h.mouse)
		if mode != current:
			if not icons.has(mode): icons[mode] = icon(mode)
			Input.set_custom_mouse_cursor(icons[mode],Input.CURSOR_ARROW,Vector2(19,19) if mode == Mode.AIM else TIP)
			current = mode
	if h.m.profile.reduced_motion:
		ripples.clear()
		return
	var now = Time.get_ticks_msec()
	while not ripples.is_empty() and now - ripples[0][1] >= 300:
		ripples.pop_front()
	for fx in ripples:
		var p = fx[0]
		if h.m.screen=="menu" and h.section=="setup" and h.m.journey.modern(h.m) and h.festival_view.stage.showing_map and h.festival_view.stage.map_area.has_point(p):
			continue
		var t = (now - fx[1]) / 300.
		var ease = 1. - (1. - t) * (1. - t)
		var cancel = fx[2]
		var radius = lerpf(21.,4.,ease) if cancel else lerpf(4.,22.,ease)
		var tint = Color(h.RED if cancel else (h.BLUE if fx[3] else h.GOLD), 1. - t)
		if fx[3]:
			h.draw_arc(p,radius,0.,TAU,32,tint,2.,true)
		for i in 4:
			var dir = Vector2.from_angle(i*PI*.5 + (.785 if cancel else .0))
			var point = p + dir * (radius + (3. if fx[3] else 9.))
			h.diamond(point,lerpf(3.5,1.25,t),tint)
