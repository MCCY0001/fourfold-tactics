extends "res://tools/figures/study.gd"
## Extra fixed views. Run at 1600x900, 30 fps using the same revision on both sides.
func wardrobe(r):
	var view = SubViewport.new()
	view.size = Vector2i(1800,1800)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_3d = Viewport.MSAA_4X
	root.add_child(view)
	var camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 6.
	camera.position.z = 6.
	view.add_child(camera)
	for slot in 6:
		var column = 0
		for item in room.Models.Sculpt.Wardrobe.items(r,slot).values():
			var mesh = room.Models.Sculpt.new()
			mesh.tile(r,slot,item)
			mesh.position += Vector3(column-2.5,2.5-slot,0)
			view.add_child(mesh)
			column += 1
	await process_frame
	await RenderingServer.frame_post_draw
	var image = view.get_texture().get_image()
	require(image.save_png(directory.path_join("H%d-items.png"%r))==OK,r)
	view.free()


func press(id):
	m.hud.buttons = {id: Rect2(0,0,10,10)}
	var event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = Vector2(2,2)
	m._input(event)


# Like tests/readability.gd, use a veteran and an adjacent or ranged target.
# Two seconds per subject. Only the real command owns release and impact.
func field_reel():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.quiet = false
	m.haste = false
	m.animals = true
	g = m.g
	m.executed.connect(func(cmd): commands.append(cmd))
	var count = 0
	for key in Cards.ARMY + Cards.BUILDINGS + [88]:
		prepare(0,4,1)
		var k = 4 if key == 88 else key
		var actor = recruit(k,0,40)
		if key == 88:
			actor.phantom = true
			actor.hp = 2
		actor.ap = 3
		var target = 40 + mini(2,maxi(1,g.C[k].r))
		if g.C[k].atk:
			recruit(4,1,target)
		m.sync()
		print("TAKE ",key," ",count * 2)
		await frames(10)
		if g.C[k].atk:
			issue("hit",40,target)
			m.clear_focus()
		await frames(50)
		require(m.wait <= 0.,["unfinished",key,m.wait])
		count += 1
	await m.finish()
	print("FIELD_REEL ",count," ERRORS ",errors)
	quit(1 if errors else 0)


# Two matched film takes in real seconds. The command reel above remains the
# source for combat, sound and impact. This silent plate isolates the joints.
func detail_reel(label):
	var title = Label.new()
	title.add_theme_font_size_override("font_size",26)
	title.position = Vector2(440,36)
	root.add_child(title)
	var cards = [96,158,155,157,134,146,160,153,73,76,163,135,137,138,140,143,47,107,109,115,120,133,94,98,125,149,82,97,161,165,167,168]
	for k in cards:
		title.text = "%s     %03d    %s" % [label,k,Cards.CARDS[k].n]
		for yaw in [.22,1.04]:
			select(str(k),2)
			var wide = k in [82,97,135,138,143,161,163,165,167,168]
			frame(yaw,3.12 if wide else 2.39,Vector3(.16,.66,0))
			require(room.film.len<=41./30.,[k,room.film.len])
			for j in 45:
				room.at = clampf((j-3)/30./room.film.len,0.,1.)
				room.sample()
				await process_frame
	room.free()
	title.free()
	print("DETAIL_REEL ",cards.size()," ERRORS ",errors)
	quit(1 if errors else 0)


func run():
	if "reel" in OS.get_cmdline_user_args():
		await field_reel()
		return
	directory = OS.get_cmdline_user_args()[0]
	room = Review.new()
	root.add_child(room)
	room.set_process(false)
	room.panel.hide()
	if "detail_reel" in OS.get_cmdline_user_args():
		await detail_reel(OS.get_cmdline_user_args()[-1])
		return
	if "army" in OS.get_cmdline_user_args():
		for id in Cards.ARMY:
			await study_troop(str(id),790)
		room.free()
		print("ARMY_STUDY ",saves," ERRORS ",errors)
		quit(1 if errors else 0)
		return
	for r in 8:
		await wardrobe(r)
		select("H%d"%r)
		for n in 6:
			room.suit = [n,(n+4)%6,(n+1)%6,(n+2)%6,(n+3)%6,(n+5)%6]
			room.rebuild()
			room.at = .03125
			room.sample()
			frame(-2.57,1.87)
			await still("H%d-fit%d"%[r,n],1080)
	for key in ["5","6","7","50","55","58","82","114","135","148","H3","H4","H6","H7","H2"]:
		await study_troop(key,1320)
	await generated_and_hall()


func study_troop(key, pixels):
	select(key)
	if not key.begins_with("H"):
		source(key)
		for view in [["front",0.],["quarter",.61],["side",PI/2],["back",PI]]:
			frame(view[1],2.,Vector3(0,.64,0))
			await still(key+"-"+view[0],mini(1100,pixels))
	select(key,2)
	for j in [0,1,2,3,4,5,6,7,8]:
		room.at = room.film.release/room.film.len * [0.,.18,.25,.32,.48,.72,.999,1.055,1.25][j]
		room.sample()
		# Leave room for the lunge, pole tips and the downstroke of both wings.
		var reach = 3.14 if "army" in OS.get_cmdline_user_args() else 2.12
		frame(-.65 if key in ["H2","148","55","58","5","114"] else .48,reach,Vector3(.15,.69,0))
		await still(key+"-action"+str(j),pixels)


func generated_and_hall():
	room.actor = 8+Cards.ARMY.size()
	room.mode = 0
	room.rebuild()
	frame(.61,1.63)
	await still("phantom",1000)
	room.body.hide()
	var crystal = preload("res://src/ui/deployment.gd").new().miniature({"model":room.artist},169)
	room.stage.add_child(crystal)
	room.stage.rotation.y = -.32
	room.camera.size = 2.4
	room.camera.position.y = .55 + room.camera.basis.z.y * 5.
	await still("169",1000)
	room.free()
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.profile.volatile_mode = true
	m.quiet = true
	press("heroes")
	for r in 8:
		press("race"+str(r))
		await process_frame
		require(m.hud.section=="heroes",r)
		await still("hall%d"%r)
	await m.finish()
	print("EXTRA_OK ",saves," ERRORS ",errors)
	quit(1 if errors else 0)
