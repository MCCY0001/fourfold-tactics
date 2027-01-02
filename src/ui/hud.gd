extends Control
const Metal = preload("res://src/ui/ornaments.gd")
const D = preload("res://data/cards.gd")
const H = preload("res://data/heroes.gd")
const PORTRAITS = preload("res://assets/heroes.png")
const CRESTS = preload("res://assets/professions.svg")
const C = D.IN_PLAY
const FONT = preload("res://assets/font.ttf")
const ATLAS = preload("res://assets/atlas.png")
const GADGETS = preload("res://assets/gadgets.png")
const MORE = preload("res://assets/more.png")
const COLORS = [Color("f1d592"), Color("ffb364"), Color("cb9aff"), Color("6ce5d5"), Color("81c9ff")]
const INK = Color("102131")
const INK2 = Color("1e404c")
const CREAM = Color("fff2cc")
const GOLD = Color("f9c969")
const EDGE = Color("c59458")
const MUTED = Color("b7ccd7")
const BLUE = Color("67dbff")
const RED = Color("ff7e72")
var m
var g
const Enchant=preload("res://src/ui/festival_enchant.gd")
var belt=preload("res://src/ui/festival_belt.gd").new()
var goal_rect = Rect2()
var mode_rect = Rect2()
var goal_stage = null
var goal_since = -1.
var battle_safe = Rect2(0,0,1600,900)
var mouse = Vector2.ZERO
var buttons = {}
# Tooltips also run in the paused encyclopedia. Give every UI caller the
# same continuous time base, independent of the frozen animation timeline.
class InterfaceRules extends "res://src/ui/card_rules.gd":
	var elapsed = 0.

	func ready(key, _battle_time):
		return super.ready(key, elapsed)


var rules = InterfaceRules.new()
var library = preload("res://src/ui/encyclopedia.gd").new()
var indicator = preload("res://src/ui/action_indicator.gd").new()
var bold = FontVariation.new()
var reading = FontVariation.new()
const ThemeKit = preload("res://src/ui/command_theme.gd")
var pressed_id = ""
var keyboard_id = ""
var pressed_at = -1.
var press_pos = Vector2(-1,-1)


func pressing(id):
	return pressed_id == id and Time.get_ticks_msec() - pressed_at < ThemeKit.PRESS * 1000.


func press_feedback(pos):
	press_pos = pos
	pressed_id = button_at(pos)
	pressed_at = Time.get_ticks_msec()



# Both GL targets draw hundreds of paths for an unchanged hand. Reuse only
# the painted regions at the original logical resolution. Hit tests,
# cues, health changes, deal flights and the actual board stay on the live HUD.
const PANELS = {
	"header": Rect2(536, 0, 584, 92),
	"deck": Rect2(220, 688, 152, 196),
	"hand": Rect2(308, 690, 984, 210),
	"meter": Rect2(384, 580, 832, 166),
	"skill": Rect2(320, 584, 144, 144),
	"next": Rect2(1256, 736, 340, 148),
	"log": Rect2(8, 0, 360, 596),
	"guide": Rect2(1232, 140, 360, 250)
}
var pointer = preload("res://src/ui/game_pointer.gd").new()
var hand_cards = []
var hand_lifts = PackedFloat32Array()
var hand_tick = 0.
var panels = {}
var paint_key = []
var paint_slot = ""
var hover_layer


func _exit_tree():
	pointer.reset()


func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and pointer:
		pointer.held = false
	if what == NOTIFICATION_APPLICATION_RESUMED:
		for brush in panels.values():
			brush.paint_key = []


func mobile_panels(enable):
	for brush in panels.values():
		brush.paint_key = []
		brush.get_viewport().queue_free()
	panels.clear()
	if not enable:
		return
	for slot in PANELS:
		var area = PANELS[slot]
		var view = SubViewport.new()
		view.size = Vector2i(area.size)
		view.transparent_bg = true
		view.disable_3d = true
		view.gui_disable_input = true
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var brush = load("res://src/ui/hud.gd").new()
		brush.position = -area.position
		brush.m = m
		brush.paint_slot = slot
		brush.mouse_filter = MOUSE_FILTER_IGNORE
		brush.size = Vector2(1600, 900)
		view.add_child(brush)
		add_child(view)
		panels[slot] = brush


func panel_copy(slot, key):
	var brush = panels[slot]
	var view = brush.get_viewport()
	if key != brush.paint_key:
		brush.g = g
		brush.mouse = mouse
		brush.battle_safe = battle_safe
		brush.paint_key = key
		brush.queue_redraw()
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
	draw_texture_rect(view.get_texture(), PANELS[slot], false)


func paint_panel():
	if paint_key.is_empty():
		return
	match paint_slot:
		"unit_hover":
			paint_preview(paint_key[0],paint_key[1],true)
		"unit_effects":
			paint_hover_effects.callv(paint_key)
		"festival_card":
			var face=Rect2(0,0,324,432)
			full_card(paint_key[0],face,false,1.,true)
			if paint_key.size()>2 and paint_key[2]>=0:Enchant.face_tag(self,face,{"k":paint_key[0],"rite":paint_key[2],"mod":0})
			else:Enchant.stamp(self,face,paint_key[1])
		"header":
			battle_header()
		"log":
			m.history.paint(self, paint_key[1])
		"guide":
			m.guide.paint_hint(self, paint_key[0], paint_key[1], paint_key[2], 1.)
		"skill":
			skill_face.callv(paint_key)
		"deck":
			m.feedback.inventory(self)
		"hand":
			hand()
		"meter":
			draw_set_transform(Energy.METER * (1. - Energy.SCALE), 0., Vector2.ONE * Energy.SCALE)
			for side in [-1, 1]:
				Energy.socket(self, side)
			draw_set_transform(Energy.CENTER * (1. - Energy.SCALE), 0., Vector2.ONE * Energy.SCALE)
			m.feedback.art.globe(self)
			draw_set_transform(Vector2.ZERO)
			if paint_key.size() == 2:
				meter_values.callv(paint_key[1])
		"next":
			Metal.action_button(self, NEXT_RECT, paint_key[0], paint_key[1], paint_key[2], false)


func changing_life(hero):
	if hero.id in vitals or hero.hp * 4 <= g.maxhp(hero):
		return true
	for burst in bursts:
		if burst.unit.id == hero.id:
			return true
	return false


# Animate only the face. Keep the original slots stable for aim and drag.
func update_hand_lifts(over):
	var cards = m.g.players[0].hand
	if cards != hand_cards:
		hand_cards = cards.duplicate()
		hand_lifts.resize(cards.size())
		hand_lifts.fill(0.)
		hand_tick = m.tick
	var step = clampf(m.tick - hand_tick, 0., .06) / .18
	hand_tick = m.tick
	var live = 0
	for i in cards.size():
		var target = 1. if i == m.chosen else (.625 if i == over else 0.)
		if m.g.side != 0 or m.dragging:
			target = 0.
		if m.profile.reduced_motion or (m.dragging and i == m.chosen):
			hand_lifts[i] = target
		else:
			hand_lifts[i] = move_toward(hand_lifts[i], target, step)
		if target > 0. or hand_lifts[i] > 0.:
			live |= 1 << i
	return live


func panel_strip():
	var foe = g.heroes[1]
	if panels.is_empty() or changing_life(foe):
		battle_header()
	else:
		buttons["battle_settings"] = m.feedback.OPTIONS
		panel_copy(
			"header",
			[
				foe.race,
				foe.get("unseen", false),
				visible_life(foe),
				g.maxhp(foe),
				g.action_label(),
				g.side,
				m.feedback.OPTIONS.has_point(mouse),
				m.animals
			]
		)
	var live = update_hand_lifts(-1 if m.handheld else card_at(mouse))
	if panels.is_empty() or m.tick < m.feedback.started + m.feedback.deal_time():
		m.feedback.inventory(self)
		hand()
	else:
		var p = g.players[0]
		panel_copy("deck", [p.pile.size()])
		# Exclude the raised cards from the resting row. Their glints and
		# selection feedback stay live without repainting the other cards.
		panel_copy("hand", [
			p.hand.duplicate(), p.energy, g.side, m.chosen, m.dragging, live,
			m.animals, turn_hints.playable.duplicate(), not g.steps.is_empty(), m.anchor,
			p.tags.duplicate() if p.has("tags") else [], battle_safe
		])
		if live:
			hand(live)


func filling(id, value, capacity):
	if id in m.feedback.changes:
		for i in capacity:
			if m.feedback.brightness(id, i, value, m.tick) != float(i < value):
				return true
	return false


func meter_values(energy, capacity, ap, actions, id):
	var radius = Energy.meter_radius(capacity, actions)
	draw_set_transform(Energy.METER * (1. - Energy.SCALE), 0., Vector2.ONE * Energy.SCALE)
	Energy.meter(self, 0, energy, capacity, radius)
	Energy.meter(self, id, ap, actions, radius)
	draw_set_transform(Vector2.ZERO)


func panel_meter(actor):
	var hero = g.heroes[0]
	var preview = m.chosen >= 0 or m.casting != "" or (not m.handheld and card_at(mouse) >= 0)
	if panels.is_empty() or preview or changing_life(hero):
		m.feedback.resources(self, actor)
		return
	# Reuse the socket while the individual segments animate. Once settled,
	# include the numbers and gems in the same texture.
	var p = m.g.players[0]
	var actions = m.g.action_cap(actor)
	var base = [visible_life(hero), g.maxhp(hero), m.animals]
	var values = [p.energy, p.cap, actor.ap, actions, actor.id]
	if filling(0, p.energy, p.cap) or filling(actor.id, actor.ap, actions):
		panel_copy("meter", [base])
		meter_values.callv(values)
	else:
		panel_copy("meter", [base, values])


const NEXT_RECT = Rect2(1280, 766, 292, 88)


func _ready():
	g = m.g
	prepare_art()
	reading.base_font = FONT
	reading.variation_opentype = {2003265652: 480}
	reading.variation_embolden = .018
	bold.base_font = FONT
	bold.variation_embolden = 0.05
	bold.variation_opentype = {2003265652: 600}
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	if paint_slot != "":
		# No lobby widgets, focus or input inside the offscreen rectangles.
		for unused in [gallery_filter, deck_filter, library.search]:
			unused.free()
		if paint_slot=="unit_hover":
			add_hover_layer("unit_effects")
		return
	for bar in [gallery_filter, deck_filter]:
		add_child(bar)
		bar.setup(bold)
	gallery_filter.position = Vector2(55,115)
	gallery_filter.size = Vector2(405,74)
	gallery_filter.placeholder_text = "牌名、类别或效果"
	gallery_filter.add_theme_font_size_override("font_size",25)
	library.setup(self)
	gallery_filter.changed.connect(reset_gallery)
	deck_filter.changed.connect(func(): editor_start = 0)
	add_hover_layer("unit_hover")


# The card opens from the piece. Its child opens from the card's outer edge
# only once the card has reached full size, without moving either panel.
func add_hover_layer(slot):
	hover_layer=load("res://src/ui/hud.gd").new()
	hover_layer.paint_slot=slot
	hover_layer.m=m
	hover_layer.gear=gear
	hover_layer.size=Vector2(1600,900)
	hover_layer.mouse_filter=MOUSE_FILTER_IGNORE
	hover_layer.hide()
	add_child(hover_layer)


func reveal_hover(key,elapsed):
	if elapsed<0. and not m.profile.reduced_motion:return
	hover_layer.g=g
	hover_layer.preview_since=preview_since
	hover_layer.paint_key=key
	var t=1. if m.profile.reduced_motion else clampf(elapsed/HOVER_REVEAL,0.,1.)
	hover_layer.self_modulate.a=smoothstep(0.,.84,t)
	hover_layer.scale=Vector2.ONE*lerpf(.32,1.,1.-pow(1.-t,3.))
	hover_layer.queue_redraw()


func reset_gallery():
	rules.ready([], m.tick)
	library.atlas.scrolls[library.CARDS] = 0.
	m.entry = -1


func active_filter():
	if m.story_view.panel != "":
		return null
	if m.book:
		if artwork >= 0 or library.reader.card >= 0 or library.detail >= 0:
			return null
		if library.page == library.TERMS:
			return library.search
		return gallery_filter if library.page == library.CARDS else null
	if m.screen == "menu" and section_is_editor():
		return deck_filter
	return null


func section_is_editor():
	return false


func inspecting_slot():
	return m.touch.is_holding() if m.handheld or m.touch.active >= 0 else true


func button_at(pos):
	var ids = buttons.keys()
	ids.reverse()
	for key in ids:
		if buttons[key].has_point(pos):
			return key
	return ""


func deck_rect(i):
	return Rect2(166 + i * 322, 234, 300, 426)


# Convert only the part of a cutout inside the stretched viewport.
func safe_canvas():
	var canvas = Rect2(0,0,1600,900)
	if not m.handheld or not (OS.has_feature("android") or OS.has_feature("ios")):
		return canvas
	var screen = Rect2(DisplayServer.get_display_safe_area())
	var usable = canvas.intersection(get_viewport().get_screen_transform().affine_inverse() * screen)
	return usable if usable.has_area() else canvas


func end_button():
	var r = NEXT_RECT
	if m.handheld:
		r.position.x = minf(r.position.x, battle_safe.end.x-r.size.x-12.)
		r.position.y = minf(r.position.y, battle_safe.end.y-r.size.y-10.)
	return r


func card_rect(i):
	var n = g.players[0].hand.size()
	var span = minf(944., 2.*(end_button().position.x-810.)) if m.handheld else 900.
	var w = minf(120., span / maxi(n, 1) - 8.)
	var height = clampf(battle_safe.end.y-730.,124.,158.) if m.handheld else 160.
	return Rect2(800 + (i - 0.5 * n) * (w + 8.) + 4., 728., w, height)


func card_at(pos):
	if m.screen != "battle":
		return -1
	for i in m.g.players[0].hand.size():
		if card_rect(i).has_point(pos):
			return i
	return -1


func txt(s, x, y, size = 21, col = CREAM, width = -1, center = false, heavy = false):
	var font = bold
	var a = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(font, Vector2(x, y), str(s), a, width, size, col)


func mid(s, x, y, w, size = 21, col = CREAM, heavy = false):
	txt(s, x, y, size, col, w, true, heavy)


func box(r, col, rim = EDGE):
	if fabric:
		if col == INK:
			col = Color("191f2b")
		elif col == INK2:
			col = Color("25434b")
		elif col == Color("101c30fa") or col == Color("09182cdb"):
			col = Color("18222cfa")
	Metal.frame(self, r, col, rim)


func art(k, r, fade = 1.0):
	if k == D.CRYSTAL:
		m.opening_hand.crystal_face(self,r,fade)
		return
	if k in D.LIST:
		source_art(k, r, fade)
		return
	var sheet = ATLAS
	var n = 4
	if k >= H.PORTRAIT_BASE:
		sheet = PORTRAITS
		k -= H.PORTRAIT_BASE
	elif k >= 100:
		k -= 100
	elif k >= 33:
		sheet = PORTRAITS
		k -= 25
	elif k >= 17:
		sheet = MORE
		k -= 17
	elif k >= 13 and k <= 16:
		sheet = GADGETS
		k -= 13
		n = 2

	var sz = sheet.get_size() / float(n)
	var source = Rect2(Vector2(k % n, int(k / n)) * sz + Vector2(3, 3), sz - Vector2(6, 6))
	# Crop to slot aspect instead of stretching the illustrations.
	var fit = minf(source.size.x / r.size.x, source.size.y / r.size.y)
	source = Rect2(source.get_center() - r.size * fit * .5, r.size * fit)
	draw_texture_rect_region(sheet, r, source, Color(fade, fade, fade))


var turn_hints = preload("res://src/ui/turn_hints.gd").new()


func btn(id, r, label, primary = false, enabled = true, sz = 21):
	if id != "next":
		ThemeKit.button(self,id,r,label,ThemeKit.Role.NORMAL,primary,enabled,sz)
		return
	if enabled:
		buttons[id] = r
	var hot = r.has_point(mouse) and enabled
	var ready = enabled and turn_hints.drained and m.can_inspect() and m.strategy != m.Campaign.PUZZLE
	if not panels.is_empty() and not ready and r==NEXT_RECT:
		panel_copy("next",[label,hot,enabled])
	else:
		Metal.action_button(self,r,label,hot,enabled,ready)


func next_arrows(p, enabled):
	for i in [-1, 1]:
		var a = p + Vector2(i * 6, 0)
		draw_polyline(
			PackedVector2Array([a + Vector2(-4, -8), a + Vector2(4, 0), a + Vector2(-4, 8)]),
			CREAM if enabled else MUTED, 3.5, true
		)


var cinder


# Traverse only the topmost rendered layer, including its native text boxes.
# Action buttons use their real center, so keyboard and pointer cannot diverge.
func focus_key(e):
	if not (m.screen=="menu" or m.book or m.battle_settings or m.confirm or m.story_view.panel=="goal" or m.g.winner>=0):
		keyboard_id = ""
		return false
	if not e.pressed or e.echo:
		return false
	if e.keycode not in [KEY_TAB,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		keyboard_id = ""
		return false
	var line = get_viewport().gui_get_focus_owner()
	if e.keycode != KEY_TAB:
		if line is LineEdit or keyboard_id=="" or not buttons.has(keyboard_id):
			return false
		var pos = buttons[keyboard_id].get_center()
		if button_at(pos)!=keyboard_id:
			keyboard_id = ""
			return true
		keyboard_id = ""
		for down in [true,false]:
			var event = InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.position = pos
			event.pressed = down
			m._input(event)
		return true
	var ids = []
	var bar = active_filter()
	if bar!=null and bar.visible and bar.menu=="":
		ids.append(bar)
		if bar==deck_filter and m.hud.input.visible:
			ids.append(m.hud.input)
	for id in buttons:
		if button_at(buttons[id].get_center())==id:
			ids.append(id)
	if ids.is_empty():
		return true
	var index = ids.find(line) if line is LineEdit else ids.find(keyboard_id)
	if line is LineEdit:
		line.release_focus()
	if index<0:
		index = ids.size()-1 if e.shift_pressed else 0
		# A first confirmation must leave the current battle intact.
		for safe in ["stay","resume_goal"]:
			if ids.has(safe):
				index = ids.find(safe)
				break
	else:
		index = posmod(index+(-1 if e.shift_pressed else 1),ids.size())
	if ids[index] is LineEdit:
		keyboard_id = ""
		ids[index].grab_focus()
	else:
		keyboard_id = ids[index]
	queue_redraw()
	return true


var ground_targets={}
var last_targets={}

# Alpha bytes 1..8 in the targets texture are tile-space symbols. Larger
# values encode the ordinary target ring or its landing animation.
enum Glyph { POINT=1, SUMMON, RIGHT, DOWN, LEFT, UP, INVALID, TRAP }


func ground_symbol(z, tint, symbol):
	ground_targets[z]=Color(tint,symbol/255.)


func step_marker(z,origin,kind):
	if origin<0:
		ground_symbol(z,m.status_fx.VIOLET,Glyph.SUMMON)
	elif z in g.units or kind in ["维修","转甲","封灯"]:
		target_seal(z,GOLD)
	else:
		var arrow = {1:Glyph.RIGHT,9:Glyph.DOWN,-1:Glyph.LEFT,-9:Glyph.UP}.get(z-origin,Glyph.POINT)
		var tint = {"游射":m.status_fx.JADE,"鼓舞":m.status_fx.RED,"突破":Color("ffac34")}.get(kind,GOLD)
		ground_symbol(z,tint,arrow)


# Only visible previews contribute. The ground shader handles perspective,
# clipping and occlusion by units, including when the camera moves.
func target_seal(z,tint,radius=.35):
	if z<0 or z>=81:return
	# Preserve the step direction when the pointer or a preview also
	# requests a ring on the same empty square.
	if z in ground_targets:
		var symbol = roundi(ground_targets[z].a*255.)
		if symbol>=Glyph.SUMMON and symbol<=Glyph.INVALID:return
	if not ground_targets.has(z) or radius>=ground_targets[z].a:
		ground_targets[z]=Color(tint,radius)


func _draw():
	ground_targets.clear()
	if indicator.lines:indicator.lines.clear_surfaces()
	if hover_layer: hover_layer.paint_key=[]
	paint_interface()
	indicator.end_lines()
	if hover_layer: hover_layer.visible=not hover_layer.paint_key.is_empty()
	if paint_slot == "":
		if ground_targets!=last_targets:
			last_targets=ground_targets.duplicate()
			m.target_pixels.fill(Color.TRANSPARENT)
			for z in ground_targets:m.target_pixels.set_pixel(z%9,z/9,ground_targets[z])
			m.target_tex.update(m.target_pixels)
		if m.intro.departure:
			m.intro.transition(self)
		pointer.draw(self)
	if keyboard_id!="":
		if buttons.has(keyboard_id):
			ThemeKit.edge(self,buttons[keyboard_id].grow(3),ThemeKit.CREAM,16.,3.)
		else:
			keyboard_id = ""


# Read the live tracker, even when the board is drawing a fog-of-war preview.
func showing_tactic():
	return m.g.research!=null and m.g.research.notice_id()>=0 and m.choice_target<0 and not (
		m.scenic or m.dragging_view or m.intro.active or m.opening_hand.active or
		m.confirm or m.battle_settings or m.book or m.story_view.panel!="" or
		mix_open or controls_open or belt.expanded or belt.drinking or m.journey.review>=0)


func tactic_center():
	if m.g.winner>=0 or not m.feedback.overflow.is_empty():
		var edge=maxf(mode_rect.end.y,CampaignView.MODE_BADGE.end.y)
		if belt.visible_in(self):edge=maxf(edge,belt.strip.end.y)
		return Vector2(minf(1364,battle_safe.end.x-218),edge+59)
	# Use this frame's actual bars. Reserve space for the entrance slide,
	# the rim and the goal's shadow, even on the first visible frame.
	var bottom=goal_rect.end.y
	if belt.visible_in(self):bottom=maxf(bottom,belt.strip.end.y)
	return Vector2(800,maxf(116.,bottom+62.))


func draw_tactic():
	var tr=m.g.research
	var i=tr.notice_id()
	var alpha=tr.notice_alpha()
	if alpha<=0.: return
	var name=tr.T.BOOK[tr.race][i][0]
	var ink=Color(ThemeKit.GOLD,alpha)
	var mint=Color(ThemeKit.TEAL,alpha)
	var center=tactic_center()
	var animated=m.animals and not m.profile.reduced_motion
	if animated: center.y-=9.*(1.-smoothstep(0.,.27,tr.age))
	var panel=Rect2(center-Vector2(205,37),Vector2(410,74))
	Metal.cut(self,panel.grow(4),18,Color(ThemeKit.NAVY,.65*alpha))
	Metal.cut(self,panel,16,ink)
	Metal.cut(self,panel.grow(-2),14,Color(ThemeKit.NAVY,alpha))
	Metal.cut(self,panel.grow(-6),11,Color(ThemeKit.CHOSEN,.82*alpha))
	var face=Rect2(panel.position+Vector2(15,10),Vector2(54,54))
	var k=tr.T.ART[tr.race][i]
	var tint=Color(Color.WHITE,alpha)
	if k<0:
		var tile=SKILLS.get_size()/Vector2(4,2)
		draw_texture_rect_region(SKILLS,face,Rect2(Vector2(tr.race%4,tr.race/4)*tile,tile),tint)
	else:
		var crop=source_crop(k,face)
		draw_texture_rect_region(crop[0],face,crop[1],tint)
	ThemeKit.edge(self,face,ink,8.,1.5)
	var badge=face.end-Vector2(3,5)
	draw_circle(badge,14,Color(ThemeKit.NAVY,alpha),true,-1,true)
	draw_circle(badge,12,mint,true,-1,true)
	ThemeKit.tick(self,badge,8,Color(ThemeKit.NAVY,alpha))
	var x=center.x+34
	var width=bold.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,28).x
	var suffix="战术已达成！"
	var left=x-(width+10+reading.get_string_size(suffix,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x)*.5
	draw_string(bold,Vector2(left,center.y+10),name,HORIZONTAL_ALIGNMENT_LEFT,-1,28,ink)
	draw_string(reading,Vector2(left+width+10,center.y+9),suffix,HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color(ThemeKit.CREAM,alpha))
	if animated:
		for j in 8:
			var t=fposmod(tr.age*.72+j*.37,1.)
			var p=center+Vector2((-1 if j%2 else 1)*(193+22*t),27-63*t)
			jewel(p,2.+3.*sin(PI*t),Color(ink,alpha*sin(PI*t)))


func paint_interface():
	if paint_slot != "":
		paint_panel()
		return
	if cinder:
		cinder.hide()
	fabric = false
	mouse = m.touch.position if m.handheld or m.touch.active >= 0 else get_local_mouse_position()
	hovered_choice = button_at(mouse) if m.choice_target >= 0 else ""
	buttons.clear()
	goal_rect = Rect2()
	mode_rect = Rect2()
	if m.screen == "battle":battle_safe = safe_canvas()
	action_strip = Rect2()
	if m.dragging:
		mouse = m.drag_position
	if not m.handheld and mouse.distance_to(m.guide.last_pointer) >= 5.:
		m.guide.last_pointer = m.guide.CLOSED
	g = m.player_view() if m.screen=="battle" else m.g
	var filters = active_filter()
	for bar in [gallery_filter, deck_filter, library.search]:
		bar.visible = bar == filters
		if not bar.visible:
			bar.menu = ""
	if m.story_view.panel != "":
		m.story_view.draw(self)
		return
	if m.book:
		if artwork >= 0:
			playmat()
			draw_rect(Rect2(0, 0, 1600, 900), Color("080811b8"))
			var panel = Rect2(500, 28, 600, 800)
			box(panel.grow(6), INK, frame_color(artwork))
			source_art(artwork, panel, 1.)
			mid(C[artwork].n, 450, 875, 700, 22, CREAM)
		else:
			library.draw(self)
		return
	if m.screen == "menu":
		menu()
		if filters == deck_filter:
			deck_filter.overlay(self, edit_race())
	else:
		if m.intro.active:
			m.intro.draw(self)
			return
		if m.opening_hand.active:
			m.opening_hand.draw(self)
			return
		if m.result_only:
			playmat()
			result_panel()
			return
		battle()
		if m.guide.course != null and m.guide.course.current().is_empty():
			buttons.clear()
			if m.guide.course.cleared_at >= 0.: result_panel()
			return
		belt.draw(self)
		m.impact.edges(self)
		if m.choice_target >= 0:
			action_choice()
			return
		if m.can_inspect():
			var item_open = belt.drinking or belt.expanded or belt.hover_id!=""
			if not item_open:m.guide.draw(self)
			m.feedback.draw_banner(self)
			m.feedback.draw_deal(self)
			if m.pending_ai.is_empty():
				indicator.draw(self)
				if not item_open:draw_preview()
				if showing.is_empty() and not m.dragging:
					m.feedback.draw_notice(self)
		if not m.pending_ai.is_empty() and not (m.confirm or m.battle_settings or m.scenic):
			indicator.draw(self)
		elif g.winner >= 0 and m.wait > 0:
			m.feedback.draw_deal(self)
			m.feedback.draw_notice(self)
		if showing_tactic(): draw_tactic()
		var age = m.tick - m.landed
		if m.animals and age < .48:
			draw_rect(Rect2(0, 0, 1600, 900), Color(.026, .038, .067, .8 * (1. - smoothstep(0., .48, age))))
	if mix_open:
		mixer_panel()
	elif controls_open:
		control_reference()
	elif m.confirm:
		prompt()
	elif m.battle_settings:
		battle_options()
	elif m.dragging and m.chosen >= 0 and m.can_inspect():
		drag_face()


const HOVER_DELAY = .5
const HOVER_REVEAL = .21
var pinned = {}
var hovering = {}
var hover_since = 0.
var preview_since = 0.
var showing = {}
var dismissed = {}


var gear = preload("res://src/ui/weapon_badge.gd").new()


func equipped(side):
	return gear.equipped(m,g.heroes[side])


func durability(a):
	return "∞" if a.dur < 0 else "%d/%d" % [a.dur, C[a.w].dur]


func over_panel(pos):
	if goal_rect.has_point(pos) or mode_rect.has_point(pos) or end_button().has_point(pos):return true
	if belt.visible_in(self) and (belt.strip.has_point(pos) or belt.grid.has_point(pos) or (belt.drinking and belt.INFO.has_point(pos))):return true
	if action_strip.has_point(pos):
		return true
	if m.feedback.ResourceArt.contains(pos) or m.history.panel.has_point(pos):
		return true
	if (m.casting == "skill" or m.guide.showing) and m.guide.SIDE.has_point(pos):
		return true
	if m.feedback.HEADER.has_point(pos) or m.feedback.DECK_RECT.has_point(pos) or m.feedback.OPTIONS.has_point(pos):
		return true
	if m.chosen >= 0 and m.chosen < g.players[0].hand.size():
		return selection_panel(g.players[0].hand[m.chosen]).has_point(pos)
	return false


func subject_at(pos):
	g = m.player_view()
	if button_at(pos) != "":
		return {}
	if m.feedback.HEADER.has_point(pos) and pos.x < m.feedback.FOE.x + 37.:
		var hero = g.heroes[1]
		if hero.get("unseen",false): return {}
		return {"z": hero.z, "k": hero.k, "id": hero.id}
	if pos.distance_to(m.feedback.ResourceArt.CENTER) <= m.feedback.ResourceArt.LIFE_RADIUS:
		var hero = g.heroes[0]
		return {"z": hero.z, "k": hero.k, "id": hero.id}
	var i = card_at(pos)
	if i >= 0:
		return {"i": i, "k": g.players[0].hand[i]}
	if over_panel(pos):
		return {}
	var weapon = gear.subject(self,pos)
	if not weapon.is_empty(): return weapon
	var z = m.cell(pos)
	if z not in g.units and z in g.traps:
		return {"z": z, "k": g.traps[z].k}
	if z not in g.units:
		z = m.raised_unit_at(pos,z,g)
	if z in g.units:
		var u = g.units[z]
		return {"z": z, "k": u.k, "id": u.id}
	return {}


# Keep unit / hand hit-testing opaque to terrain. A public square is the
# same inspection whether there is no occupant or an unscouted ambush.
func inspect_at(pos):
	var target = subject_at(pos)
	if not target.is_empty() or button_at(pos)!="" or over_panel(pos):
		return target
	return RealmMarks.tile(g,m.cell(pos))


func dismiss_preview():
	dismissed = pinned
	pinned = {}
	hovering = {}
	showing = {}


func pin_preview(subject):
	var close = pinned == subject
	var same = showing == subject
	dismiss_preview()
	if not close:
		pinned = subject
		if same:
			showing = subject


func preview_at(pos):
	if not m.can_inspect() or m.dragging or m.pressed >= 0:
		return {}
	if m.feedback.fatigue_active(m) or (not m.feedback.overflow.is_empty() and m.tick < m.feedback.started + m.feedback.deal_time()):
		return {}
	if not pinned.is_empty():
		if pinned.has("tile") and pinned != RealmMarks.tile(m.player_view(),pinned.tile):
			dismiss_preview()
			return {}
		if pinned.has("id") and (m.g.hidden_at(pinned.z,0) or g.units.get(pinned.z, {}).get("id") != pinned.id):
			dismiss_preview()
			return {}
		return pinned
	if m.touch.active >= 0 or m.handheld:
		if m.touch.is_holding() and m.touch.subject == inspect_at(m.touch.origin):
			return m.touch.subject
		return {}
	# Keep the board clear while choosing the next part of a command.
	# Right-click and touch hold above still provide explicit inspection.
	if m.anchor >= 0 or not g.steps.is_empty():
		return {}
	# A stationary cursor must not hide feedback. Pinned cards and holds take priority.
	if m.wait > 0 and m.tick < m.feedback.started + m.feedback.deal_time():
		return {}
	if not m.feedback.banner_title(m).is_empty() and m.wait > 0:
		return {}
	var target = inspect_at(pos)
	if target == dismissed and not dismissed.is_empty():
		return {}
	dismissed = {}
	if pos.distance_to(m.guide.last_pointer) < 5. and m.guide.last_pointer != m.guide.CLOSED:
		return {}
	if target.has("tile") and (m.wait>0. or m.chosen>=0 or m.casting!="" or m.focused>=0 or not g.steps.is_empty()):
		return {}
	if target.has("i"):
		if g.side == 0 and m.feedback.progress(m.tick,target.i) < 1.:
			return {}
		if m.chosen == target.i:
			return {}
	elif target.has("z") and (m.chosen >= 0 or m.casting != "" or target.z in m.marks or target.z in m.focus_path):
		# Keep previews of consequences legible during targeting. Long press
		# and pinned inspection above still provide the complete card.
		return {}
	if target != hovering:
		hovering = target
		hover_since = m.tick
	if target.has("i") or m.tick - hover_since >= HOVER_DELAY:
		return target
	return {}


const HERO_ART = preload("res://assets/hero_cards.png")


func hero_region(race):
	var size = HERO_ART.get_size() / Vector2(4, 2)
	return Rect2(Vector2(race % 4, int(race / 4)) * size, size).grow(-3)


func hero_portrait(unit, rect):
	draw_texture_rect_region(HERO_ART, rect, hero_region(unit.race))


const UnitEffects = preload("res://src/ui/unit_effects.gd")
var prior_units = {}


func inspect_effects(u):
	var snapshot = u
	if u.id in prior_units:
		for task in m.cues:
			var e=task.event
			if (e.t in ["armour","hit","heal"] and e.id==u.id) or (e.has("strike") and e.z==u.z):
				# A push can lead to a second hit on a trap. Reconstruct the
				# interval between contacts, spending temporary plates first.
				snapshot=prior_units[u.id].duplicate()
				var amount=visible_armor(u)
				snapshot.armor=mini(snapshot.armor,amount)
				snapshot.plate=amount-snapshot.armor
				snapshot.hp=visible_life(u)
				snapshot.z=u.z
				break
	var item = null
	if u.k==12:
		item=equipped(u.s)
		snapshot=snapshot.duplicate()
		snapshot.w=item.w
		snapshot.dur=item.dur
		snapshot.blood_bolt=item.get("blood_bolt",-1)
	var states = UnitEffects.collect(g,snapshot,snapshot.armor+snapshot.plate)
	var equipment = []
	if item and item.w>=0:
		var info=C[item.w]
		equipment.append([info.n,D.mechanic(item.w).replace("**",""),"攻击 %d   射程 %d   耐久 %s"%[info.atk,info.r,durability(item)],item.w])
	return [equipment,states[0],states[1]]


# Hover and pinned inspections use the same card, current values and effect rows.
# Reserve space for the delayed glossary before it opens, so the card stays still.
const HOVER_SCALE = .72
# Leave room for the hero globes above and below, including their gold rims.
const HOVER_TOP = 94.
const HOVER_BOTTOM = 558.


func hover_top(center,height):
	# A very long status list may need the full screen. It still fits in one view.
	if height>HOVER_BOTTOM-HOVER_TOP:
		return clampf(center-height*.5,16.,884.-height)
	return clampf(center-height*.5,HOVER_TOP,HOVER_BOTTOM-height)



func hover_layout(u,panel,sections,notes):
	var p = m.board_c[u.z]
	var side_width = UnitEffects.WIDTH if sections else notes.get("width",0.)
	var side_height = UnitEffects.height(sections)
	var note_y = side_height+10. if sections else 0.
	side_height = maxf(side_height,note_y+notes.get("height",0.))
	var gap = m.tile.x*.55+9.
	var available = maxf(p.x,1600.-p.x)-gap-14.
	var scale0 = minf(.93 if m.handheld else HOVER_SCALE,850./maxf(1.,side_height))
	if m.handheld:scale0 = minf(scale0,(HOVER_BOTTOM-HOVER_TOP)/panel.size.y)
	scale0 = minf(scale0,available/(panel.size.x+side_width+14.))
	var size = panel.size*scale0
	var wing = (side_width+14.)*scale0 if side_width else 0.
	var least = INF
	var card = Rect2()
	var left = false
	for sign0 in [1.,-1.]:
		if least==0.: break
		var x = p.x+gap if sign0>0 else p.x-gap-size.x
		var outer = x-wing if sign0<0 else x+size.x+wing
		if outer<12. or outer>1588.: continue
		for dy in [0.,-m.tile.y,m.tile.y]:
			var y = hover_top(p.y-size.y*.1+dy,size.y)
			var rect = Rect2(Vector2(x,y).round(),size)
			var cost = rect.intersection(m.history.panel).get_area() + absf(dy)
			for other in g.units.values():
				if other.id == u.id: continue
				var occupied = Rect2(m.board_c[other.z]-m.tile*Vector2(.42,.95),m.tile*Vector2(.84,1.33))
				cost += rect.intersection(occupied).get_area()
			if cost < least:
				least = cost
				card = rect
				left = sign0<0
			if least==0.: break
	if not card.has_area():
		left = p.x>800.
		card = Rect2(Vector2(1588.-wing-size.x if left else 12.+wing,110.),size)
	var anchor = card.get_center()
	var x0 = card.position.x-wing if left else card.end.x+14.*scale0
	# A tall stack can extend above the board. Route it outside the globes.
	if side_height*scale0>HOVER_BOTTOM-HOVER_TOP:
		x0 = minf(x0,730.-side_width*scale0) if left else maxf(x0,870.)
	var y0 = hover_top(anchor.y,side_height*scale0)
	var origin = Vector2(x0,y0)/scale0
	return {"card":card,"scale":scale0,"origin":origin,"notes":origin+Vector2.DOWN*note_y}


# The portrait fills the hero frame. Never register the skill as a second button.
func hero_card(u,panel,tint):
	var spec = H.ALL[u.race]
	var item = equipped(u.s)
	var weapon = C[item.w if item.w>=0 else 12]
	var face = panel.grow(-3.)
	hero_portrait(u,face)
	draw_texture_rect(gradient,face,false)
	draw_rect(face.grow(1.),GOLD,false,2.)
	draw_rect(panel,tint,false,1.5)
	var bottom = face.end.y
	mid(spec.name,-180,bottom-183,362,31,INK,true)
	mid(spec.name,-181,bottom-185,362,31,CREAM,true)
	var bar = Rect2(face.position.x,bottom-165,face.size.x,101.)
	draw_rect(bar,Color("071428dc"))
	draw_line(bar.position,Vector2(bar.end.x,bar.position.y),Color(EDGE,.78),1.5)
	var icon = bar.position+Vector2(48,51)
	skill_art(u.race,icon,30.)
	var cost = icon+Vector2(25,-24)
	cost_badge(H.COST,cost,13.)
	txt(spec.skill,bar.position.x+96,bar.position.y+29,22,GOLD)
	rules.draw(self,skill_text(u),Rect2(bar.position+Vector2(96,35),Vector2(253,64)),19)
	var at = Vector2(face.position.x+37,bottom-33)
	medallion("heart",visible_life(u),at,23.,{},tint,life_color(u))
	txt("/ %d"%g.maxhp(u),at.x+28,at.y+8,21,CREAM)
	medallion("range",weapon.r,Vector2(0,at.y),21.)
	medallion("atk",visible_attack(u),Vector2(-at.x,at.y),23.)


func draw_preview():
	var target = preview_at(mouse)
	if target != showing:
		showing = target
		preview_since = m.tick
	if target.is_empty(): return
	if target.has("tile"):
		RealmMarks.inspect(self,target)
		return
	var u = g.units.get(target.z) if target.has("id") else null
	if target.has("id") and (u == null or u.id != target.id or (u.s == 1 and m.visible_cover(u))):
		dismiss_preview()
		return
	var hovering_unit = u != null and pinned.is_empty() and not m.touch.is_holding()
	if hovering_unit:
		hover_layer.prior_units=prior_units
		reveal_hover([target,u],m.tick-preview_since)
		return
	paint_preview(target,u,false)


func paint_preview(target,u,hovering_unit):
	var k=target.k
	var hero = u != null and k == 12
	var tint = (BLUE if u.s == 0 else RED) if hero else frame_color(k)
	var description = "" if hero else D.mechanic(k)
	var caption = "" if hero else D.type_line(k)
	if target.has("i") and not g.festival.is_empty() and target.i<g.players[0].tags.size():
		var item = g.players[0].tags[target.i]
		if item.has("rite") or item.get("mod",0) in [3,4]:caption=g.Festival.F.title(item)
		description=Enchant.describe(description,item)
	if u and u.has("rite"):
		caption=g.Festival.F.title(u)
		description=g.Festival.F.extra(u)
	if u and u.get("spirit",false):
		caption = "临时灵兽"
		description = "下次己方行动结束消散。"
	if u and u.phantom:
		caption = D.type_line(k,true)
		description = D.PHANTOM_RULE
	var sections = UnitEffects.layout(inspect_effects(u)) if u else []
	var statuses = not sections.is_empty()
	var terms = k in D.CARD_KEYWORDS and not (u and u.phantom)
	var center = Vector2(800, 310)
	if target.has("i"):
		if m.handheld:
			center.x = 1060. if card_rect(target.i).get_center().x<800 else 540.
		else:
			center.x = clampf(card_rect(target.i).get_center().x,230.,1370.)
	elif not statuses:
		var point = m.board_c[target.z]
		center.x = clampf(point.x + (298 if point.x < 800 else -298),244,1356)
	var zoom = 1. if m.touch.active >= 0 or not pinned.is_empty() or m.profile.reduced_motion else lerpf(.91,1.,smoothstep(0.,.105,m.tick-preview_since))
	var text_size = 21
	var face = Rect2(-138,rules.FRAME_PAD,276,368)
	var body = rules.caption_rect(description,face,49.,154. if "\n" in description else 130.,text_size)
	var height = 454. if description.is_empty() else body.end.y+25.
	var width = face.size.x+2.*rules.FRAME_PAD
	if hero:
		height = 492.
		width = 368.
	if m.handheld:
		center.y = clampf(399.,battle_safe.position.y+height*.5+10.,battle_safe.end.y-height*.5-12.)
	var panel = Rect2(-width*.5,-height*.5,width,height)
	var layout = {}
	var notes = {}
	var mobile_unit = m.handheld and u!=null and m.touch.is_holding()
	if hovering_unit or mobile_unit:
		if terms: notes = rules.note_stack(k,UnitEffects.WIDTH if statuses else 408.,19)
		layout = hover_layout(u,panel,sections,notes)
		center = layout.card.get_center()
		# Anchor to the card edge facing the piece, including at board edges.
		if hovering_unit:pivot_offset=m.board_c[u.z].clamp(layout.card.position,layout.card.end)
		zoom = layout.scale
	transform_card(center,0,Vector2.ONE*zoom)
	draw_texture_rect(shadow_map,panel.grow(35.),false,Color("030816dd"))
	if hero:
		hero_card(u,panel,tint)
	else:
		box(panel,INK,tint)
		face.position.y += panel.position.y
		body.position.y += panel.position.y
		full_card(k,face,true,1.,true,u)
		if target.has("i"):Enchant.in_hand(self,face,target.i,true)
		var y = face.end.y+38
		if u:
			ThemeKit.label(self,caption,face.position.x,y,145,19 if hovering_unit else 17,tint,true)
			ThemeKit.label(self,life_text(u),9,y,129,text_size,life_color(u),true,true)
		elif caption != "":
			mid(caption,face.position.x,y,face.size.x,18,tint)
		if not description.is_empty():
			rules.draw(self,description,body,text_size,false,true)
	transform_card()
	if mobile_unit:
		if statuses or terms:paint_hover_effects(layout,sections,k,notes)
		return
	if hovering_unit:
		if statuses or terms:
			var delay = HOVER_REVEAL if statuses else maxf(HOVER_REVEAL,rules.DELAY)
			reveal_hover([layout,sections,k,notes],m.tick-preview_since-delay)
		return
	var left = target.has("z") and m.board_c[target.z].x > center.x
	if statuses:
		var top = clampf(center.y-UnitEffects.height(sections)*.5,16.,884.-UnitEffects.height(sections))
		UnitEffects.draw(self,sections,Vector2(26. if left else 1030.,top))
	if terms and m.tick-preview_since>=rules.DELAY:
		rules.notes(self,k,Rect2(center+panel.position,panel.size),not left if statuses else left)


func paint_hover_effects(layout,sections,k,notes):
	var width = UnitEffects.WIDTH if sections else notes.width
	var height = maxf(UnitEffects.height(sections),layout.notes.y-layout.origin.y+notes.get("height",0.))
	var area = Rect2(layout.origin*layout.scale,Vector2(width,height)*layout.scale)
	if paint_slot!="":pivot_offset = layout.card.get_center().clamp(area.position,area.end)
	transform_card(Vector2.ZERO,0,Vector2.ONE*layout.scale)
	if sections: UnitEffects.draw(self,sections,layout.origin)
	if notes: rules.draw_notes(self,k,notes,layout.notes)
	transform_card()


func edit_race():
	return m.profile.hero


func menu():
	pass


func battle_header():
	var a = g.heroes[1]
	var header = m.feedback.HEADER
	var active = BLUE if g.side == 0 else RED
	Metal.plaque(self,header,false,false,true,false,true)
	var face = Rect2(588,14,44,44)
	art(H.PORTRAIT_BASE + a.race,face)
	draw_rect(face,EDGE,false,2.)
	mid(H.ALL[a.race].name,640,44,117,22,RED)
	var turn = g.action_label()
	mid(turn,840,43,178,21,active)
	# Both globes sample the same impact clock as their unit bars.
	var scale0 = .605
	draw_set_transform(m.feedback.FOE - m.feedback.ResourceArt.CENTER * scale0,0.,Vector2.ONE * scale0)
	if a.get("unseen",false):
		Metal.seal(self,m.feedback.ResourceArt.CENTER,42.,INK)
		mid("隐",m.feedback.ResourceArt.CENTER.x-36,m.feedback.ResourceArt.CENTER.y+10,72,30,CREAM)
	else:
		m.feedback.art.globe(self,1)
	transform_card()
	var options = m.feedback.OPTIONS
	buttons["battle_settings"] = options
	var hot = options.has_point(mouse)
	var p = options.get_center()
	Metal.seal(self,p,23.,INK2 if hot else INK)
	var color = BLUE if hot else CREAM
	draw_arc(p,9.,0.,TAU,32,color,4.,true)
	for i in 8:
		var d = Vector2.from_angle(i*TAU/8.)
		draw_line(p+d*10.,p+d*14.,color,4.,true)


func hover_cell(z):
	var corners = PackedVector2Array()
	for d in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
		corners.append(
			m.cam.unproject_position(
				Vector3((z % 9 - 4 + d.x * .46) * m.spacing.x, 0, (int(z / 9) - 4 + d.y * .46) * m.spacing.y)
			)
		)
	for i in 4:
		indicator.stroke(m,corners[i],corners[i+1],Color("fffbe6cc"),2.)


func ambience():
	var t = m.tick
	if not m.animals:
		return
	weather(t, g.terrain)
	if g.winner < 0:
		var v = m.tick - m.change_time
		if v < 1.65 and not g.heroes[g.side].get("unseen",false):
			var src = m.feedback.ResourceArt.CENTER if g.side == 0 else m.feedback.FOE
			var dst = m.board_c[g.heroes[g.side].z]
			for i in 8:
				var q = clampf(v * .95 - i * .037, 0, 1)
				var c = src.lerp(dst, q) - Vector2(0, 60 * sin(PI * q))
				var color = BLUE if g.side == 0 else RED
				draw_circle(c, 10 - i * .7, Color(color, .19 * sin(PI * q)))
				draw_circle(c, 4 - i * .29, Color(color, sin(PI * q)))


const FULL_HEALTH = Color("fff8e1")
const WOUNDED = Color("ff655c")


func life_color(u):
	return WOUNDED if visible_life(u)<g.maxhp(u) else FULL_HEALTH


func life_text(u):
	return "生命 %d / %d" % [visible_life(u),g.maxhp(u)]


func visible_life(u):
	for item in m.cues:
		var e = item.event
		if e.t in ["hit", "heal"] and e.id == u.id:
			return e.before
	return u.hp


const CampaignView = preload("res://src/ui/campaign_view.gd")
const RealmMarks = preload("res://src/ui/realm_marks.gd")


func grid():
	gear.begin_layout()
	m.impact.sparks(self)
	for effect in m.debris:
		var t = (m.tick - effect[2]) / effect[3]
		if t > .51:
			continue
		var pos = m.cam.unproject_position(effect[0] + effect[1] * t - Vector3.UP * 3.6 * t * t)
		draw_rect(Rect2(pos, Vector2.ONE * (5. - 6. * t)), Color(effect[4], 1. - 1.9 * t))
	if m.impact.final_at >= 0. and m.tick >= m.impact.final_at:
		# Show the fatal hit on the same clock as the start of the fall.
		var fallen = g.fallen_hero()
		if fallen.id in vitals and m.tick-vitals[fallen.id].born<.46:
			unit_badges(fallen,true)
			draw_floats()
		return
	RealmMarks.draw(self)
	CampaignView.ground(self)
	var z = -1 if m.dragging_view else m.action_cell(mouse)
	var choosing = m.choice_target >= 0
	var option = hovered_choice
	if choosing:
		z = m.choice_target
	var plus = m.enhanced or option == "pay"
	var payment = -1
	if choosing and not m.choice_payments.is_empty():
		plus = m.choice_plus
		if option == "pay":
			payment = m.choice_payments[0]
		elif option.begins_with("cost_"):
			payment = int(option.trim_prefix("cost_"))
	if not choosing and g.side == 0 and g.winner < 0 and m.wait <= 0:
		if z in m.focus_path:
			var a = m.focused
			for dst in m.focus_path[z]:
				indicator.stroke(m,m.board_c[a], m.board_c[dst], Color.WHITE, 4, 8)
				a = dst
		for n in m.marks:
			target_seal(n,Color("ff5140"))
		if m.chosen >= 0 or m.casting != "":
			for n in m.aim:
				if n in g.units and not g.hidden_at(n,0):
					target_seal(n,ThemeKit.GOLD)
				elif not m.dragging:
					ground_symbol(n,ThemeKit.GOLD,Glyph.POINT)
		if z >= 0 and (z not in g.units or g.hidden_at(z,0)):
			hover_cell(z)
	m.status_fx.draw(self)
	for trap in g.traps:
		var tr = g.traps[trap]
		var pt = m.board_c[trap]
		var badge = Rect2(pt - Vector2(19, 19), Vector2(38, 38))
		if trap in g.units:
			var side = -1 if g.units[trap].s == 0 else 1
			badge = Rect2(pt + Vector2(side * (33 if m.layout == 0 else 42) - 10, -23), Vector2(20, 20))
		var tint = BLUE if tr.s == 0 else RED
		if trap not in g.units and trap not in ground_targets:
			ground_symbol(trap,tint,Glyph.TRAP)
		if trap in g.units:
			art(tr.k, badge)
			draw_rect(badge, tint, false, 2)
	for u in g.units.values():
		unit_badges(u, false, batch_badges)
	flush_badge_numbers()
	for item in m.cues:
		var ev = item.event
		if ev.t == "hit" and ev.dead:
			unit_badges(ev.unit)
	for id in vitals:
		var v = vitals[id]
		if v.after <= 0 and v.unit.z not in g.units and (m.tick - v.born) < v.speed * .79:
			unit_badges(v.unit)
	gear.draw(self)
	RealmMarks.charges(self)
	var events = []
	if g.side == 0 and m.wait <= 0 and g.winner < 0 and (not choosing or option not in ["","cancel_choice"]):
		if m.casting == "skill" and z in m.aim:
			events = g.simulate("skill", -1, z)
		elif m.chosen >= 0 and z in m.aim:
			var key = g.players[0].hand[m.chosen]
			if key in [96,141] and not m.card_picks.is_empty():
				# The unit choice and step destination belong to different commands.
				var test = g.preview_copy()
				if test.act("card",m.chosen,m.anchor,false,m.card_picks) and test.act("step",m.card_picks[0],z):
					events = test.events
			else:
				var picks = -1 if m.anchor < 0 else (z if key in [71,75] else m.card_picks+[z])
				events = g.simulate("card",m.chosen,m.anchor if m.anchor >= 0 else z,plus,picks)
		elif z in m.marks and m.focused in g.units:
			var origin = m.attack_origin(z,plus)
			events = g.simulate("hit", m.focused, z, plus, payment, -1 if origin == m.focused else origin)
		elif z in g.steps and z in m.bonus_targets():
			events = g.simulate("step", m.bonus_origin(z), z)
	var totals = {}
	var origin = {}
	for ev in events:
		if ev.t == "walk":
			var dst = ev.path.back()
			var origin_cell = z
			for actor in g.units.values():
				if actor.id == ev.id:
					origin_cell = actor.z
			if dst != origin_cell:
				for step in ev.path:
					indicator.stroke(m,m.board_c[origin_cell], m.board_c[step], GOLD, 3, 6)
					origin_cell = step
				if z in m.marks and dst == m.attack_origin(z,plus):
					indicator.stroke(m,m.board_c[dst], m.board_c[z], RED, 3, 6)
			target_seal(dst,GOLD,.25)
			if dst in g.ice:
				m.status_fx.flake(self, m.board_c[dst] + Vector2(0, 25), 10., CREAM)
		if ev.get("source","") == "血契" and choosing:
			continue
		if ev.t == "hit" or ev.t == "heal":
			totals[ev.id] = totals.get(ev.id, 0) + (ev.dmg if ev.t == "heal" else -m.Game.displayed_amount(ev))
			origin[ev.id] = ev.z
	for id in totals:
		m.feedback.forecast_badge(self,origin[id],totals[id])
	draw_floats()


func draw_floats():
	for f in m.floats:
		var t = m.tick - f.time
		if t < 0:
			continue
		var target = m.board_c[f.z] - Vector2(0, 21)
		if f.has("from"):
			if t < 0.15 * f.speed:
				var cur = m.board_c[f.from].lerp(target, t / (0.15 * f.speed))
				draw_line(cur, cur + (m.board_c[f.from] - cur) * 0.21, GOLD, 4)
				draw_circle(cur, 7, Color.WHITE)
		else:
			var x = target.x - 100
			var t0 = clampf(t / .84, 0., 1.)
			var y = target.y - 8 - 34 * (1. - pow(1. - t0, 2.)) - (28 if f.get("label", false) else 0)
			var size = roundi((20 if f.get("label", false) else 29) + 9 * sin(clampf(t / .19, 0., 1.) * PI))
			var alpha = 1. - smoothstep(.56, .86, t)
			for o in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 3)]:
				mid(f.text, x + o.x, y + o.y, 200, size, Color(INK, alpha), true)
			mid(f.text, x, y, 200, size, Color(f.color, alpha), true)


func hand(live = 0):
	var p = g.players[0]
	var cached = paint_slot == "hand"
	if cached:
		live = paint_key[5]
	for i in p.hand.size():
		if m.dragging and m.chosen == i:
			continue
		if g.side == 0 and m.can_inspect() and m.feedback.progress(m.tick, i) < 1.:
			continue
		var k = p.hand[i]
		var lifting = live & (1 << i)
		if (cached and lifting) or (not cached and live and not lifting):
			continue
		var lift = 0. if cached else smoothstep(0., 1., hand_lifts[i])
		var r = card_rect(i)
		r.position.y -= 11. * lift
		r = r.grow(1.5 * lift)
		var available = g.side == 0 and i in m.hud.turn_hints.playable and g.steps.is_empty()
		var can = (available and m.anchor < 0) or m.chosen == i
		full_card(k, r, false, 1. if can else .55, true, null, true)
		Enchant.in_hand(self,r,i)
		if can:
			var ink = ThemeKit.GOLD if m.chosen == i else ThemeKit.TEAL
			ThemeKit.edge(self,r.grow(2),ink,15.,2.7)
			if m.chosen != i:
				draw_line(Vector2(r.position.x+19,r.end.y+1),r.end+Vector2(-19,1),ink,3.,true)



# Draw after the HUD. Distance controls the face while crossing the meters,
# time controls the last few frames even on a very fast flick to the board.
func drag_scale():
	var gap = card_rect(m.chosen).position.y - m.drag_position.y
	var lift = smoothstep(0., 132., gap)
	var handoff = smoothstep(.03, 1., m.deployment.arrival)
	return (1. - .47*lift) * (1. - handoff)


func drag_face():
	var factor = drag_scale()
	if factor < .014:
		return
	var r = card_rect(m.chosen)
	var handoff = smoothstep(.0, 1., m.deployment.arrival)
	var grip = m.down - r.get_center()
	var center = m.drag_position - grip * factor
	if m.handheld:
		center.y -= 82. * smoothstep(0.,90.,r.position.y-m.drag_position.y)
	if m.deployment.cell >= 0:
		var model = m.deployment.ghost.get_child(0)
		var landing = m.cam.unproject_position(model.global_position)
		center = center.lerp(landing, handoff)
	transform_card(center, 0., Vector2.ONE * factor)
	var face = Rect2(-r.size * .5, r.size)
	draw_texture_rect(shadow_map, face.grow(26),false,Color("04081aca"))
	full_card(g.players[0].hand[m.chosen],face,true,1.,true,null,true)
	Enchant.in_hand(self,face,m.chosen)
	transform_card()


const SELECTION_TEXT_WIDTH = 268.
const SELECTION_WIDTH = SELECTION_TEXT_WIDTH + 2.*InterfaceRules.FRAME_PAD


func selection_text(k):
	var base=D.mechanic(k)
	if g.festival.is_empty() or m.chosen not in range(g.players[0].tags.size()):return base
	return Enchant.describe(base,g.players[0].tags[m.chosen])


func selection_panel(k):
	if k == D.CRYSTAL: return Rect2()
	var lines = 0 if m.dragging else rules.lines(selection_text(k),SELECTION_TEXT_WIDTH,18).size()
	var height = (66. if m.anchor >= 0 else 104.) + lines*23.
	if m.guide.card_lesson(m,k) != "":
		height += 61.
	return Rect2(1580-SELECTION_WIDTH,177,SELECTION_WIDTH,height)


func details():
	var pos = m.action_cell(mouse) if not m.handheld or m.dragging else -1
	var index = m.chosen
	if index >= 0:
		var k = g.players[0].hand[index]
		if k == D.CRYSTAL: return
		var rect = selection_panel(k)
		var color = ThemeKit.TEAL
		var label = m.guide.prompt(g,k,m.anchor,m.card_picks)
		if m.dragging and pos >= 0 and pos not in m.aim:
			color = RED
			label = "松手取消"
		ThemeKit.panel(self,rect,color)
		var x = rect.position.x+rules.FRAME_PAD
		ThemeKit.label(self,C[k].n,x+34,215,SELECTION_TEXT_WIDTH-68,20,MUTED,true)
		cost_badge(g.hand_cost(0,m.chosen),Vector2(rect.end.x-34,206),16.)
		if m.anchor < 0:
			ThemeKit.label(self,label,x,256,SELECTION_TEXT_WIDTH,24,color,true,true)
		if not m.dragging:
			var lesson = m.guide.card_lesson(m,k)
			var y = 232 if m.anchor >= 0 else 270
			if lesson != "":
				rules.draw(self,lesson,Rect2(x,y,SELECTION_TEXT_WIDTH,54),20,false,true)
				y += 61
			var text=selection_text(k)
			if not text.is_empty():
				rules.draw(self,text,Rect2(x,y,SELECTION_TEXT_WIDTH,rect.end.y-y-10),18,m.can_inspect(),true)
		return
	if pos in g.traps and not g.units.has(pos):
		var trap = g.traps[pos]
		var rect = Rect2(1580-SELECTION_WIDTH,211,SELECTION_WIDTH,92)
		box(rect, INK)
		mid(
			("我方" if trap.s == 0 else "敌方") + " · " + C[trap.k].n,
			rect.position.x,
			247,
			rect.size.x,
			22,
			BLUE if trap.s == 0 else RED
		)
		rules.draw(self,C[trap.k].desc,Rect2(rect.position.x+rules.FRAME_PAD,253,SELECTION_TEXT_WIDTH,44),15,false,true)
		return


func battle():
	ambience()
	if m.scenic and g.winner < 0:
		return
	for id in armour_hits.keys():
		if m.tick-armour_hits[id].born>.6: armour_hits.erase(id)
	for id in vitals.keys():
		if m.tick - vitals[id].born > 1.1:
			vitals.erase(id)
	while bursts.size() > 0 and m.tick - bursts[0].born > 1.15:
		bursts.pop_front()
	grid()
	m.deployment.draw(self)
	if m.impact.final_at >= 0. and m.tick >= m.impact.final_at:
		m.impact.spotlight(self)
		if m.wait <= 0.:
			result_panel()
		return
	turn_hints.update(m.g)
	panel_strip()
	gear.flight(self)
	var u = g.units.get(m.focused, g.heroes[0])
	var actor = u if u.s == 0 else g.heroes[0]
	panel_meter(actor)
	Energy.action_glints(self,actor)
	if m.focused >= 0 and actor.k != 12 and g.side == 0:
		var tag = "幻魂" if actor.phantom else C[actor.k].n
		Metal.cut(self,Rect2(937,610,225,42),9,Color("0b192cf7"))
		ThemeKit.label(self,tag,947,638,205,20,GOLD,true,true)
	if m.pending_ai.is_empty() and m.choice_target < 0 and not belt.drinking:
		details()
	var skill_step = m.guide.course == null or m.guide.course.teaching("skill")
	var show_skill = skill_step and abilities() and m.casting != "skill"
	if g.side == 0 and g.winner < 0 and m.wait <= 0:
		var actions = []
		var prompt_text = ""
		if (m.chosen >= 0 or m.casting != "") and not m.dragging:
			var cancel = "取消选牌" if m.chosen >= 0 else "取消技能"
			actions.append(["abort", "取消" if m.anchor >= 0 else cancel, ThemeKit.Role.NORMAL])
		if m.anchor >= 0 and m.chosen >= 0:
			var k = g.players[0].hand[m.chosen]
			for n in [m.anchor]+m.card_picks:
				target_seal(n,GOLD,.37)
			prompt_text = m.guide.prompt(g,k,m.anchor,m.card_picks)
			actions.append(["back_pick", "上一步", ThemeKit.Role.NORMAL])
			if k not in [71,75] and g.required_picks(k,m.anchor) == 0:
				var label = m.guide.accept_label(k,m.card_picks)
				var role = ThemeKit.Role.PRIMARY if label.begins_with("确认") else ThemeKit.Role.NORMAL
				actions.append(["accept_picks",label,role])
		if m.chosen < 0 and g.steps.is_empty() and m.focused in g.units and g.units[m.focused].s==0:
			var exit_tile = g.realm.destination(g,actor)
			if exit_tile >= 0:
				var label = "月镜传送" if g.terrain==g.Realm.MIRROR else "矿轨滑行"
				actions.append(travel_action("realm_travel",label,actor,exit_tile))
				indicator.stroke(m,m.board_c[actor.z],m.board_c[exit_tile],GOLD,3.,7.)
				target_seal(exit_tile,GOLD)
		if m.enhanced:
			actions.append(["enhance",m.enhancement(),ThemeKit.Role.PRIMARY])
		if g.steps.is_empty() and m.focused in g.units and g.units[m.focused].s == 0 and g.can_return(actor):
			actions.append(travel_action("rewind","回影",actor,actor.shadow))
		if not g.steps.is_empty() and m.chosen < 0 and m.casting == "":
			actions.append(["skip","跳过额外行动",ThemeKit.Role.NORMAL])
			var sources = m.bonus_sources()
			var picking = sources.size() > 1 and m.bonus_actor < 0
			var targets = m.bonus_targets()
			prompt_text = m.bonus_kind(targets[0]) if targets else g.steps.values()[0][1]
			for source in sources:
				if picking or source == m.bonus_actor or sources.size() == 1:
					target_seal(source,GOLD,.37)
			for n in targets:
				var pos = m.board_c[n]
				if g.steps[n].size() > 2 and g.steps[n][2] is Dictionary:
					indicator.stroke(m,m.board_c[m.bonus_origin(n)], pos, GOLD, 2., 5.)
				var kind = m.bonus_kind(n)
				step_marker(n,m.bonus_origin(n),kind)
				if kind in ["维修","转甲"]:
					prompt_text = "耗 1 护甲，治疗 2" if kind=="维修" else "转移 2 护甲"
		if m.choice_target < 0:
			action_row(actions,prompt_text)
	if m.guide.course == null or m.guide.course.allows("end",-1,-1) or g.side != 0:
		btn(
			"next",
			end_button(),
			next_label(),
			true,
			g.side == 0 and m.wait <= 0 and m.anchor < 0 and g.steps.is_empty() and not m.dragging,
			31
		)
	var top = CampaignView.target(self)
	var limit = 578
	if show_skill:
		skill_description(limit)
		limit -= 162
	m.history.draw(self, top, limit)
	if g.winner >= 0 and m.wait == 0 and m.guide.course == null:
		result_panel()


func next_label():
	if g.side != 0: return "对方行动中"
	if m.anchor >= 0 or not g.steps.is_empty(): return "待选目标"
	if m.wait > 0.: return "结算中"
	if m.dragging: return "选择目标"
	return "结束解题" if m.strategy == m.Campaign.PUZZLE else "结束行动"


# Match the centre of the life globe. Group the prompt and its controls
# on a single line so multi-step cards never add a second row over the board.
var action_strip = Rect2()
var hovered_choice = ""
const ACTION_WIDTHS = [[], [206], [204,204], [84,100,164]]


func action_row(actions, hint, choice = false):
	if actions.is_empty():
		return
	var widths = choice_widths(actions.size()) if choice else ACTION_WIDTHS[actions.size()]
	var height = 56 if m.handheld else 48
	if m.handheld:widths = widths.map(func(w):return maxi(112,w))
	var caption = 0. if hint == "" else maxf(128.,ceilf(bold.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT,-1,19).x)+40.)
	var width = caption + 8 * (widths.size()-1)
	for w in widths:
		width += w
	var x = Energy.CENTER.x - width * .5
	# Clear the centres of the last rank even on a nine-row board.
	var y = Energy.CENTER.y - (99 if m.layout == 0 else 104)
	action_strip = Rect2(x,y,width,height).grow(2. if m.layout == 0 else 4.)
	Metal.cut(self, action_strip, 12., EDGE)
	Metal.cut(self, action_strip.grow(-1.5), 11., Color("0b192c"))
	for side in [-1,1]:
		var at = action_strip.get_center()+Vector2(side*action_strip.size.x*.5,0)
		draw_line(at,at+Vector2(side*24,0),GOLD,1.5,true)
		Metal.stud(self,at+Vector2(side*24,0),4.,GOLD)
	if hint != "":
		ThemeKit.label(self,hint,x,y+height*.5+7,caption,19,GOLD,true,true)
		x += caption
	for i in actions.size():
		var item = actions[i]
		var r = Rect2(x, y, widths[i], height)
		ThemeKit.button(self,item[0],r,item[1],item[2],false,true,19)
		x += widths[i] + 8


func travel_action(id, label, actor, dst):
	var risk = turn_hints.landing_risk(g, actor, dst)
	var caption = label+" · "+("免费" if risk == "" else risk)
	if id == "rewind" and not m.handheld:
		caption += "  R"
	var role = ThemeKit.Role.NORMAL if risk == "" else ThemeKit.Role.DANGER_ACTION
	return [id,caption,role]


func choice_widths(count):
	if count == 3:
		return [166,166,128]
	var widths = []
	widths.resize(count)
	widths.fill(126)
	return widths


func choice_actions():
	var decline = "不使用血契"
	if not m.choice_payments.is_empty():
		decline = "不消耗护甲" if g.units[m.focused].k == 111 else "不拆陷阱"
	elif m.chosen < 0:
		decline = "不使用"+m.enhancement()
	var actions = [["normal",decline,ThemeKit.Role.NORMAL]]
	if m.choice_payments.is_empty():
		var role = ThemeKit.Role.DANGER_ACTION if m.chosen >= 0 else ThemeKit.Role.PRIMARY
		actions.append(["pay",m.enhancement(),role])
	elif m.choice_payments.size() == 1:
		var label = "耗甲 2" if g.units[m.focused].k == 111 else "拆陷阱"
		actions.append(["pay",label,ThemeKit.Role.PRIMARY])
	else:
		var origin = m.attack_origin(m.choice_target,m.choice_plus)
		var dirs = {-9:"上",9:"下",-1:"左",1:"右"}
		for cell in m.choice_payments:
			actions.append(["cost_"+str(cell),"拆"+dirs[cell-origin]+"陷阱",ThemeKit.Role.NORMAL])
	actions.append(["cancel_choice","取消",ThemeKit.Role.NORMAL])
	return actions


func action_choice():
	buttons.clear()
	target_seal(m.choice_target,GOLD,.38)
	action_row(choice_actions(),"",true)


func result_panel():
	buttons.clear()
	preload("res://src/ui/outcome.gd").draw(self)


var battle_tab = 0


func battle_options():
	if m.guide.notes_open:
		m.guide.draw_notes(self)
		return
	if not m.battle_options_open:
		ThemeKit.shade(self,Rect2(590,249,420,402))
		ThemeKit.button(self,"resume",Rect2(622,279,356,76),"继续战斗",ThemeKit.Role.PRIMARY,false,true,27)
		ThemeKit.button(self,"book",Rect2(622,373,356,68),"游戏百科",ThemeKit.Role.NORMAL,false,true,23)
		ThemeKit.button(self,"battle_options",Rect2(622,459,356,68),"设置",ThemeKit.Role.NORMAL,false,true,23)
		ThemeKit.button(self,"menu",Rect2(622,545,356,68),"返回主菜单",ThemeKit.Role.EXIT,false,true,23)
		return
	ThemeKit.shade(self,Rect2(450,176,700,548))
	var tabs = ["战斗","声音","帮助"]
	for i in tabs.size():
		ThemeKit.tabs(self,"options_tab_"+str(i),Rect2(492+i*210,214,196,58),tabs[i],battle_tab==i,23)
	var duel = m.strategy in [m.Campaign.DUEL,m.Campaign.TUTORIAL]
	match battle_tab:
		0:
			var festival=m.journey.modern(m)
			var row=303 if festival else 339
			option_row("动画速度",row)
			for i in 2:
				ThemeKit.tabs(self,"speed_"+str(i),Rect2(876+118*i,row,114,54),"×"+str(i+1),int(m.haste)==i,22)
			option_switch("reduce_motion","减弱动效",396 if festival else 453,m.profile.reduced_motion)
			if festival:
				ThemeKit.button(self,"abandon_festival",Rect2(492,495,616,58),"放弃本届大典",ThemeKit.Role.DANGER_ACTION,false,true,23)
		1:
			option_switch("sound","声音",316,not m.quiet)
			option_row("总音量",402)
			var volume = m.profile.volume
			ThemeKit.button(self,"mix_0_down",Rect2(876,402,60,54),"−",ThemeKit.Role.NORMAL,false,volume>0,26)
			mid(str(volume)+"%",936,437,112,22,GOLD)
			ThemeKit.button(self,"mix_0_up",Rect2(1048,402,60,54),"＋",ThemeKit.Role.NORMAL,false,volume<100,24)
			option_link("mixer","分项音量",488)
		2:
			option_link("controls",control_label(),296)
			option_link("book","游戏百科",366)
			option_link("realm_story",g.THEMES[m.scenery]+" · 由来",436)
			if duel:
				option_link("guide_notes","战斗要点",506)
	Metal.trim_line(self,584,492,616,EDGE)
	ThemeKit.button(self,"options_back",Rect2(676,615,248,64),"返回",ThemeKit.Role.PRIMARY,false,true,23)
	if m.profile.last_issue != "":
		ThemeKit.label(self,m.profile.last_issue,492,710,616,18,ThemeKit.DANGER,true)


func option_row(label,y):
	ThemeKit.label(self,label,506,y+35,325,23,CREAM)


func option_switch(id,label,y,enabled):
	option_row(label,y)
	ThemeKit.button(self,id,Rect2(876,y,232,54),"开" if enabled else "关",ThemeKit.Role.TOGGLE,enabled,true,22)


func option_link(id,label,y):
	var r = Rect2(492,y,616,54)
	buttons[id] = r
	var pressed = pressing(id)
	ThemeKit.secondary_face(self,r,r.has_point(mouse) or keyboard_id==id,pressed,true)
	if pressed: y += 2
	option_row(label,y)
	ThemeKit.label(self,"›",1056,y+36,48,28,GOLD,true)


var mix_open = false
const MIX_GROUPS = ["Master","Music","Combat","Ambience","UI","Voice"]
const MIX_LABELS = ["总音量","音乐与结算","战斗音效","环境声","界面音效","角色语音"]


func settings_shortcut():
	var label = "返回暂停" if m.screen=="battle" else ("返回大典" if m.hud.festival_view.playing else "主菜单")
	ThemeKit.navigation(self,"settings_origin",Rect2(1325,19,237,61),label,ThemeKit.Nav.HOME if label=="主菜单" else ThemeKit.Nav.RETURN_TO,23)


func mixer_panel():
	buttons.clear()
	draw_rect(Rect2(0,0,1600,900),Color("041020e4"))
	ThemeKit.panel(self,Rect2(299,70,1002,760))
	ThemeKit.label(self,"分项音量",299,149,1002,38,GOLD,true,true)
	if not m.handheld:
		ThemeKit.button(self,"mix_focus",Rect2(998,101,233,52),"失焦静音    "+("开" if m.profile.mute_unfocused else "关"),ThemeKit.Role.TOGGLE,m.profile.mute_unfocused,true,19)
	Metal.trim_line(self,178,360,880,EDGE)
	for i in MIX_GROUPS.size():
		var value=m.profile.volume if i==0 else m.profile.mix[MIX_GROUPS[i]]
		var y=205+i*79
		var hue=GOLD if i==0 else Metal.TEAL
		jewel(Vector2(345,y+30),7.,hue)
		txt(MIX_LABELS[i],365,y+39,24,CREAM)
		ThemeKit.button(self,"mix_%d_down"%i,Rect2(513,y,72,61),"−",ThemeKit.Role.NORMAL,false,value>0,28)
		for n in 10:
			var segment=Rect2(599+48*n,y,48,61)
			var pos=segment.grow_individual(-3,-17,-3,-18)
			Metal.cut(self,pos,4,Color("344152"))
			var percent=clampf((value-n*10)/10.,0.,1.)
			if percent>0.:
				var bar=Rect2(pos.position,Vector2(pos.size.x*percent,pos.size.y))
				Metal.cut(self,bar,minf(bar.size.x*.4,4.),hue)
			buttons["mix_%d_%d"%[i,n+1]]=segment
		mid(str(value)+"%",1084,y+39,86,22,GOLD)
		ThemeKit.button(self,"mix_%d_up"%i,Rect2(1180,y,72,61),"＋",ThemeKit.Role.NORMAL,false,value<100,24)
	Metal.trim_line(self,690,360,880,EDGE)
	ThemeKit.button(self,"mix_mute",Rect2(363,720,248,68),"开启声音" if m.quiet else "全部静音",ThemeKit.Role.NORMAL,m.quiet)
	ThemeKit.button(self,"mix_defaults",Rect2(636,720,250,68),"恢复默认")
	ThemeKit.button(self,"mix_back",Rect2(914,720,321,68),"完成",ThemeKit.Role.PRIMARY,false,true,25)
	settings_shortcut()
	if m.profile.last_issue!="":
		mid(m.profile.last_issue,300,813,1000,17,RED)


func prompt():
	buttons.clear()
	draw_rect(ThemeKit.SHEET,Color("061021c2"))
	ThemeKit.panel(self,Rect2(460,298,680,304))
	var puzzle = m.ending_puzzle
	var reason = "返回后，本局将从头开始。"
	if puzzle:
		reason = "还未达成目标。现在结束将判负，可重新挑战。"
	elif m.strategy == m.Campaign.FESTIVAL:
		reason = "保留本届赛程，下次从本战开头重来。"
		if not m.g.festival.is_empty():
			reason = "本届进度会保留，下次从这场战斗的开局重打。"
			if m.profile.saga.run.trial and m.wait<=0 and m.g.side==0:
				ThemeKit.button(self,"retreat",Rect2(594,630,412,63),"撤退 · 带伤返回并放弃奖励",ThemeKit.Role.DANGER_ACTION)
	elif m.Campaign.fixed(m.strategy):
		reason = "已通过的关卡会保留，本关下次从头开始。"
	ThemeKit.label(self,"结束本次解题？" if puzzle else "返回主菜单？",490,377,620,32,GOLD,true,true)
	ThemeKit.label(self,reason,481,437,638,22,CREAM,true)
	ThemeKit.button(self,"give_up" if puzzle else "leave",Rect2(512,489,271,70),"结束解题" if puzzle else "返回主菜单",ThemeKit.Role.DANGER_ACTION if puzzle else ThemeKit.Role.EXIT)
	ThemeKit.button(self,"stay",Rect2(817,489,271,70),"继续解题" if puzzle else ("返回暂停" if m.confirm_from_pause else "继续战斗"),ThemeKit.Role.PRIMARY)


var controls_open = false


func control_label():
	return "触控操作" if m.handheld else "键位与操作"


func control_reference():
	ThemeKit.shade(self,Rect2(208,86,1184,728))
	mid(control_label(), 208, 168, 1184, 39, GOLD)
	Metal.trim_line(self, 199, 270, 1060, EDGE)
	var bindings = [
		["轻点手牌", "选牌后轻点目标"], ["拖动手牌", "松手出牌"],
		["长按", "查看手牌或棋子详情"], ["松开", "收起预览"],
		["轻点棋子", "选择单位"], ["轻点目标", "移动或攻击"],
		["技能图标", "选择英雄技能"], ["结束行动", "交给对手行动"],
		["双指开合", "放大或缩小方境"], ["双指拖动", "平移方境"],
		["拖动模型", "在殿堂旋转英雄"], ["双指开合", "在殿堂缩放模型"],
		["双点模型", "恢复殿堂视角"], ["系统返回", "取消选择或返回上页"],
		["上下滑动", "滚动图鉴，长按预览卡牌"], ["左右滑动", "在《八方盟约》中翻页"]
	] if m.handheld else [
		["点击或拖动", "选牌后点目标或拖放出牌"], ["悬停 / 右键", "查看牌面 / 固定棋子详情"],
		["1 – 8", "选择对应手牌"], ["Q", "选择英雄技能"],
		["E", "切换超载、血契或击退"], ["R", "回到残影"],
		["C", "战斗中结束行动，菜单中开关百科"], ["Esc", "取消选择、暂停或逐层返回"],
		["G", "切换格线强度"], ["L", "查看最新战斗记录"],
		["滚轮", "缩放方境或滚动图鉴"], ["拖动中键", "平移方境"],
		["双击中键", "恢复方境视角"], ["战斗中按住 Tab", "移动鼠标环视方境"],
		["Tab / 回车", "在菜单和弹窗中切换焦点 / 确认"], ["F11", "切换全屏"]
	]
	var gap = 460. / (bindings.size() / 2)
	for j in bindings.size():
		var x = 262 + 552 * (j % 2)
		var y = 216 + (int(j / 2) + .5) * gap
		Metal.cut(self, Rect2(x, y - 21, 160, 42), 9, Color("1b4557"))
		mid(bindings[j][0], x, y + 7, 160, 20, GOLD)
		ThemeKit.label(self,bindings[j][1],x+179,y+7,356,21,CREAM)
	ThemeKit.button(self,"control_back",Rect2(652,704,296,68),"返回设置",ThemeKit.Role.PRIMARY)
	settings_shortcut()


const TALE_SHEETS = [
	preload("res://assets/chronicle/legends.png"),
	preload("res://assets/chronicle/witnesses.png")
]
const FOLIOS = [
	preload("res://assets/folio0.png"),
	preload("res://assets/folio1.png"),
	preload("res://assets/folio2.png"),
	preload("res://assets/folio3.png"),
	preload("res://assets/folio4.png"),
	preload("res://assets/folio5.png"),
	preload("res://assets/folio6.png"),
	preload("res://assets/folio7.png"),
	preload("res://assets/folio8.png"),
	preload("res://assets/folio9.png"),
	preload("res://assets/folio10.png"),
	preload("res://assets/folio11.png"),
	preload("res://assets/folio12.png"),
	preload("res://assets/folio13.png"),
	preload("res://assets/folio14.png"),
	preload("res://assets/folio15.png"),
	preload("res://assets/folio16.png"),
	preload("res://assets/folio17.png"),
	preload("res://assets/folio18.png"),
	preload("res://assets/folio19.png"),
	preload("res://assets/folio20.png"),
	preload("res://assets/folio21.png"),
	preload("res://assets/folio22.png"),
	preload("res://assets/folio23.png"),
	preload("res://assets/folio24.png"),
	preload("res://assets/folio25.png")
]
const FilterBar = preload("res://src/ui/card_filter.gd")
var artwork = -1
var gallery_filter = FilterBar.new()
var deck_filter = FilterBar.new()
var editor_start = 0
var gradient
var gleam
var shadow_map


func prepare_art():
	var f = Gradient.new()
	f.offsets = PackedFloat32Array([0., .43, .67, .86, 1.])
	f.colors = PackedColorArray(
		[Color("0714270b"), Color("08142500"), Color("08112669"), Color("081321e6"), Color("060e1afa")]
	)
	gradient = GradientTexture2D.new()
	gradient.gradient = f
	gradient.fill_to = Vector2.DOWN
	var l = Gradient.new()
	l.colors = PackedColorArray([Color("ffffff00"), Color("fff3d2c0"), Color("ffffff00")])
	l.offsets = PackedFloat32Array([0., .5, 1.])
	gleam = GradientTexture2D.new()
	gleam.gradient = l
	gleam.fill_from = Vector2(.09, .12)
	gleam.fill_to = Vector2(.91, .88)
	var h = Gradient.new()
	h.colors = PackedColorArray([Color.WHITE, Color("ffffff00")])
	shadow_map = GradientTexture2D.new()
	shadow_map.gradient = h
	shadow_map.fill = GradientTexture2D.FILL_RADIAL
	shadow_map.fill_from = Vector2(.5, .5)
	shadow_map.fill_to = Vector2(.99, .5)


func frame_color(k):
	return Color(D.TINT[C[k].rank])


func source_art(k, r, fade):
	var crop = source_crop(k, r)
	draw_texture_rect_region(crop[0], r, crop[1], Color(fade, fade, fade))


func source_crop(k, r):
	var alt = D.TALE_ART.find(k)
	var i = alt if alt>=0 else D.FOLIO.find(k)
	var tex = (TALE_SHEETS if alt>=0 else FOLIOS)[int(i/8)]
	var j = i % 8
	var size = tex.get_size() / Vector2(4, 2)
	var cell = Rect2(Vector2(j % 4, int(j / 4)) * size, size).grow(-5)
	var ratio = minf(cell.size.x / r.size.x, cell.size.y / r.size.y)
	var src = Rect2(cell.position + (cell.size - r.size * ratio) * Vector2(.50, .05 if m.screen == "battle" and not m.book else .27), r.size * ratio)
	return [tex, src]


func paragraph(s, x, y, w, sz, col, lines = 4):
	var start = 0
	var n = 0
	while start < s.length() and n < lines:
		var count = mini(int(w / sz), s.length() - start)
		while (
			count > 1
			and bold.get_string_size(s.substr(start, count), HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > w
		):
			count -= 1
		while (
			start + count < s.length()
			and bold.get_string_size(s.substr(start, count + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x <= w
		):
			count += 1
		if n + 1 < lines and count > 1 and start + count < s.length() and s[start + count] in "。，、；：！？）】」":
			count -= 1
		txt(s.substr(start, count), x, y + n * (sz + 6), sz, col, w)
		start += count
		n += 1


# Keep the second line readable when a sentence would wrap by only a few characters.
func card_lines(s, width, font_size):
	if bold.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= width:
		return [s]
	var limit = floori((width - 1.) / font_size)
	var split = clampi(ceili(s.length() * .5), 1, limit)
	for i in range(maxi(s.length() - limit, 1), mini(s.length(), limit + 1)):
		if s[i - 1] in "。，、！？" and abs(i - s.length() * .5) <= 5:
			split = i
			break
	if s[split] in "。，、！？":
		split += 1 if split < limit else -1
	return [s.left(split), s.substr(split)]


func card_text(description, story, rect: Rect2, size):
	var bottom = rect.position.y if description.is_empty() else rules.draw(self, description, rect, size)
	if story.is_empty():
		return
	var lines = card_lines(story, rect.size.x, size - 1)
	if bottom + 13 + lines.size() * (size + 4) > rect.end.y:
		return
	var line = bottom + 6
	if not description.is_empty():
		draw_line(Vector2(rect.position.x + 8, line), Vector2(rect.end.x - 8, line), EDGE)
		jewel(Vector2(rect.get_center().x, line), 5, GOLD)
	for i in lines.size():
		txt(lines[i], rect.position.x, line + (size + 4) * (i + 1) + 3, size - 1, MUTED, rect.size.x)


func jewel(p, sz, col):
	draw_colored_polygon(
		PackedVector2Array(
			[
				p + Vector2.UP * sz,
				p + Vector2.RIGHT * sz * .77,
				p + Vector2.DOWN * sz,
				p + Vector2.LEFT * sz * .77
			]
		),
		col.darkened(.27)
	)
	draw_colored_polygon(
		PackedVector2Array(
			[
				p + Vector2.UP * sz,
				p + Vector2.RIGHT * sz * .77,
				p + Vector2(0, sz * .24),
				p + Vector2.LEFT * sz * .77
			]
		),
		col.lightened(.22)
	)
	draw_line(p + Vector2.UP * sz, p + Vector2.LEFT * sz * .77, Color(Color("fff4c9"), col.a), 1.3, true)


# Clip both layers to the rarity rim. A rectangular backing would leave
# black strips between cards and square pixels outside the cut corners.
func hand_art(k, r, fade, face):
	if k == D.CRYSTAL:
		art(k, r, fade)
		draw_texture_rect(gradient, r, false)
		return
	var crop = source_crop(k, r)
	var uv = PackedVector2Array()
	var atlas = PackedVector2Array()
	for point in face:
		var f = (point - r.position) / r.size
		uv.append(f)
		atlas.append((crop[1].position + f * crop[1].size) / crop[0].get_size())
	draw_colored_polygon(face, Color(fade, fade, fade), atlas, crop[0])
	draw_colored_polygon(face, Color.WHITE, uv, gradient)


func full_card(k, r, focus = false, fade = 1.0, stats = false, unit = null, in_hand = false):
	var d = C[k]
	var rank = d.rank
	var tint = frame_color(k)
	var x = r.position.x
	var y = r.position.y
	var w = r.size.x
	var h = r.size.y
	var large = w >= 192
	var center = r.get_center()
	var end = r.end
	var corner = [2., 7., 10., 7., 13.][rank] if large else [1., 4., 6., 4., 7.][rank]
	if rank >= 2 or focus:
		draw_texture_rect(shadow_map, r.grow(21 if large else 10), false, Color(tint, .35 if focus else .14))
	var rim = PackedVector2Array(
		[
			Vector2(x + corner, y),
			Vector2(end.x - corner, y),
			Vector2(end.x, y + corner),
			Vector2(end.x, end.y - corner),
			Vector2(end.x - corner, end.y),
			Vector2(x + corner, end.y),
			Vector2(x, end.y - corner),
			Vector2(x, y + corner),
			Vector2(x + corner, y)
		]
	)
	if in_hand:
		hand_art(k, r, fade, rim.slice(0, 8))
	else:
		draw_rect(r.grow(2), Color("060b15"))
		art(k, r.grow(-2), fade)
		draw_texture_rect(gradient, r.grow(-2), false)
	draw_polyline(rim, tint, 3 if large else 2, true)
	if rank >= 1:
		var metal = GOLD if rank > 2 else tint.lightened(.42)
		for sign0 in [-1, 1]:
			var sx = center.x + sign0 * (w * .5 - 4.)
			for side0 in [-1, 1]:
				var sy = center.y + side0 * (h * .5 - 4.)
				var p = Vector2(sx, sy)
				var vx = Vector2(-sign0, 0)
				var vy = Vector2(0, -side0)
				var l = corner * 1.8
				draw_polyline(
					PackedVector2Array(
						[p + vy * l, p + vy * (corner * .6), p + vx * (corner * .6), p + vx * l]
					),
					metal,
					1.25,
					true
				)
				if rank == 3:
					for j in 3:
						draw_line(
							p + vy * (corner + j * 3.),
							p + vy * (corner + 5 + j * 3.) + vx * 3.,
							GOLD,
							1.25,
							true
						)
				if rank == 4:
					jewel(p + (vx + vy) * corner * .66, corner * .33, metal)
	if rank >= 2:
		var pos = Vector2(center.x, y + 3)
		var sz = 13 if large else 7
		if rank == 4:
			draw_circle(pos, sz + 5, INK)
			draw_circle(pos, sz + 5, GOLD, false, 1.2, true)
			for q in 2:
				var sign1 = 1 if q == 0 else -1
				var v = Vector2(sign1, 0)
				draw_polyline(
					PackedVector2Array(
						[
							pos + Vector2.DOWN * sz,
							pos + v * sz * 1.6 + Vector2.DOWN * sz * .34,
							pos + v * sz * 3.8 - Vector2.DOWN * 3
						]
					),
					GOLD,
					1.1,
					true
				)
		if rank == 3:
			jewel(pos, sz * 1.5, GOLD)
		draw_circle(pos, sz + 2, GOLD if rank >= 3 else tint)
		draw_circle(pos, sz, INK)
		jewel(pos, sz * .85, tint)
	if paint_slot!="festival_card" and m.animals and rank>0 and (rank>=2 or focus):
		var age = (m.hud.rules.elapsed if m.book else m.tick) + k * 1.7
		Metal.rarity_light(self,r,rank,tint,age,false,focus)
		if large and focus and rank>=3 and m.profile.flash>0:
			var wave = fposmod(age, 6.) / (1.35 if rank==4 else 2.6)
			if wave < 1.:
				var band = Rect2(x + 3, y + 4 + wave * h * .52, w - 6, h * .27)
				draw_texture_rect(gleam, band, false, Color(tint.lightened(.6), .19 * sin(PI * wave)))
	badges(k, r, fade, unit)
	if unit and unit.has("rite"):Enchant.face_tag(self,r,unit)
	if focus:
		draw_line(Vector2(x + 12, end.y + 4), Vector2(end.x - 12, end.y + 4), GOLD, 2.5)


func short_stats(k):
	var d = C[k]
	if k in D.SPELLS:
		return "范围 " + str(d.r) + " 格"
	if k in D.WEAPONS:
		return "攻%d 距%d 耐%s" % [d.atk, d.r, str(d.dur) if d.dur > 0 else "∞"]
	return "攻%d 血%d 距%d" % [d.atk, d.hp, d.r] if d.atk > 0 else "生命 " + str(d.hp)


func book_back(shortcut = false):
	buttons.clear()
	rules.ready([],m.tick)
	if shortcut:
		library.close()
		if m.battle_settings: m.battle_options_open = false
	elif not library.back():
		return
	m.book = false
	if m.story_view.return_to_goal:
		m.story_view.return_to_goal = false
		m.battle_settings = false
		m.story_view.objective(m)


func book_click(pos):
	var id = button_at(pos)
	var reader = library.reader
	if library.page == library.CARDS and library.grid() and library.atlas.pick(self,id):
		pass
	elif id in ["back","book_origin"]:
		book_back(id=="book_origin")
	elif id == "story_text":
		reader.card = library.detail
	elif id == "show_painting":
		artwork = reader.card
	elif id == "related_volume":
		library.tale_page = library.page
		reader.related(self)
		library.page = library.WORLD
	elif library.page == library.WORLD and reader.select(self,id):
		pass
	elif library.select(id):
		rules.ready([], m.tick)
	elif id == "artwork":
		artwork = library.detail
	elif id.begins_with("item"):
		m.entry = int(id.substr(4))
		library.detail = m.entry
	else:
		return
	buttons.clear()
	m.sound.fx("tap")


func weather(t, biome):
	# All venues have their own 3D particles. Reserve the extra foreground
	# layer for desktops and keep combat cues on their own clock in ambience().
	if biome == 0 or OS.has_feature("android"):
		return
	var landscape = m.scenic or m.intro.active
	var strength = 1. if landscape else .56
	if biome == 1:
		for i in 8:
			var drift = fposmod(t*.084+i*.714,1.)
			var p = Vector2(2030.*drift-206.,114.+i*99.+40.*sin(5.*drift+i))
			draw_texture_rect(shadow_map,Rect2(p-Vector2(247,51),Vector2(494,102)),false,
				Color(.84,.96,1.,.17*strength*sin(PI*drift)))
	elif biome == 2:
		for i in 7:
			var phase = fposmod(t*.078+i*.71,1.)
			var p = Vector2(-310.+phase*2220.,70.+i*124.+62.*sin(phase*6.+i))
			draw_texture_rect(shadow_map,Rect2(p-Vector2(329,64),Vector2(658,128)),false,
				Color(1.,.73,.35,.22*strength*sin(phase*PI)))
	elif biome == 3:
		for i in 6:
			var p = Vector2(166.+120.*sin(i*7.+t*.7),128.+i*104.+75.*sin(i*1.3+t))
			if i%2: p.x = 1600.-p.x
			var c = Color("64ffef" if i%3 else "ffa5ff")
			draw_texture_rect(shadow_map,Rect2(p-Vector2.ONE*32.,Vector2.ONE*64.),false,Color(c,.61))
			for s in [-1,1]:
				var wing = Vector2(s*(7.+5.*sin(t*11.+i)),-7.)
				draw_line(p,p+wing,Color(c,.78),4.,true)
			jewel(p,4.,CREAM)
	var amounts = [0, 84, 48, 36, 28, 32, 40, 33]
	for i in amounts[biome]:
		var layer = fposmod(i * 0.61803, 1.)
		var f = fposmod(t * (.053 + .108 * layer) + .414213 * i, 1.)
		var alpha = sin(f * PI) * (.35 + .55 * layer)
		var x = fposmod(i * 769.7, 1710.) - 55
		var y = fposmod(i * 293.7, 800.)
		match biome:
			1:
				var pos = Vector2(x + sin(t + i) * 20. + 55. * f + sin(i * .41 + t * .22) * 66., 970 * f - 45)
				var size = 1. + layer * 2.7
				if i % 6 == 0:
					draw_circle(pos, size * 2., Color(.74, .91, 1., alpha * .28))
				draw_circle(pos, size, Color(.99, 1., 1., alpha))
				if i % 12 == 0:
					for a in 3:
						var v = Vector2.from_angle(a * PI / 3. + t * .55 + i) * 5.3
						draw_line(pos - v, pos + v, Color(1, 1, 1, alpha), 1.5)
			2:
				var gust = fposmod(f * 2.1 + .05 * sin(t * 1.1), 1.)
				var pos = Vector2(1750. * gust - 75., y + 15. * sin(t + i) - gust * 102.)
				var span = (6. + 24. * layer) * (1.2 + .3 * cos(t * 2.))
				var trail = Vector2(span, -span * .065)
				draw_line(pos, pos - trail, Color(.98, .73, .31, alpha * .61), 1.6)
				draw_rect(Rect2(pos, Vector2(3, 2)), Color(1., .93, .74, alpha))
			3:
				var pos = Vector2(x + sin(t * .8 + i) * 24., y + 100. - 230. * f)
				var c = Color("76eeff" if i % 2 else "f8a3ff")
				alpha *= .72 + .28 * sin(t * 3 + i)
				draw_circle(pos, 10. * layer + 3., Color(c, alpha * .15))
				draw_circle(pos, 1. + layer * 2., Color(c, alpha))
				if i % 3 == 0:
					draw_line(pos - Vector2(0, 7), pos + Vector2(0, 7), Color(c, alpha), 1.8)
					draw_line(pos - Vector2(5, 0), pos + Vector2(5, 0), Color(c, alpha), 1.5)


			4:
				# Cloth confetti caught on the crosswind.
				var pos = Vector2(fposmod(x+sin(f*6.+i)*67.,1660.)-30,f*956.-30.)
				var tip = Vector2.from_angle(t*2.2+i)*(.9+layer*4.)
				var wide = tip.orthogonal()*sin(i+t*5.)*.54
				if wide.length_squared()>.015:
					draw_colored_polygon(PackedVector2Array([pos-tip,pos+wide,pos+tip,pos-wide]),Color(Color(["ffe5a5","ffd763","d54a39"][i%3]),alpha*strength))
			5:
				# Sparks cool and fall back after a burst from each furnace.
				var pos = Vector2(x+(.5-layer)*146.*f,807.-490.*sin(f*2.31)-y*.48)
				var prev = Vector2((.5-layer)*4.,-13.*cos(f*2.31))
				draw_line(pos-prev,pos,Color(1.,.38,.04,alpha*strength),2.)
				draw_circle(pos,1.8,Color(1.,.89,.41,alpha))
			6:
				var pos = Vector2(f*1770.-90.,y+51.*sin(f*6.28+i))
				var sand = Color("edb262",alpha*strength)
				draw_line(pos,pos+Vector2(-16.,-3.*cos(f*6.28+i)),sand,1.4)
				if i%7==0:
					draw_texture_rect(shadow_map,Rect2(pos-Vector2(94,21),Vector2(188,42)),false,Color(sand,alpha*.3*strength))
			7:
				# Two-lobed petals turn edge-on, with occasional glints.
				var pos = Vector2(fposmod(x+sin(f*6.+i)*93.+115.*f,1660.)-30,f*956.-30.)
				var leaf = Vector2.from_angle(i+t*1.7)*(3.1+layer*3.)
				var normal = leaf.orthogonal()*(.4+.22*sin(t*2.6+i))
				var tone = Color("ffa1be" if i%2 else "ffdbdf",alpha*strength)
				draw_colored_polygon(PackedVector2Array([pos-leaf,pos-normal,pos+leaf,pos+normal]),tone)
				draw_line(pos-leaf,pos+leaf*.39,Color("ffe8c5",alpha*strength),1.1)


# Combat state settles once. Both the floating and portrait bars use the same timeline.
var vitals = {}
var armour_hits = {}
var bursts = []


func life_change(e, delay):
	var rate = .54 if m.haste else 1.
	var healing = e.t == "heal"
	var initial = float(e.before)
	var from_tail = initial
	if e.id in vitals:
		var old = vitals[e.id]
		var live = life_sample(old, m.tick + delay)
		initial = live.x
		if not healing and not old.healing:
			from_tail = maxf(e.before, live.y)
	var fx = {
		"unit": e.unit,
		"before": e.before,
		"after": e.after,
		"born": m.tick + delay,
		"healing": healing,
		"speed": rate,
		"start": initial,
		"tail": from_tail,
		"seed": e.id * 131 + int(m.tick * 379)
	}
	vitals[e.id] = fx
	bursts.append(fx)


func life_sample(fx, now):
	var time = (now - fx.born) / fx.speed
	var end = float(fx.after)
	var t = smoothstep(.02, .44, time) if fx.healing else smoothstep(0., .09, time)
	var trail = smoothstep(.34, .73, time) if fx.healing else smoothstep(.24, .68, time)
	return Vector2(lerpf(fx.start, end, t), lerpf(fx.tail, end, trail))


func visible_armor(u):
	for event in m.cues:
		var e = event.event
		if e.t == "armour" and e.id == u.id:
			return e.before
	return u.armor+u.plate


func visible_attack(u):
	var item = equipped(u.s) if u.k==12 else u
	var life = visible_life(u)
	if item.w!=u.w or life!=u.hp:
		u=u.duplicate()
		u.w=item.w
		u.blood_bolt=item.get("blood_bolt",-1)
		u.hp=life
	return g.power(u)


func armour_change(e):
	armour_hits[e.id] = {"born":m.tick, "speed":.54 if m.haste else 1., "healing":false}


# A new contact replaces the previous pose. Only the gem moves. Its numeral
# is always drawn at the original anchor using the unscaled radius.
func badge_pose(fx, shield, now):
	if not fx:
		return {}
	var age = (now-fx.born)/fx.speed
	if age<0. or age>=.43:
		return {}
	var ease = 1.-smoothstep(.11,.43,age)
	var flash = (1.-smoothstep(.02,.105,age))*m.impact.LEVEL[m.profile.flash]
	var strength = m.impact.LEVEL[m.profile.shake]
	var shake = Vector2.ZERO
	var tint = Color("649ecf") if shield else Color("083681" if fx.unit.s==0 else "940b2a")
	var scale0 = 1.+.19*cos(age*TAU*5.6)*exp(-age*7.)*ease
	if fx.healing:
		tint = Color("4bcd87")
		scale0 = 1.+.13*sin(PI*age/.43)
	else:
		var wave = age*TAU*10.
		shake = Vector2(sin(wave),.47*sin(wave*1.5))*2.85*strength*exp(-age*7.)*ease
	return {"offset":shake,"scale":scale0,"tint":tint.lerp(Color("fff3be"),flash),"mix":ease,"flash":flash}


# Life is the team marker. Both heroes share the larger crowned silhouette.
static func heart_radius(u, radius):
	return radius * 1.22 if u.k==12 else radius


func badge_layout(u, foot):
	var z = u.z
	var row = 9 if z < 72 else -9
	var col = 1 if z%9 < 8 else -1
	var ground = m.board_c[z]
	var width = absf(m.board_c[z+col].x-ground.x)
	var height = absf(m.board_c[z+row].y-ground.y)
	# Reserve the edge for the green action outline, including the peak
	# of the impact pulse. Hold this position even if armor is broken.
	var radius = minf(width*.106,clampf(height*.188,7.,15.))
	if height<52.:radius=minf(radius,height*.146)
	var heart = heart_radius(u,radius)
	var half_width = width*.48
	var offset = minf(width*.34,half_width-heart*1.18-1.)
	var lift = 6. * smoothstep(.8,1.,m.zoom) if m.layout==1 else 0.
	var center = (foot+Vector2.DOWN*(minf(height*.115,10.)-lift)).round()
	var right = (center+Vector2.RIGHT*offset).round()
	var left = (center-Vector2.RIGHT*offset).round()
	var gem = clampf(width*.062,3.,7.)
	var dots = center+Vector2.DOWN*ceilf(radius+gem+1.5)
	var gap = ceilf(gem*2.)
	var extent = Vector2((C[u.k].ap-1)*gap*.5+gem*.8,gem) if C[u.k].ap>0 else Vector2.ZERO
	return {"center":center,"right":right,"left":left,"radius":radius,"heart":heart,
		"dots":dots,"gem":gem,"gap":gap,"actions":Rect2(dots-extent,extent*2.),
		"bounds":Rect2(foot-Vector2(width,height)*.5,Vector2(width,height))}


func action_gems(u,layout):
	var cap = g.action_cap(u)
	var radius = layout.gem
	var animated = not m.profile.reduced_motion and m.profile.flash>0
	for i in cap:
		var at = layout.dots+Vector2.RIGHT*(i-(cap-1)*.5)*layout.gap
		var light = m.feedback.brightness(u.id,i,u.ap,m.tick)
		var glint = 0.
		if animated and light>0.:
			# Stagger the glints along a row and between nearby pieces.
			glint = Energy.glint(m.tick,u.id,i)*light
			var halo = Vector2.ONE*radius*(1.9+glint)
			draw_texture_rect(shadow_map,Rect2(at-halo,halo*2.),false,Color(GOLD,.38*light+.35*glint))
		var dx = Vector2.RIGHT*radius*.8
		var dy = Vector2.DOWN*radius
		draw_colored_polygon(PackedVector2Array([at-dy,at+dx,at+dy,at-dx]),INK)
		jewel(at,radius-1.2,Color("3c5268").lerp(Color("ffbe27"),light).lerp(CREAM,.64*glint))
		if light>.02:
			var shine = Color("fffde2",light*(.75+.25*glint))
			preload("res://src/ui/wordmark.gd").star(self,at,radius*(.54+.71*glint),shine)


static func heart_fill(side,wounded):
	if side==BLUE:
		return Color("064588" if wounded else "097bea")
	return Color("831531" if wounded else "e5263f")


func unit_badges(u,final_hit=false, batch=false):
	if not final_hit and u.s==1 and (m.visible_cover(u) or (m.bodies.has(u.id) and not m.bodies[u.id].visible)):
		return
	var p = m.board_c[u.z]
	if m.bodies.has(u.id):
		p = m.cam.unproject_position(m.bodies[u.id].position - Vector3(0,.02,.19))
	var layout = badge_layout(u,p)
	var radius = layout.radius
	var heart = layout.heart
	var right = layout.right
	var left = layout.left
	var middle = layout.center
	var life = visible_life(u)
	var armor = visible_armor(u)
	var hp = vitals.get(u.id)
	var shell = armour_hits.get(u.id)
	var heart_pose = badge_pose(hp,false,m.tick)
	var shield_pose = badge_pose(shell,true,m.tick)
	var side = BLUE if u.s==0 else RED
	# Only group separated, stationary counters. Flush before a moving figure,
	# crown or impact can overlap the previous unit's text. Below 84 screen
	# pixels per tile the counters and their outlines have less room.
	batch = (
		batch and u.k != 12 and not hp and not shell and life > 0 and life < 100 and armor < 100
		and layout.bounds.size.x >= 84. and p.is_equal_approx(m.board_c[u.z])
		and not (u.s == 0 and m.visible_cover(u))
	)
	if not batch:
		flush_badge_numbers()
	var show_life = final_hit or not m.status_fx.badge_hidden(u.id,right,m.status_fx.Badge.HEALTH)
	if hp and show_life:
		draw_chips(hp,Rect2(right-Vector2.ONE*heart,Vector2.ONE*heart*2.),false,g.maxhp(u))
	if life<=0 and (not hp or m.tick-hp.born>.40*hp.speed):
		return
	var show_shield = armor>0 or (not shield_pose.is_empty() and m.tick-shell.born<.13*shell.speed)
	if life>0:
		gear.reserve(u,layout,show_shield,u.s==0 and m.visible_cover(u))
		if not m.status_fx.badge_hidden(u.id,left,m.status_fx.Badge.ATTACK):
			medallion("atk",visible_attack(u),left,radius,{},Color.TRANSPARENT,FULL_HEALTH,batch)
	if m.status_fx.badge_hidden(u.id,middle,m.status_fx.Badge.ARMOR):
		show_shield=false
		shield_pose={}
	if not shield_pose.is_empty():
		var time = (m.tick-shell.born)/shell.speed
		for i in 6:
			var dir = Vector2.from_angle(i*TAU/6.+.16)
			var spark = middle + dir*radius*(1.+time*2.7)
			draw_line(spark,spark+dir*5.,Color("c1f8ff",shield_pose.mix),2.,true)
	if show_shield:
		medallion("shield",armor,middle,radius,shield_pose,side,FULL_HEALTH,batch)
	if show_life:
		if not heart_pose.is_empty():
			var tint = Color("6bffd2") if hp.healing else Color("ff602e")
			draw_circle(right,heart*(1.+.62*heart_pose.flash),Color(tint,.27*heart_pose.mix))
		medallion("heart",life,right,heart,heart_pose,side,life_color(u),batch)
		if heart>radius:
			var center_top = right + Vector2.UP * (heart*1.2)
			var extent = CROWN_ART.size * (heart/128.)
			draw_texture_rect_region(BADGE_ART,Rect2(center_top-extent,2.*extent),CROWN_ART)
	var mark = gear.cover_rect(left,radius)
	if not final_hit and u.s==0 and m.visible_cover(u) and not m.status_fx.badge_hidden(u.id,mark.get_center(),m.status_fx.Badge.COVER):
		var badge = mark.get_center()
		var r = mark.size.x*.5
		draw_circle(badge,r,INK)
		draw_circle(badge,r-1.,Color("256647"))
		mid("隐",badge.x-12,badge.y+r*.41,24,roundi(r*1.29),Color("ceff9c"),true)
	if u.s==g.side and life>0 and not m.status_fx.badge_hidden(u.id,layout.dots,m.status_fx.Badge.ACTIONS):
		action_gems(u,layout)
	if not final_hit and life>0 and g.objective!=null and g.objective.rule=="flags" and u.z in g.objective.guards:
		m.rim.covenant.standards.draw_guard(self,u,layout)


func draw_chips(fx, r, big, cap, globe = false):
	var elapsed = (m.tick - fx.born) / fx.speed
	if elapsed < 0. or elapsed > 1.0:
		return
	var count = clampi(7 + absi(fx.after - fx.before) * 2, 10, 19) + (9 if big else 0)
	var scale = 1.32 if big else 1.
	var vertices = PackedVector2Array()
	var colors = PackedColorArray()
	var indices = PackedInt32Array()
	if not fx.healing and fx.unit.k == 12:
		var severity = pow(1. - clampf(fx.after / float(cap), 0., 1.), 2.)
		count += roundi(18 * severity)
		scale *= 1. + .37 * severity
	for i in count:
		var seed0 = fx.seed + i * 1.0
		var a = fposmod(seed0 * .618034, 1.)
		var b = fposmod(seed0 * .414213, 1.)
		var life = clampf((elapsed - .13 * b) / (.54 + a * .26), 0., 1.)
		if life <= 0. or life >= 1.:
			continue
		var base = r.get_center()+Vector2.from_angle(TAU*a)*r.size.x*.37
		if globe:
			var y = m.feedback.ResourceArt.surface(lerpf(fx.before, fx.after, a) / cap)
			var chord = sqrt(maxf(0., r.size.x * r.size.x * .25 - y * y))
			base = r.get_center() + Vector2((b * 2. - 1.) * chord, y)
		var alpha = 1. - smoothstep(.50, .995, life)
		var p = base
		var size = scale * (3.4 + 3.6 * b) * (1. - .35 * life)
		if fx.healing:
			p.x += sin(i * 9.86 + life * 3.) * (1. - life) * 19. * scale
			p.y += scale * (18. * (1. - life) - life * (20. + 22. * b))
			var glow = Color("49ff97").lerp(Color("dffffb"), a)
			draw_circle(p, size * 1.77, Color(glow, .17 * alpha))
			draw_rect(Rect2(p - Vector2.ONE * size * .5, Vector2.ONE * size), Color(glow, alpha))
			if i % 3 == 0:
				draw_line(p - Vector2(0, size), p + Vector2(0, size), Color(glow, alpha), 2.)
				draw_line(p - Vector2(size, 0), p + Vector2(size, 0), Color(glow, alpha), 2.)
		else:
			p.x += (b - .48) * life * (95. if globe else 67.) * scale
			p.y += scale * (life * life * 112. - life * (27. + 45. * a))
			var tint = Color("ff4f29").lerp(Color("ffeaa4"), b)
			var v = Vector2.from_angle(life * 7. + i) * size * .68
			var u = v.orthogonal() * .83
			if panels.is_empty():
				draw_colored_polygon(PackedVector2Array([p + u, p + v, p - u, p - v]), Color(tint, alpha))
				draw_line(p, p + v, Color(1., .99, .81, alpha), 1.5)
				continue
			# One batch for all the shards, including the original 1.5 px glints.
			var edge = u.normalized()*.75
			var start = vertices.size()
			vertices.append_array([p+u,p+v,p-u,p-v,p+edge,p+v+edge,p+v-edge,p-edge])
			for j in 8:
				colors.append(Color(tint,alpha) if j<4 else Color(1.,.99,.81,alpha))
			for index in [0,1,2,0,2,3,4,5,6,4,6,7]:
				indices.append(start+index)
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),indices,vertices,colors)


const Energy = preload("res://src/ui/resource_art.gd")
const SKILLS = preload("res://assets/hero_skills.png")


# Cards, price filters and skills all sample the same lit energy crystal.
func cost_badge(value,center,radius,selected=false,hot=false):
	badge_sprite(19,center,radius/16.)
	if selected or hot:
		Energy.outline(self,center,radius,GOLD if selected else Color.WHITE,2.)
	legend_number(value,center,maxi(13,roundi(radius*1.26)),Color.WHITE)


func skill_art(race, center, radius, fade = 1.):
	var uvs = PackedVector2Array()
	var tile = Vector2(.25,.5)
	for v in Energy.GEM:
		uvs.append((Vector2(race%4,int(race/4))+Vector2(.5,.5)+v*.49)*tile)
	draw_colored_polygon(Energy.octagon(center,radius+3.),Metal.INSET)
	draw_polygon(Energy.octagon(center,radius),PackedColorArray([Color(fade,fade,fade)]),uvs,SKILLS)
	Energy.outline(self,center,radius+1.,GOLD,2.)


func abilities():
	var hero = g.heroes[0]
	var p = g.players[0]
	var hit = m.feedback.ResourceArt.SKILL_RECT
	if m.handheld:hit = hit.grow_individual(12,6,6,6)
	var selected = m.casting == "skill"
	var hovered = hit.has_point(mouse) and not m.dragging and (not m.handheld or m.touch.active >= 0)
	var ready = g.side == 0 and m.wait <= 0. and turn_hints.skill_ready and m.anchor < 0
	var ink = Color(H.ALL[hero.race].hue)
	var cooldown = maxi(0, hero.ready - p.round)
	if g.side == 0:
		buttons["skill"] = hit
	if selected or hovered or ready:
		var glow = GOLD if selected else ink
		var alpha = .88 if hovered or selected else .54 + .12 * sin(m.tick * 3.)
		draw_texture_rect(shadow_map,hit.grow(33.),false,Color(glow,alpha))
	# The input area, pulse and availability are evaluated every frame.
	# Only the stable icon and its cost can be reused.
	var face = [hero.race, selected, hovered, ready, g.skill_access[0], cooldown, m.handheld]
	if panels.is_empty():
		skill_face.callv(face)
	else:
		panel_copy("skill", face)
	if not g.skill_access[0]:
		return hovered
	return (hovered or (m.handheld and selected)) and pinned.is_empty()


func skill_face(race, selected, hovered, ready, enabled, cooldown, handheld):
	var center = Energy.SKILL
	draw_colored_polygon(Energy.octagon(center,48.),Metal.INSET)
	Energy.outline(self,center,45.,EDGE,3.)
	skill_art(race,center,39.,1. if ready or hovered else .72)
	if selected or hovered or ready:
		Energy.outline(self,center,46.,GOLD if selected else BLUE,3. if selected or hovered else 1.5)
	if not enabled:
		draw_colored_polygon(Energy.octagon(center,39.),Color("09162dc9"))
		mid("禁用",center.x-38,center.y+7,76,20,CREAM)
		return
	if cooldown:
		draw_colored_polygon(Energy.octagon(center,39.),Color("09162d99"))
		mid(str(cooldown),center.x-36,center.y+11,72,33,CREAM)
	cost_badge(H.COST,center+Vector2(34,-34),17.)
	if not handheld:
		var key = center + Vector2(-34,31)
		draw_colored_polygon(Energy.octagon(key,13.),INK)
		Energy.outline(self,key,13.,EDGE,1.6)
		mid("Q",key.x-14,key.y+6,28,17,CREAM)


func skill_text(hero):
	var text=H.ALL[hero.race].desc
	if hero.race!=3 or hero.s!=0:return text
	if g.V.extra_skill(g):return text.trim_prefix("**血契 2**：")
	return text.replace("血契 2","血契 %d"%g.V.price(g,2))


func skill_description(bottom):
	var hero = g.heroes[0]
	var spec = H.ALL[hero.race]
	var cooldown = maxi(0, hero.ready - g.players[0].round)
	var top = bottom - 151
	box(Rect2(22,top,334,151),INK,GOLD)
	txt(spec.skill,42,top+36,24,GOLD)
	mid("本题不可用" if not g.skill_access[0] else ("冷却中 · %d" % cooldown if cooldown else "间隔 1 次我方行动"),184,top+34,158,16,BLUE)
	Metal.trim_line(self,top+51,41,296,EDGE)
	rules.draw(self,skill_text(hero),Rect2(42,top+61,294,82),19)


# A recessed enamel badge, drawn at card size to keep the numerals crisp.
func emblem(p, r, color):
	draw_circle(p + Vector2.DOWN * 2., r + 1.6, Color("110818bd"), true, -1, true)
	draw_circle(p, r + 1.25, Color("653712"), true, -1, true)
	draw_circle(p, r + .1, Color("f5d28c"), true, -1, true)
	draw_circle(p, r - 1.35, color.darkened(.4), true, -1, true)
	draw_circle(p + Vector2(0, -.65), r - 2.1, color, true, -1, true)
	draw_arc(p, r - 3, 3.7, 5.18, 10, Color("ffffff75"), 1., true)
	draw_arc(p, r - .8, .28, 1.83, 10, Color("b67336"), 1., true)


var batch_badges = true
var badge_numbers = []


func number_outline(pt, number, sz, ink):
	draw_string_outline(bold, pt, number, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 4 if ink==WOUNDED else 3, Color("190613") if ink==WOUNDED else Color("200c20eb"))


# Keep consecutive sprite, outline and face draws on the same texture. This
# queue lasts only for the current grid pass, so no health state is cached.
func flush_badge_numbers():
	if badge_numbers.is_empty():
		return
	for number in badge_numbers:
		number_outline(number[0], number[1], number[2], number[3])
	for number in badge_numbers:
		draw_string(bold, number[0], number[1], HORIZONTAL_ALIGNMENT_LEFT, -1, number[2], number[3])
	badge_numbers.clear()


func legend_number(s, p, sz, ink = FULL_HEALTH, batch = false):
	var number = str(s)
	var size = bold.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, sz)
	var pt = (p + Vector2(-size.x * .5, sz * .355)).round()
	if batch:
		badge_numbers.append([pt, number, sz, ink])
		return
	number_outline(pt, number, sz, ink)
	draw_string(bold, pt, number, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, ink)


# Medallions use their own coordinates inside both the flying and enlarged card.
var card_transform = Transform2D.IDENTITY


func transform_card(pos = Vector2.ZERO, angle = 0., factor = Vector2.ONE):
	card_transform = Transform2D(angle, factor, 0., pos)
	draw_set_transform_matrix(card_transform)


# The same vector paths are baked by tests/render_badges.gd. Keep the
# numbers live and use the paths directly during hit/heal colour changes.
const BADGE_ART = preload("res://assets/board_badges.png")
# A narrow strip below the 4x6 badge grid. Shared by both sides.
const CROWN_ART = Rect2(0,768,128,80)
const GLYPHS = {"heart":0,"shield":1,"buff":2,"action":3,"step":4,"fire":5,"heal":6,"atk":7,"range":8}


func badge_sprite(index,p,scale0,opacity=1.):
	var source = Rect2((index%6)*192,int(index/6)*192,192,192)
	var extent = Vector2.ONE*24.*scale0
	draw_texture_rect_region(BADGE_ART,Rect2(p-extent,2.*extent),source,Color(Color.WHITE,opacity))


# Local coordinates for the shared board, card and preview attack badge.
# Bake with tests/render_badges.gd so a crowded board still uses one sprite.
func crossed_blades():
	var outline=Color("241322")
	for side in [-1.,1.]:
		var along=Vector2(side,-1).normalized()
		var across=Vector2(side,1).normalized()
		var tip=along*28.
		var ridge=along*16.
		var heel=along*5.
		var left=ridge-across*4.9
		var right=ridge+across*4.9
		var edge=PackedVector2Array([tip,left,heel-across*4.,heel+across*4.,right])
		# A mitred stroke on this acute tip would bleed into the next atlas cell.
		draw_colored_polygon(PackedVector2Array([along*30.6,left-across*1.5,
			heel-across*5.6,heel+across*5.6,right+across*1.5]),outline)
		draw_colored_polygon(edge,Color("f5fcff"))
		draw_colored_polygon(PackedVector2Array([tip,heel,heel+across*4.,right]),Color("659bd9"))
		draw_colored_polygon(PackedVector2Array([tip,ridge+across*3.1,heel+across*2.,heel]),Color("b2defd"))
		draw_colored_polygon(PackedVector2Array([tip,heel-across*.7,heel+across*.7]),Color.WHITE)
		var guard=-along*13.5
		var grip=-along*21.
		draw_line(guard,grip,outline,7.,true)
		draw_line(guard,grip,Color("a54920"),3.8,true)
		draw_line(guard-across,grip-across,Color("ffb33d"),1.6,true)
		var bar=PackedVector2Array([guard-across*7.2-along*1.6,guard+along,guard+across*7.2-along*1.6])
		draw_polyline(bar,outline,5.6,true)
		draw_polyline(bar,Color("ffbe49"),3.2,true)
		draw_polyline(bar,Color("fff09b"),1.2,true)
		draw_circle(grip,3.35,outline)
		jewel(grip,3.2,Color("ffc151"))
	emblem(Vector2.ZERO,11.2,Color("662534"))


func medallion(kind, value, p, r, pose = {}, rim = Color.TRANSPARENT, ink = FULL_HEALTH, batch = false):
	if kind == "":
		return
	if pose.is_empty() and kind in GLYPHS:
		var index=GLYPHS[kind]
		if rim.a>0.:
			index=(10 if rim==BLUE else 13)+(2 if kind=="shield" else int(ink==WOUNDED))
		elif kind=="range" and str(value).length()>1:
			index=9
		badge_sprite(index,p,r/16.)
	else:
		paint_medallion(kind,value,p,r,pose,rim,ink)
	var digits = str(value).length()
	var sz = roundi((18 if digits==1 else (14 if digits==2 else 12))*r/16.)
	legend_number(value,p,maxi(11 if digits>=3 else 12,sz),ink,batch)


func paint_medallion(kind,value,p,r,pose,rim,ink):
	var scale0 = r / 16.
	var size = scale0*pose.get("scale",1.)
	draw_set_transform_matrix(card_transform * Transform2D(0.,Vector2.ONE*size,0.,p+pose.get("offset",Vector2.ZERO)))
	var body = []
	match kind:
		"buff":
			body = [-16, 0, 0, -16, 16, 0, 10, 0, 10, 12, -10, 12, -10, 0]
		"action":
			body = [-4, -16, 12, -16, 8, -7, 16, -7, -5, 17, -5, 7, -15, 7]
		"step":
			body = [-15, -11, 2, -11, 2, -16, 17, 0, 2, 16, 2, 11, -15, 11, -11, 0]
		"heart":
			body = [
				-15,
				-8,
				-10,
				-14,
				-4,
				-14,
				0,
				-10,
				4,
				-14,
				10,
				-14,
				15,
				-8,
				15,
				-2,
				11,
				6,
				0,
				15,
				-11,
				6,
				-15,
				-2
			]
		"shield":
			body = [-14, -11, 0, -16, 14, -11, 13, 4, 9, 10, 0, 16, -9, 10, -13, 4]
		"fire":
			body = [
				-12,
				-6,
				-8,
				-3,
				-6,
				-11,
				2,
				-18,
				3,
				-10,
				8,
				-6,
				10,
				-11,
				15,
				0,
				13,
				9,
				6,
				14,
				-5,
				14,
				-13,
				9,
				-15,
				1
			]
		"heal":
			body = [
				-6, -15, 6, -15, 6, -7, 15, -7, 15, 7, 6, 7, 6, 15, -6, 15, -6, 7, -15, 7, -15, -7, -6, -7
			]
	if not body.is_empty():
		var pts = PackedVector2Array()
		var col = Color(
			{
				"buff": "b949a3",
				"step": "2872be",
				"action": "ec9712",
				"heart": "d32649",
				"shield": "507398",
				"fire": "ef5820",
				"heal": "149967"
			}[kind]
		)
		if kind=="heart" and rim.a>0.:
			col = heart_fill(rim,ink==WOUNDED)
		if not pose.is_empty():
			col = col.lerp(pose.tint,pose.mix)
		for j in range(0, body.size(), 2):
			pts.append(Vector2(body[j], body[j + 1]))
		draw_colored_polygon(pts, col.darkened(.28))
		pts.append(pts[0])
		if rim.a>0.:
			draw_polyline(pts,INK,5.4,true)
			draw_polyline(pts,rim.lightened(.18),3.6,true)
		else:
			draw_polyline(pts, Color("4b1a14"), 4., true)
		draw_polyline(pts, Color("ffdc8e"), 1.55, true)
		# Each facet keeps its own flat colour, even during a hit or heal.
		# Submit the triangle fan once instead of allocating a polygon per face.
		var vertices = PackedVector2Array()
		var colors = PackedColorArray()
		var indices = PackedInt32Array()
		for j in pts.size() - 1:
			var tint = col.lightened(.32) if pts[j].y < -6 else col.darkened(.11 + j % 3 * .15)
			vertices.append_array([pts[j] * .9, pts[j + 1] * .9, Vector2.ZERO])
			colors.append_array([tint, tint, tint])
			indices.append_array([3 * j, 3 * j + 1, 3 * j + 2])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, vertices, colors)
	elif kind == "atk":
		crossed_blades()
	elif kind == "range":
		var longer = str(value).length() > 1
		var dx = 6 if longer else 0
		if longer:
			draw_rect(Rect2(-19, -12, 38, 24), Color("54331f"))
			draw_rect(Rect2(-19, -12, 38, 24), GOLD, false, 1.6)
		else:
			emblem(Vector2.ZERO, 12.5, Color("88552a"))
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var a = abs(d.x) * dx
			draw_line(d * (10 + a), d * (15 + a), Color("46200a"), 4, true)
			draw_line(d * (10 + a), d * (15 + a), GOLD, 2, true)
	else:
		emblem(Vector2.ZERO, 14, Color("19489b"))
	draw_set_transform_matrix(card_transform)


func profession_crest(race, pos, width, fade = 1.):
	var tile = CRESTS.get_width() / 8.
	var size = Vector2(width, width * 1.2)
	var src = Rect2(tile * race, 0, tile, CRESTS.get_height())
	draw_texture_rect_region(CRESTS, Rect2(pos, size), src, Color(1, 1, 1, fade))


func badges(k, r, fade, unit = null):
	var d = C[k]
	var big = r.size.x >= 192
	var rad = clampf(minf(r.size.x * .119, r.size.y * .079), 11.5, 22.)
	var x = r.position.x
	var w = r.size.x
	var y = r.end.y - rad - 6.
	var spec = D.insignia(k)
	var title = d.n
	# The face always carries the printed stats. Damage and buffs live on the board.
	if unit and k == 12:
		title = H.ALL[unit.race].name
	elif unit and (unit.phantom or unit.get("spirit",false)):
		title = "幻魂" if unit.phantom else "临时灵兽"
		spec[1] = "2"
	var fs = mini(27 if big else 18, int((w - 8) / maxi(4, title.length())))
	var name_y = y - rad - (11 if big else 6)
	var pos = Vector2(x + rad + 5, r.position.y + rad + 5)
	if k != 12 and not (unit and unit.phantom):
		cost_badge(d.c,pos,rad)
		var race = D.crest(k)
		if race >= 0:
			var width = clampf(w * .20, 20., 49.)
			var inset = clampf(w * .062, 6., 16.)
			profession_crest(race, Vector2(r.end.x - inset - width, r.position.y + inset), width, fade)
	mid(title, x + 1, name_y + 2, w, fs, Color("110817"))
	mid(title, x, name_y, w, fs, CREAM)
	if k == D.CRYSTAL:
		mid("+1 能量",x,y+fs*.36,w,fs,BLUE)
		return
	medallion(spec[0], spec[1], Vector2(x + rad + 7, y), rad)
	if spec[2] != "":
		medallion("range", spec[2], Vector2(x + w * .5, y), rad * .94)
	medallion(spec[3], spec[4], Vector2(r.end.x - rad - 7, y), rad)
	if fade < .85:
		draw_rect(r.grow(-2), Color("15111c39"))


const TABLE = preload("res://assets/damask.png")
var fabric = false


func playmat():
	fabric = true
	draw_texture_rect(TABLE, Rect2(0, 0, 1600, 900), false)
	draw_rect(Rect2(0, 0, 1600, 900), Color("09162197"))
	draw_texture_rect(shadow_map, Rect2(-90, -320, 1780, 1110), false, Color("4865883a"))
	for n in [9, 14]:
		draw_rect(
			Rect2(n, n, 1600 - 2 * n, 900 - 2 * n),
			Color("bc8751" if n == 9 else "9f6038"),
			false,
			1.6 if n == 9 else 1.
		)
	for sx in [-1, 1]:
		for sy in [-1, 1]:
			var p = Vector2(800 + sx * 786, 450 + sy * 436)
			var h = Vector2(-sx, 0)
			var v = Vector2(0, -sy)
			draw_polyline(
				PackedVector2Array(
					[
						p + h * 75,
						p + h * 49 + v * 4,
						p + h * 28 + v * 4,
						p + h * 4 + v * 28,
						p + h * 4 + v * 49,
						p + v * 75
					]
				),
				GOLD,
				1.65,
				true
			)
			jewel(p + (h + v) * 10, 6, GOLD)
