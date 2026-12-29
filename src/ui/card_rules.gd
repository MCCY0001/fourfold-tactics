extends RefCounted
## Card rules use **...** for emphasis. Only dictionary entries get a side note.
const D = preload("res://data/cards.gd")
const FONT = preload("res://assets/font.ttf")
const DELAY = .30
const GAP = 14
const FRAME_PAD = 17.
const TEXT_PAD = 4.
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
			words.append([parts[i], true, parts[i]])
			continue
		for ch in parts[i]:
			if not words.is_empty() and (ch in "，。；：、！？） " or
					(ch.is_valid_int() and words.back()[0].right(1).is_valid_int()) or
					(ch in "次点格张名个层轮" and words.back()[0].strip_edges().right(1).is_valid_int())):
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
		var merge = not word[1] and not row.is_empty() and not row.back()[1]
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
			row.append([run, word[1], x, word[2] if word[1] else ""])
		used = end
	if not row.is_empty():
		rows.append(row)
	cache[key] = rows
	return rows


func fit(text, bounds, size):
	while size > 13 and lines(text, bounds.x, size).size() * (size + 5) > bounds.y:
		size -= 1
	return size


# Keep the first line just below the card, even if the neighbouring card
# has more lines. The same bounds drive both the frame and keyword hit areas.
func caption_rect(text, face: Rect2, gap, max_height, size):
	var width = face.size.x - TEXT_PAD*2.
	var height = minf(max_height, lines(text,width,size).size()*(size+5))
	return Rect2(face.position.x+TEXT_PAD,face.end.y+gap,width,height)


# Derive the hit area from the same font, line breaks and size used to paint.
# Keep punctuation outside the hit area and numeric amounts inside it.
func draw(h, text, rect, size = 18, interactive = false, centered = false):
	var hovered = ""
	var anchor = Rect2()
	size = fit(text, rect.size, size)
	var rows = lines(text, rect.size.x, size)
	# Prefer complete sentences in the preview when they fit the same line budget.
	if centered and rows.size() > 1 and "。" in text:
		var phrases = []
		var parts = text.split("。")
		for i in parts.size():
			if not parts[i].is_empty():
				var sentence = parts[i]+("。" if i+1<parts.size() else "")
				var wrapped = lines(sentence,rect.size.x,size)
				# Balance a short last line without shrinking the type or adding rows.
				if wrapped.size() > 1:
					var balanced = lines(sentence,roundf(rect.size.x*.87),size)
					if balanced.size() == wrapped.size():
						wrapped = balanced
				phrases.append_array(wrapped)
		if phrases.size() == rows.size():
			rows = phrases
	var pos = rect.position + Vector2(0, size)
	if centered:
		pos.y += maxf(0., (rect.size.y-rows.size()*(size+5))*.5)
	for row in rows:
		if centered:
			var last = row.back()
			var face = emphasis if last[1] else body
			var width = last[2]+face.get_string_size(last[0],HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
			# The right half of a full-width stop is empty. Centre the ink
			# without moving a tightly wrapped line outside the card.
			var slack = maxf(0.,rect.size.x-width)
			var optical = minf(size*.25,slack*.5) if last[0].ends_with("。") else 0.
			pos.x = rect.position.x + roundf(slack*.5+optical)
		for span in row:
			var font = emphasis if span[1] else body
			var at = pos + Vector2(span[2], 0)
			h.draw_string(font, at, span[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size, h.GOLD if span[1] else h.CREAM)
			if not interactive or not span[1]:
				continue
			var label = span[3]
			var word = label.get_slice(" ",0)
			if D.meaning(word).is_empty():
				continue
			var width = font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
			var hit = Rect2(at.x,at.y-size,width,size+4)
			var id = "lookup_" + D.ALIASES.get(word,word)
			if h.m.book:
				if id in h.buttons:
					id += "#" + str(h.buttons.size())
				h.buttons[id] = hit
			if h.keyboard_id == id or (hit.has_point(h.mouse) and (not h.m.handheld or h.m.touch.active >= 0)):
				hovered = label
				anchor = hit
				h.draw_line(at+Vector2(0,3),at+Vector2(width,3),h.GOLD,1.5,true)
		pos.y += size + 5
	if hovered != "":
		var term = hovered.get_slice(" ",0)
		var width = 374
		var height = note_height(term,width,18)
		var y = clampf(anchor.get_center().y-height*.5,16.,884.-height)
		draw_note(h,hovered,term,Rect2(rect.position.x-42-width,y,width,height),18)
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


func note_height(term,width,size):
	return 49 + lines(D.meaning(term), width - 32, size).size() * (size + 5)


func note_stack(k,width,size):
	var heights = []
	var total = 0.
	for term in D.CARD_KEYWORDS.get(k,[]):
		var height = note_height(term,width,size)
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
		draw_note(h,D.note_label(k,term),term,rect,size)
		y += heights[i] + 7


func draw_note(h,label,term,rect,size):
	var x = rect.position.x
	var y = rect.position.y
	h.draw_texture_rect(h.shadow_map, rect.grow(16), false, Color("050d19ab"))
	h.ThemeKit.panel(h,rect,h.ThemeKit.LINE)
	h.jewel(Vector2(x + 20, y + 22), 5, h.GOLD)
	h.draw_string(emphasis, Vector2(x + 34, y + 29), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, h.GOLD)
	draw(h, D.meaning(term), Rect2(x + 16, y + 37, rect.size.x - 32, rect.size.y - 45), size)
