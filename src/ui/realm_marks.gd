extends RefCounted
## Draw tactical marks in projected screen space, independently of ambient effects.
const Event = preload("res://src/core/realm_event.gd")
const GLYPH = ["草","冰","火","魂","旗","轨","鼓","镜"]
const INK = Color("0b192a")


static func draw(h):
	var g = h.m.g
	var theme = g.terrain
	if theme == Event.GROVE or g.winner >= 0:
		return
	var ink = Color(Event.COLORS[theme])
	for preview in [false,true]:
		var tiles = g.realm.forecast if preview else g.realm.cells
		for z in tiles:
			var p = h.m.board_c[z]
			var occupant = g.units.get(z)
			var spent = false
			if not preview:
				match theme:
					Event.SOUL, Event.DRUM: spent = z in g.realm.used
					Event.FLAG, Event.RAIL: spent = occupant != null and occupant.id in g.realm.used
					Event.MIRROR: spent = g.side in g.realm.used
			var dye = Color("a4b5be") if spent else ink
			var radius = clampf(p.distance_to(h.m.board_c[z+1])*.35,17.,39.)
			var phase = h.m.tick if h.m.animals else 0.
			var pulse = .5+.5*sin(phase*3.7)
			h.draw_circle(p,radius,Color(dye,.09 if preview else .16+.07*pulse))
			for i in 8:
				var angle = i*TAU/8.
				var extent = .42 if preview else .74
				h.draw_arc(p,radius,angle,angle+extent,8,Color(INK,.8),5,true)
				h.draw_arc(p,radius,angle,angle+extent,8,Color(dye,.87),2.4,true)
			var icon = p
			if occupant:
				icon += Vector2((radius+6.)*(1 if occupant.s==0 else -1),-10)
			elif z in g.traps:
				icon.y += 32
			var glyph = GLYPH[theme]
			if theme==Event.RAIL:
				glyph = "→" if g.realm.exit_at(theme,z)>z else "←"
			if spent:
				glyph = "尽"
			var width = 52 if preview else 32
			var r = Rect2(icon-Vector2(width*.5,15),Vector2(width,30))
			h.draw_rect(r,Color(INK,.94))
			h.draw_rect(r,dye,false,1.6)
			h.mid(("预" if preview else "")+glyph,r.position.x,icon.y+6,width,17,dye,true)


static func caption(h):
	var g = h.m.g
	if g.terrain == Event.GROVE or g.winner>=0 or (g.realm.forecast.is_empty() and g.realm.cells.is_empty()):
		return
	var title = Event.TITLES[g.terrain]
	var tint = Color(Event.COLORS[g.terrain])
	var status = "下轮" if g.realm.cells.is_empty() else "生效"
	if not g.realm.forecast.is_empty() and not g.realm.cells.is_empty():
		status = "下轮换位"
	var frame = Rect2(585,71,430,31)
	h.draw_rect(frame,Color(INK,.87))
	h.draw_line(frame.position,frame.position+Vector2(0,31),tint,4)
	h.mid("%s · %s    %s" % [title,status,Event.NOTES[g.terrain]],585,93,430,17,tint)
