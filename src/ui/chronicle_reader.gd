extends RefCounted
## Text layout caches are per-volume, per-font. No hidden overflow or ellipses.
const Book = preload("res://data/chronicle.gd")
const Story = preload("res://src/ui/story_view.gd")
const Voices = preload("res://data/troop_voices.gd")
const WIDTH = 1006
const BASELINE = 272
const BOTTOM = 738
const NUMBER = ["序","一","二","三","四","五","六","七","八"]
var volume = 0
var leaf = 0
var large = false
var cache = {}
var card = -1
var return_card = -1
var anchor = ""


func go(index, topic = ""):
	volume = clampi(index,0,Book.VOLUMES.size()-1)
	leaf = 0
	anchor = topic


func wrap_paragraph(font, sentence, size):
	var rows = []
	var at = 0
	while at < sentence.length():
		var take = mini(sentence.length()-at, int(WIDTH/float(size)))
		while take > 1 and font.get_string_size(sentence.substr(at,take),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x > WIDTH:
			take -= 1
		if take > 2 and at+take < sentence.length():
			while take>2 and (sentence[at+take] in "！？、，。；：）」》…』" or sentence[at+take-1] in "（「《『"):
				take -= 1
		rows.append(sentence.substr(at,take))
		at += take
	return rows


func pages(font):
	var id = Vector2i(volume,int(large))
	if cache.has(id):
		return cache[id]
	var sheets = [[]]
	var sz = 30 if large else 24
	var height = sz + 12
	var y = BASELINE
	for line in Book.VOLUMES[volume].split("\n",false):
		var heading = line.begins_with("## ")
		var size = sz+2 if heading else sz
		var rows = wrap_paragraph(font,line.trim_prefix("## "),size)
		# A heading always stays with at least two lines of the next paragraph.
		var needed = height*2+12 if heading else (rows.size()-1)*height
		var follows_heading = not sheets.back().is_empty() and sheets.back().back().heading
		if not follows_heading and y+needed>BOTTOM and needed<=BOTTOM-BASELINE:
			sheets.append([])
			y = BASELINE
		for segment in rows:
			if y>BOTTOM:
				sheets.append([])
				y = BASELINE
			sheets.back().append({"text":segment,"size":size,"y":y,"heading":heading})
			y += height
		y += 10
	cache[id] = sheets
	return sheets


func locate(font):
	var list = pages(font)
	if anchor != "":
		for i in list.size():
			if list[i].any(func(row): return row.heading and anchor in row.text):
				leaf = i
				break
		anchor = ""
	leaf = clampi(leaf,0,list.size()-1)
	return list


func turn(h, step):
	var list = locate(h.bold)
	if leaf+step in range(list.size()):
		leaf += step
	elif volume+step in range(Book.VOLUMES.size()):
		go(volume+step)
		if step < 0: leaf = pages(h.bold).size()-1


func select(h,id):
	if id.begins_with("volume_"):
		go(int(id.trim_prefix("volume_")))
	elif id in ["pgnext","pgprev"]:
		turn(h,1 if id=="pgnext" else -1)
	elif id == "font_size":
		var old = locate(h.bold)
		var pos = 0
		for i in leaf:
			for row in old[i]: pos += row.text.length()
		large = not large
		var next = pages(h.bold)
		for i in next.size():
			for row in next[i]: pos -= row.text.length()
			if pos<0:
				leaf = i
				break
	elif id == "replay_opening":
		h.m.story_view.show_panel(h.m,"opening")
	else:
		return false
	return true


func draw(h):
	var list = locate(h.bold)
	h.box(Rect2(43,119,366,743),h.INK)
	h.box(Rect2(429,119,1127,743),Color("101c2c"))
	for i in Book.TITLES.size():
		var r = Rect2(65,143+66*i,322,55)
		h.library.index_button(h,"volume_"+str(i),r,NUMBER[i]+"　"+Book.TITLES[i],i==volume)
	h.Metal.trim_line(h,746,76,302,h.EDGE)
	h.btn("replay_opening",Rect2(68,769,316,68),"重看序章",false,true,23)
	var header = Rect2(436,126,1113,97)
	Story.picture(h,Book.ART[volume],Rect2(1009,126,540,97),Color("ccbda0"))
	h.wash(Rect2(1008,126,345,97),Color("101c2c"),Color("101c2c00"))
	h.txt("八方盟约   /   "+NUMBER[volume],489,164,18,h.GOLD)
	h.txt(Book.TITLES[volume],487,206,31,h.CREAM,-1,false,true)
	h.Metal.trim_line(h,header.end.y,478,1027,h.EDGE)
	for row in list[leaf]:
		h.txt(row.text,489,row.y,row.size,h.GOLD if row.heading else h.CREAM)
	h.Metal.trim_line(h,760,478,1027,h.EDGE)
	h.btn("font_size",Rect2(484,779,151,61),"标准字" if large else "大字",false,true,21)
	h.btn("pgprev",Rect2(786,779,143,61),"上卷" if leaf==0 else "上页",false,leaf>0 or volume>0,22)
	h.mid("%d  /  %d" % [leaf+1,list.size()],929,819,123,22,h.GOLD)
	h.btn("pgnext",Rect2(1052,779,143,61),"下卷" if leaf==list.size()-1 else "下页",true,leaf+1<list.size() or volume+1<Book.TITLES.size(),22)
	h.txt("方 境 战 纪",1351,817,20,h.MUTED)


func related(h):
	var info = h.C[card].lore
	var topic = ""
	match info.chapter:
		1:
			topic = "最后一块桥板"
			if card in [6,89]: topic = "河上只剩一座桥"
			if card in [3,32,66,139]: topic = "第二天清晨"
		2: topic = "从这一年起" if card == 99 else "一方石地"
		3: topic = Book.LAND[info.land]
		4: topic = h.g.THEMES[h.g.THEME_ART.find(info.land)]
		8: topic = h.H.ALL[info.land].name+" ·"
		7: topic = "冬关之战" if card in [11,27,103,164] else "一纸之重"
		6: topic = "制牌师的两门手艺"
		5: topic = "一阵风" if card in [13,79] else "时间向前走"
	return_card = card
	card = -1
	go(info.chapter,topic)


func draw_card(h):
	var d = h.C[card]
	var lore = d.lore
	var land = Book.LAND[lore.land]
	h.playmat()
	h.box(Rect2(84,63,1432,775),Color("0c1b2df7"),h.EDGE)
	var r = Rect2(120,98,520,706)
	h.source_art(card,r,1.)
	h.draw_rect(r.grow(2),h.frame_color(card),false,3.)
	h.wash(Rect2(120,588,520,216),Color("06152700"),Color("061527f3"),true)
	h.txt(d.n,157,738,45,h.CREAM,-1,false,true)
	h.txt(h.D.type_line(card),161,782,22,h.GOLD)
	h.btn("back",Rect2(1305,102,164,61),"返回",false,true,22)
	h.txt("牌中往事    /    "+land+"    ·    "+lore.craft,705,145,25,h.GOLD)
	h.Metal.trim_line(h,192,702,756,h.EDGE)
	h.paragraph(d.story,705,257,746,31,h.CREAM,2)
	h.paragraph(lore.text,705,363,742,26,h.CREAM,4)
	if card in Voices.LINES:
		var phrases = Voices.LINES[card]
		h.Metal.trim_line(h,479,702,756,h.EDGE)
		h.txt("「"+lore.quote+"」",699,543,27,h.BLUE)
		h.txt("入场    "+phrases[0],707,608,22,h.MUTED)
		h.txt("退场    "+phrases[1],707,652,22,h.MUTED)
	else:
		h.Metal.trim_line(h,479,702,756,h.EDGE)
		h.txt("方境中的用法",705,534,23,h.GOLD)
		h.rules.draw(h,h.D.mechanic(card) if h.D.mechanic(card)!="" else d.desc,Rect2(706,555,742,125),23)
	h.btn("related_volume",Rect2(702,719,502,70),"读《"+Book.TITLES[lore.chapter]+"》",true,true,23)
	h.btn("show_painting",Rect2(1223,719,237,70),"欣赏原画",false,true,21)
