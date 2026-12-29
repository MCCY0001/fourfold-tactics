extends RefCounted
## Card rules use **...** for emphasis. Only dictionary entries get a side note.
const D = preload("res://data/cards.gd")
const FONT = preload("res://assets/font.ttf")
const DELAY = .30
const GAP = 14
var body = FontVariation.new()
var emphasis = FontVariation.new()
var cache = {}
var subject = []
var since = 0.


func _init():
	body.base_font = FONT
	body.variation_opentype = {2003265652: 450}
	body.variation_embolden = .025
	emphasis.base_font = FONT
	emphasis.variation_embolden = .075
	emphasis.variation_opentype = {2003265652: 700}


# A different slot counts as a new inspection even if both cards are identical.
func ready(key, now):
	if key != subject:
		subject = key
		since = now
	return not key.is_empty() and now - since >= DELAY


func lines(text, width, size):
	var key = [text, width, size]
	if cache.has(key):
		return cache[key]
	# Keep emphasized phrases, numbers and trailing punctuation together.
	var words = []
	var parts = text.split("**")
	for i in parts.size():
		if i % 2:
			words.append([parts[i], true])
			continue
		for ch in parts[i]:
			if not words.is_empty() and (ch in "，。；：、！？） " or
					(ch.is_valid_int() and words.back()[0].right(1).is_valid_int())):
				words.back()[0] += ch
			else:
				words.append([ch, false])
	var rows = []
	var row = []
	var used = 0.
	for word in words:
		var font = emphasis if word[1] else body
		# Measure the actual run. Rounding each glyph independently leaves gaps
		# before a keyword and can push punctuation onto an extra line.
		var merge = not row.is_empty() and row.back()[1] == word[1]
		var run = row.back()[0] + word[0] if merge else word[0]
		var x = row.back()[2] if merge else used
		var end = x + font.get_string_size(run, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if end > width and not row.is_empty():
			rows.append(row)
			row = []
			merge = false
			run = word[0]
			x = 0.
			end = font.get_string_size(run, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		if merge:
			row.back()[0] = run
		else:
			row.append([run, word[1], x])
		used = end
	if not row.is_empty():
		rows.append(row)
	cache[key] = rows
	return rows


func fit(text, bounds, size):
	while size > 13 and lines(text, bounds.x, size).size() * (size + 5) > bounds.y:
		size -= 1
	return size


func draw(h, text, rect, size = 18):
	size = fit(text, rect.size, size)
	var rows = lines(text, rect.size.x, size)
	var pos = rect.position + Vector2(0, size)
	for row in rows:
		for span in row:
			var font = emphasis if span[1] else body
			h.draw_string(font, pos + Vector2(span[2], 0), span[0], HORIZONTAL_ALIGNMENT_LEFT,
				-1, size, h.GOLD if span[1] else h.CREAM)
		pos.y += size + 5
	return pos.y - size


func definitions(h, k, rect, size = 20):
	var blocks = []
	for word in D.CARD_KEYWORDS.get(k,[]):
		blocks.append("**%s**　%s" % [D.note_label(k, word),D.meaning(word)])
	var y = rect.position.y
	if blocks.is_empty():
		return y
	var gap = 9.
	var width = rect.size.x
	while size > 15:
		var total = -gap
		for text in blocks:
			total += lines(text,width,size).size()*(size+5)+gap
		if total <= rect.size.y:
			break
		size -= 1
	for text in blocks:
		y = draw(h,text,Rect2(rect.position.x,y,width,rect.end.y-y),size)+gap
	return y-gap


func notes(h, k, anchor: Rect2, prefer_left = false, limit = 1600., area = Vector2(16, 884)):
	var terms = D.CARD_KEYWORDS.get(k, [])
	if terms.is_empty():
		return
	var left = anchor.position.x - GAP - 12.
	var right = limit - anchor.end.x - GAP - 12.
	var on_left = left >= 230. if prefer_left else (right < 310. and left > right)
	# Bound the cache as projected card positions shift with the camera.
	var width = floorf(minf(352., left if on_left else right) / 8.) * 8.
	var size = 17 if width >= 270 else 16
	var x = anchor.position.x - GAP - width if on_left else anchor.end.x + GAP
	var stack = note_stack(k,width,size)
	var y = clampf(anchor.get_center().y - stack.height * .5, area.x, area.y - stack.height)
	draw_notes(h,k,stack,Vector2(x,y))


func note_stack(k,width,size):
	var heights = []
	var total = 0.
	for term in D.CARD_KEYWORDS.get(k,[]):
		var height = 49 + lines(D.meaning(term), width - 32, size).size() * (size + 5)
		heights.append(height)
		total += height + 7
	return {"height":total,"heights":heights,"size_px":size,"width":width}


func draw_notes(h,k,stack,origin):
	var terms = D.CARD_KEYWORDS.get(k,[])
	var heights = stack.heights
	var width = stack.width
	var size = stack.size_px
	var x = origin.x
	var y = origin.y
	for i in terms.size():
		var term = terms[i]
		var rect = Rect2(x, y, width, heights[i])
		h.draw_texture_rect(h.shadow_map, rect.grow(16), false, Color("050d19ab"))
		h.ThemeKit.panel(h,rect,h.ThemeKit.LINE)
		h.jewel(Vector2(x + 20, y + 22), 5, h.GOLD)
		h.draw_string(emphasis, Vector2(x + 34, y + 29), D.note_label(k, term), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, h.GOLD)
		draw(h, D.meaning(term), Rect2(x + 16, y + 37, width - 32, heights[i] - 45), size)
		y += heights[i] + 7
