extends SceneTree
## Render every item through the same 2D drawing paths as the bag.
const Stage=preload("res://src/ui/festival_stage.gd")
const Art=Stage.Icons.Art

func _initialize():
	call_deferred("run")

func run():
	var atlas=Art.ART.get_image()
	var ids=Stage.F.RELICS.keys()+Stage.F.BLESSINGS.keys()+Stage.F.CURSES.keys()
	var treasures=Stage.F.BLESSINGS.merged(Stage.F.RELICS)
	if Stage.Gilt.IDS.size()!=treasures.size() or not treasures.has_all(Stage.Gilt.IDS):
		printerr("Treasure artwork and catalog disagree")
		quit(1)
		return
	var seen={}
	for id in ids+["_medal","_book","_champion","_chest","_empty","_scroll","_compass"]:
		var rect=Art.regions.get(id,Rect2())
		if seen.has(rect) or not rect.has_area() or not Rect2(Vector2.ZERO,Art.ART.get_size()).encloses(rect):
			printerr("Duplicate or missing sprite ",id)
			quit(1)
			return
		seen[rect]=id
		if atlas.get_region(Rect2i(rect)).get_used_rect().get_area()<1100:
			printerr("Empty sprite ",id)
			quit(1)
			return
	var height=110*ceili(ids.size()/15.)
	var view=SubViewport.new()
	view.transparent_bg=true
	view.disable_3d=true
	view.size=Vector2i(1650,height)
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	root.add_child(view)
	var panel=Control.new()
	panel.size=view.size
	view.add_child(panel)
	panel.draw.connect(func():
		for i in ids.size():
			var id=ids[i]
			var p=Vector2(110*(i%15)+55,110*(i/15)+55)
			if id in Stage.F.CURSES:Stage.Icons.Sigil.draw(panel,id,p,100)
			else:Stage.emblem(panel,id,p,100)
	)
	await process_frame
	await RenderingServer.frame_post_draw
	var sheet=view.get_texture().get_image()
	if sheet==null or sheet.is_empty():
		quit(1)
		return
	for i in ids.size():
		var region=sheet.get_region(Rect2i(110*(i%15),110*(i/15),110,110))
		if region.get_used_rect().get_area()<1100:
			printerr("Empty icon ",ids[i])
			quit(1)
			return
	if "--shots" in OS.get_cmdline_user_args():sheet.save_png("res://build/festival_gallery.png")
	view.free()
	print("FESTIVAL_GALLERY_OK ",ids.size())
	quit()
