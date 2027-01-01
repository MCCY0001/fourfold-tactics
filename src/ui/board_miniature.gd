extends Node2D
## The setup board has its own small render target. Downsample the beveled
## tiles together so the thin gold rails stay continuous as the board turns.
const SIZE = Vector2i(150,96)
const FOCAL = 455.
const RISE = .595
const BLUE = [Color("efffff"),Color("64f5ff"),Color("239eff"),Color("2357ca"),Color("0c3287")]
const RED = [Color("ffead1"),Color("ff634d"),Color("ee291e"),Color("a00d2a"),Color("690a27")]
var rotation_basis: Basis
var dimensions: Vector2i
var half: Vector2
var pitch: float
var posts = []
var started: float
var last_angle = INF
var shadow: Texture2D
var surface: SubViewport

static func target(factor):
	var view = SubViewport.new()
	view.size = SIZE * factor
	view.disable_3d = true
	view.gui_disable_input = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return view

func mount(h):
	# GLES3 has no 2D MSAA. Two linear half-size passes average all
	# sixteen samples per output pixel without reading the GPU back.
	var view = target(4)
	surface = target(2)
	surface.add_child(view)
	var resolve = Sprite2D.new()
	resolve.centered = false
	resolve.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	resolve.texture = view.get_texture()
	resolve.scale = Vector2.ONE * .5
	surface.add_child(resolve)
	scale = Vector2.ONE * 4
	shadow = h.shadow_map
	started = h.m.tick
	view.add_child(self)
	h.add_child(surface)

func paint(h, layout, flags, origin):
	var angle = 0. if h.m.profile.reduced_motion else deg_to_rad(18.) * sin((h.m.tick-started)*TAU/8.)
	if dimensions != layout or flags != (not posts.is_empty()) or angle != last_angle:
		dimensions = layout
		posts = h.g.Objective.POST if flags else []
		last_angle = angle
		# Positive depth approaches the viewer, so the near rail must
		# project below the far rail. Height points up on screen.
		rotation_basis = Basis(Vector3.RIGHT,asin(RISE)) * Basis(Vector3.UP,-angle)
		pitch = 15.2 if dimensions.y == 5 else (13. if dimensions.y == 7 else 10.3)
		half = Vector2(dimensions)*pitch*.5
		queue_redraw()
		get_viewport().render_target_update_mode = SubViewport.UPDATE_ONCE
		surface.render_target_update_mode = SubViewport.UPDATE_ONCE
	h.draw_texture_rect(surface.get_texture(),Rect2(origin,SIZE),false)

func project(x,z,height):
	var v = rotation_basis * Vector3(x,height,z)
	return Vector2(74,41.5) + Vector2(v.x,-v.y) * (FOCAL / (FOCAL-v.z))

func bevel(x,z,a,b,cut,height):
	var left = x-a
	var right = x+a
	var back = z-b
	var front = z+b
	return PackedVector2Array([
		project(left+cut,back,height), project(right-cut,back,height),
		project(right,back+cut,height), project(right,front-cut,height),
		project(right-cut,front,height), project(left+cut,front,height),
		project(left,front-cut,height), project(left,back+cut,height)
	])

func rim(extra,height):
	return bevel(0,0,half.x+extra,half.y+extra,extra+1.,height)

func layer(extra,low,high,top,front,side):
	var lower = rim(extra,low)
	var upper = rim(extra,high)
	for i in 8:
		var j = (i+1)%8
		if (upper[j]-upper[i]).cross(lower[i]-upper[i]) >= 0:continue
		var color = front if i == 4 else (Color("ce9347") if i in [3,5] else side)
		draw_colored_polygon(PackedVector2Array([upper[i],upper[j],lower[j],lower[i]]),color)
	draw_colored_polygon(upper,top)

func ring(x,radius,height):
	var points = PackedVector2Array()
	for i in 8:
		var d = Vector2.from_angle(i*TAU/8.) * radius
		points.append(project(x+d.x,d.y,height))
	return points

func crystal(x,ink):
	var r = pitch*.39
	draw_colored_polygon(ring(x,r*1.17,1.),Color("172038"))
	draw_colored_polygon(ring(x,r*1.05,2.),Color("ffdd82"))
	draw_colored_polygon(ring(x,r*.8,2.3),Color("262442"))
	var points = ring(x,r*.86,r*1.55)
	var peak = project(x,0,r*3.)
	var foot = project(x,0,2.3)
	var center = (peak+foot)*.5
	draw_texture_rect(shadow,Rect2(center-Vector2.ONE*10,Vector2.ONE*20),false,Color(ink[1],.63))
	# Facets are already triangles. Some turn edge-on during rotation and
	# have no area for the general polygon triangulator.
	for i in 4:
		draw_primitive(PackedVector2Array([points[i],points[i+1],foot]),PackedColorArray([ink[4-int(i*.6)]]),PackedVector2Array())
		draw_primitive(PackedVector2Array([points[i],points[i+1],peak]),PackedColorArray([ink[3-i]]),PackedVector2Array())

func _draw():
	if dimensions == Vector2i.ZERO:return
	var base = rim(2,-6)
	for i in range(5,0,-1):
		var outline = PackedVector2Array()
		for p in base:
			outline.append(p + Vector2.DOWN*1.5 + (p-Vector2(74,46)).normalized()*i)
		draw_colored_polygon(outline,Color("010413",.18))
	layer(3,-6,-4.5,Color("775030"),Color("9a5b29"),Color("6b391a"))
	layer(3.6,-4.5,-3.5,Color("c78940"),Color("ffdd86"),Color("d6993b"))
	layer(3.1,-3.5,-.8,Color("605032"),Color("492a1e"),Color("2f1f1d"))
	layer(4,-1,0,Color("ffdf92"),Color("b26b26"),Color("86471b"))
	draw_colored_polygon(rim(3,0),Color("9c6125"))
	draw_colored_polygon(rim(1.9,.1),Color("0c2033"))
	var r = pitch*.47
	for row in dimensions.y:
		var z = (row-dimensions.y/2)*pitch
		for col in dimensions.x:
			var x = (col-dimensions.x/2)*pitch
			var dark = (col+row)%2
			draw_colored_polygon(bevel(x,z,r,r,.8,.3),Color("6483a1") if dark else Color("b3d2d1"))
			draw_colored_polygon(bevel(x,z+.43,r-.55,r-.61,.7,.32),Color("294862") if dark else Color("60839a"))
			draw_colored_polygon(bevel(x,z-.1,r-.7,r-1.,.6,.37),Color("365775") if dark else Color("779bad"))
	crystal(-half.x+pitch*.5,BLUE)
	crystal(half.x-pitch*.5,RED)
	for cell in posts:
		var z = (cell/9-4)*pitch
		var peak = project(-3,z,15)
		draw_line(project(-3,z,0),peak,Color("673823"),2.6,true)
		draw_colored_polygon(PackedVector2Array([peak,project(7,z,13),project(6,z,7),project(-3,z,8)]),Color("ffe193"))
		draw_circle(project(1,z,11),1.5,Color("b86d27"))
