extends RefCounted
## Card rules use **...** for emphasis. Tactic references have hover notes only.
const D = preload("res://data/cards.gd")
const HERO_SKILLS = {"王旗赐福":0,"铸造壁垒":1,"穿林箭":2,"狂怒战吼":4,"踏影":5,"寒潮吐息":6,"暗影封印":7}
const TACTIC_CARDS = {"冰川守卫":78,"碎镜飞刃":154,"鸣雷翼龙":167}
const FONT = preload("res://assets/font.ttf")
const DELAY = .30
const GAP = 14
const FRAME_PAD = 17.
const TEXT_PAD = 4.
const BALANCE_WIDTH = .93
# Keep game terms together while still allowing Chinese text to wrap between words.
const PHRASES = (
	"行动点|行动阶段|行动|攻击次数|已侦察|未侦察|本次|下次|首次|每次|本轮|每轮|本阶段|回合|开始|结束|"
	+ "己方|敌方|友方|英雄|友军|敌人|目标|单位|士兵|建筑|武器|陷阱|法术|机械|野兽|幻魂|生命值|生命|能量|护甲|"
	+ "伤害|攻击|射程|耐久|技能|造成|受到|获得|恢复|回复|失去|消耗|支付|额外|选择|一个|一名|一击|"
	+ "相邻|四邻|周围|身后|空格|原格|地面|移动|移至|移到|返回|召唤|部署|装备|消灭|击败|摧毁|触发|"
	+ "可以|不能|至多|至少|直到|所有|随机|改为|免费|角色|剩余|变为|其他|紧邻|施加|射击|持有|首个|"
	+ "布设|留下|自身|转给|推入|消散|结算|抵消|一次|一半|超过|最近|可见|满血|回血|障碍|"
	+ "龙崽|龙巢|灯使|最高|费用|卡牌|没有|发起|减少|已有|原地|受损|阵亡|守卫|受伤|移入|同列"
)
var token = RegEx.new()
var effect_terms = RegEx.new()
var body = FontVariation.new()
var emphasis = FontVariation.new()
var cache = {}
var subject = []
var since = 0.


func _init():
	var terms = D.KEYWORDS.keys() + D.ACTIONS.keys() + D.TRIBES.keys()
	var effects = D.KEYWORDS.keys() + D.ACTIONS.keys() + D.FESTIVAL_TERMS.keys() + ["折返","入场","被消灭时"]
	# Match the card convention, e.g. "汲取 2" is one highlighted term.
	for i in effects.size():
		if effects[i] in D.NUMBERED: effects[i] += "(?:[ ：][0-9]+)?"
	effect_terms.compile("|".join(effects))
	token.compile("[+−-]?[0-9]+(?:[–~][0-9]+)?(?: ?[次点格张名个层轮份座])?|" + PHRASES + "|" + "|".join(terms) + "|(?s:.)")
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
	# An enchantment begins a new paragraph even if the first rule is short.
	if "\n" in text:
		var paragraphs = []
		for paragraph in text.split("\n",false):
			paragraphs.append_array(lines(paragraph,width,size))
		cache[key] = paragraphs
		return paragraphs
	# Keep emphasized phrases, numbers and trailing punctuation together.
	var words = []
	var parts = text.split("**")
	for i in parts.size():
		if i % 2:
			words.append([parts[i], true, parts[i]])
			continue
		for match0 in token.search_all(parts[i]):
			var ch = match0.get_string()
			if not words.is_empty() and (ch in "，。；：、！？） 」】　" or words.back()[0] in ["「","（","【"]):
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
func layout(text, rect, size, centered = true):
	var rows = lines(text, rect.size.x, size)
	# Prefer complete sentences in the preview when they fit the same line budget.
	if centered and rows.size() > 1 and "。" in text and "\n" not in text:
		var phrases = []
		var parts = text.split("。")
		for i in parts.size():
			if not parts[i].is_empty():
				var sentence = parts[i]+("。" if i+1<parts.size() else "")
				var wrapped = lines(sentence,rect.size.x,size)
				# Balance a short last line without shrinking the type or adding rows.
				if wrapped.size() > 1:
					var balanced = lines(sentence,roundf(rect.size.x*BALANCE_WIDTH),size)
					if balanced.size() == wrapped.size():
						wrapped = balanced
				phrases.append_array(wrapped)
		if phrases.size() == rows.size():
			rows = phrases
	return rows


# Side-by-side detail views use the same measure as a caption under the card.
func side_caption(h,text,area: Rect2,face_width,size):
	var width = face_width-2.*TEXT_PAD
	var height = minf(area.size.y,lines(text,width,size).size()*(size+5))
	return draw(h,text,Rect2(area.get_center().x-width*.5,area.position.y,width,height),size,false,true)


# Festival text stays plain in saves, logs and buttons. Only the rule renderer
# adds emphasis, using the same vocabulary and definitions as card captions.
func effect_text(text):
	if "**" in text: return text
	return effect_terms.sub(text, "**$0**", true)


func effect(h,text,rect,size,tone,tip=null,centered=true):
	return draw(h,effect_text(text),rect,size,tip!=null,centered,tone,tip)


static func glossary_term(label):
	# Numbered effects and named enchantments share their base definition.
	return "附魔" if label.begins_with("附魔-") else D.term_key(label)


# The dictionary shows X. A card with a single printed value can show it directly.
static func note_text(term, label):
	if term in HERO_SKILLS:
		var hero = D.H.ALL[HERO_SKILLS[term]]
		return hero.name+" · "+hero.desc
	if term in TACTIC_CARDS: return D.full_rule(TACTIC_CARDS[term]).replace("**","")
	return D.meaning(term, label)


# Draw after all offer panels so later columns cannot cover a definition.
func effect_note(h,tip):
	if not tip:return
	var label=tip.label
	var term=glossary_term(label)
	var height=note_height(label,374,18)
	var x=clampf(tip.hit.get_center().x-187,16,1210)
	var y=tip.hit.position.y-height-GAP
	if y<16:y=tip.hit.end.y+GAP
	draw_note(h,label,term,Rect2(x,y,374,height),18)


func draw(h, text, rect, size = 18, interactive = false, centered = false, tone = null, tip = null):
	var hovered = ""
	var anchor = Rect2()
	var ink=h.CREAM if tone==null else tone
	var accent=h.GOLD if tone==null else tone.lightened(.34)
	size = fit(text, rect.size, size)
	var rows = layout(text,rect,size,centered)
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
			var color=h.Enchant.label_tint(span[3],accent) if span[1] else ink
			h.draw_string(font, at, span[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
			if not interactive or not span[1]:
				continue
			var label = span[3]
			var word = glossary_term(label)
			var in_dictionary = not D.meaning(word).is_empty()
			if not in_dictionary and word not in HERO_SKILLS and word not in TACTIC_CARDS:
				continue
			var width = font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
			var hit = Rect2(at.x,at.y-size,width,size+4)
			var id = "lookup_" + (label if word in D.NUMBERED else D.ALIASES.get(word,word))
			if h.m.book and in_dictionary:
				if id in h.buttons:
					id += "#" + str(h.buttons.size())
				h.buttons[id] = hit
			if h.keyboard_id == id or (hit.has_point(h.mouse) and (not h.m.handheld or h.m.touch.active >= 0)):
				hovered = label
				anchor = hit
				h.draw_line(at+Vector2(0,3),at+Vector2(width,3),color,1.5,true)
		pos.y += size + 5
	if hovered != "" and tip!=null:
		tip.label=hovered
		tip.hit=anchor
	elif hovered != "":
		var term = glossary_term(hovered)
		var width = 374
		var height = note_height(hovered,width,18)
		var y = clampf(anchor.get_center().y-height*.5,16.,884.-height)
		var x = rect.position.x-42-width
		if x < 16: x = rect.end.x+42
		draw_note(h,hovered,term,Rect2(x,y,width,height),18)
	return pos.y - size


func definitions(h, k, rect, size = 20):
	var blocks = []
	for word in D.CARD_KEYWORDS.get(k,[]):
		var label = D.note_label(k, word)
		blocks.append("**%s**　%s" % [label,note_text(word,label)])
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


func note_height(label,width,size):
	return 49 + lines(note_text(glossary_term(label),label), width - 32, size).size() * (size + 5)


func note_stack(k,width,size):
	var heights = []
	var total = 0.
	for term in D.CARD_KEYWORDS.get(k,[]):
		var height = note_height(D.note_label(k,term),width,size)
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
	var color=h.Enchant.label_tint(label,h.GOLD)
	h.jewel(Vector2(x + 20, y + 22), 5, color)
	h.draw_string(emphasis, Vector2(x + 34, y + 29), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, color)
	draw(h, note_text(term,label), Rect2(x + 16, y + 37, rect.size.x - 32, rect.size.y - 45), size)
