extends Node2D

## Covers the whole interface, including text fields and 3D previews.
## Use a separate clock because the battle clock stops in the encyclopedia.
const BLACK_AT = .22
const REVEAL_AT = .26
const END = .56
var page = ""
var previous: ImageTexture
var age = END

func current(m):
	var h = m.hud
	if m.story_view.panel == "opening": return "prologue/" + str(m.story_view.cursor)
	if m.book:
		if h.artwork>=0: return "book/art"
		if h.library.reader.card>=0: return "book/tale"
		return "book/%d/%s" % [h.library.page, "detail" if h.library.detail>=0 else "list"]
	if h.mix_open: return "mixer"
	if h.controls_open: return "controls"
	if m.screen == "battle":
		if m.g.winner >= 0 and m.wait <= 0.: return "result"
		return "battle"
	# A tab changes content inside the hall. Only a full view replaces it.
	if h.section in ["heroes", "decks"] and h.road.full():
		return h.section + "/" + h.road.page
	if h.section == "setup" and m.journey.modern(m):
		var v = h.festival_view
		var r = m.profile.saga.run
		if v.stage.peeking: return "festival/map"
		if v.page == "fire": return "festival/camp"
		if v.page == "store": return "festival/market"
		if v.page in ["deck","plan","enchant","recast","exchange"]: return "festival/workshop"
		if v.page != "": return "festival/" + v.page
		if v.fullscreen(r): return "festival/" + v.scene(r)
	return h.section

func covered():
	return previous != null and age < .34

func advance(m, delta):
	if DisplayServer.get_name() == "headless": return
	var next = current(m)
	var changed = page != "" and page != next
	page = next
	# Battle entry and major festival stops already own a longer transition.
	if m.intro.departure or m.profile.reduced_motion:
		if previous:
			previous = null
			queue_redraw()
		return
	if changed:
		var image = get_viewport().get_texture().get_image()
		if image and not image.is_empty():
			previous = ImageTexture.create_from_image(image)
			age = 0.
			m.touch.reset()
			m.hud.pointer.held = false
			m.hud.pointer.ripples.clear()
	if previous:
		age += delta
		if age >= END: previous = null
		queue_redraw()

func _draw():
	if not previous: return
	var rect = get_viewport_rect()
	if age < BLACK_AT:
		draw_texture_rect(previous, rect, false)
	var shade = smoothstep(0., BLACK_AT, age) * (1. - smoothstep(REVEAL_AT, END, age))
	draw_rect(rect, Color(.008, .015, .036, shade))
