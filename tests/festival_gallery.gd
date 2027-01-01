extends SceneTree
## GPU inspection sheet. Exercise each atlas rectangle, relief and material.
const Show=preload("res://src/ui/festival_showcase.gd")

func _initialize():
	call_deferred("run")

func run():
	var gallery=Show.new()
	var ids=Show.F.RELICS.keys()+Show.F.BLESSINGS.keys()+Show.F.CURSES.keys()
	if Show.Gilt.IDS.size()!=Show.F.BLESSINGS.size() or not Show.F.BLESSINGS.has_all(Show.Gilt.IDS):
		printerr("Blessing artwork and catalog disagree")
		quit(1)
		return
	var seen={}
	for id in ids+["_medal","_book","_champion","_chest","_empty","_scroll","_compass"]:
		var rect=Show.Icons.Art.regions.get(id,Rect2())
		if seen.has(rect) or not rect.has_area() or not Rect2(Vector2.ZERO,Show.Icons.Art.ART.get_size()).encloses(rect):
			printerr("Duplicate or missing sprite ",id)
			quit(1)
			return
		seen[rect]=id
		if Show.Icons.Art.picture(id).get_used_rect().get_area()<1100:
			printerr("Empty sprite ",id)
			quit(1)
			return
	var height=110*ceili(ids.size()/15.)
	var panel=Control.new()
	root.add_child(panel)
	gallery.prepare(panel,Vector2i(1650,height))
	for i in ids.size():
		var id=ids[i]
		var mesh=gallery.model(id)
		var size=mesh.get_aabb().size
		if mesh.get_surface_count()!=1 or size.z<.1 or mesh.surface_get_array_index_len(0)<1200:
			printerr("Invalid relief ",id)
			quit(1)
			return
		var x=110*(i%15)-770
		var y=height/2-55-110*(i/15)
		var obj=gallery.place(gallery.holder,mesh,Vector3(x,y,0))
		obj.rotation=Vector3(-.11,.33,0)
		obj.scale=Vector3.ONE*50
		if i%15==14:await process_frame
	gallery.view.render_target_update_mode=SubViewport.UPDATE_ONCE
	await process_frame
	await RenderingServer.frame_post_draw
	var sheet=gallery.view.get_texture().get_image()
	if sheet==null or sheet.is_empty() or gallery.models.size()>9:
		quit(1)
		return
	for i in ids.size():
		var region=sheet.get_region(Rect2i(110*(i%15),110*(i/15),110,110))
		if region.get_used_rect().get_area()<1100:
			printerr("Empty exhibit ",ids[i])
			quit(1)
			return
	if "--shots" in OS.get_cmdline_user_args():sheet.save_png("res://build/festival_gallery.png")
	panel.free()
	print("FESTIVAL_GALLERY_OK ",ids.size())
	quit()
