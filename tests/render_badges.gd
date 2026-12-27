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
				Resources.crystal(self,Vector2.ZERO,11.,float(index%2),false)
			elif index<22:
				Resources.feather(self,Vector2.ZERO,float(index%2))
			else:
				draw_circle(Vector2.ZERO,4.,INK)
				draw_circle(Vector2.ZERO,3.,GOLD if index%2 else INK2)
		transform_card()


func _initialize():
	call_deferred("bake")


func bake():
	var vp=SubViewport.new()
	vp.size=Vector2i(1152,768)
	vp.transparent_bg=true
	vp.render_target_update_mode=SubViewport.UPDATE_ONCE
	root.add_child(vp)
	vp.add_child(Sheet.new())
	await RenderingServer.frame_post_draw
	var texture=vp.get_texture().get_image()
	var err=texture.save_png("res://assets/board_badges.png")
	print("REALM_GRAPHICS_OK bake ",err)
	quit(err)
