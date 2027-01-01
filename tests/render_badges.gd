extends SceneTree
## Offline 4x bake of our existing vector drawing paths. Run with Godot -s
## tests/render_badges.gd, then import the resulting transparent texture.
class Sheet extends "res://src/ui/hud.gd":
	const Resources = preload("res://src/ui/resource_art.gd")
	const Status = preload("res://src/ui/status_fx.gd")

	func _ready():
		add_child(gallery_filter)
		add_child(deck_filter)
		add_child(library.search)
		for filter in get_children(): filter.hide()

	func _draw():
		for index in 24:
			var p=Vector2(96+192*(index%6),96+192*int(index/6))
			transform_card(p,0.,Vector2.ONE*4.)
			if index<10:
				var kind=["heart","shield","buff","action","step","fire","heal","atk","range","range"][index]
				paint_medallion(kind,10 if index==9 else 1,Vector2.ZERO,16.,{},Color.TRANSPARENT,FULL_HEALTH)
			elif index<16:
				var n=(index-10)%3
				paint_medallion("shield" if n==2 else "heart",1,Vector2.ZERO,16.,{},BLUE if index<13 else RED,WOUNDED if n==1 else FULL_HEALTH)
			elif index<18:
				Status.paint_guard(self,Vector2.ZERO,8.,Status.BLUE if index==16 else Status.GOLD,index==16,1.)
			elif index<20:
				Resources.crystal(self,Vector2.ZERO,16.,float(index%2),false)
			elif index<22:
				Resources.action_diamond(self,Vector2.ZERO,float(index%2))
			else:
				draw_circle(Vector2.ZERO,4.,INK)
				draw_circle(Vector2.ZERO,3.,GOLD if index%2 else INK2)
		# The crown remains independent of the heart's hit and heal transforms.
		transform_card(CROWN_ART.get_center(),0.,Vector2.ONE*4.)
		var outline = PackedVector2Array()
		for v in [Vector2(-.69,-.21),Vector2(-.27,.06),Vector2(0,-.42),Vector2(.27,.06),
				Vector2(.69,-.21),Vector2(.49,.42),Vector2(-.49,.42)]:
			outline.append(v*16.)
		draw_polyline(outline+PackedVector2Array([outline[0]]),INK,3.6,true)
		draw_colored_polygon(outline,GOLD)
		draw_line(Vector2(-.39,.27)*16.,Vector2(.39,.27)*16.,CREAM,1.6,true)
		transform_card()


func _initialize():
	call_deferred("bake")


func bake():
	var vp=SubViewport.new()
	vp.size=Vector2i(1152,Sheet.CROWN_ART.end.y)
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	root.add_child(vp)
	vp.add_child(Sheet.new())
	await RenderingServer.frame_post_draw
	var texture=vp.get_texture().get_image()
	# Updating combat glyphs should not rebake every other sprite with
	# the current GPU's antialiasing and colour rounding.
	if "combat-only" in OS.get_cmdline_user_args():
		var sheet=Image.load_from_file(ProjectSettings.globalize_path("res://assets/board_badges.png"))
		for slot in [Sheet.GLYPHS.atk,20,21]:
			var origin=Vector2i(slot%6,int(slot/6))*192
			sheet.blit_rect(texture,Rect2i(origin,Vector2i(192,192)),origin)
		texture=sheet
	var err=texture.save_png("res://assets/board_badges.png")
	print("REALM_GRAPHICS_OK bake ",err)
	quit(err)
