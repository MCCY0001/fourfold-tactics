extends RefCounted
const DB = preload("res://data/cards.gd")
const Wardrobe = preload("res://data/wardrobe.gd")
const TOTAL = DB.DECK_SIZE
const OLD = "user://fangjing-v2.cfg"
const LIMIT = 15
var decks = []
var hero = 0
var outfits = [0, 0, 0, 0, 0, 0, 0, 0]
var volume = 80
var flash = 2
var shake = 2
var full = false
var path = "user://fangjing-v3.cfg"
var volatile_mode = false
var last_issue = ""
var blocked = false


func valid(numbers):
	return DB.valid(numbers)


func make_deck(label, numbers):
	var sorted_cards = DB.LIST.duplicate()
	sorted_cards.sort_custom(
		func(a, b): return numbers[a] > numbers[b] if numbers[a] != numbers[b] else a < b
	)
	return {
		"name": label.strip_edges().left(12),
		"kind": DB.H.ALL[DB.owner(numbers)].race if DB.owner(numbers) >= 0 else "通用",
		"counts": numbers.duplicate(),
		"pics": sorted_cards.slice(0, 3)
	}


func read_data(m):
	if volatile_mode:
		return
	var config = ConfigFile.new()
	var source = OLD if path == "user://fangjing-v3.cfg" and not FileAccess.file_exists(path) else path
	var code = config.load(source)
	if code == ERR_FILE_NOT_FOUND:
		return
	if code != OK:
		blocked = true
		last_issue = "存档读取失败，已保留原文件并暂停写入"
		return
	decks.clear()
	var saved = config.get_value("storage", "decks", [])
	if not (saved is Array) or saved.size() > LIMIT:
		blocked = true
		last_issue = "存档结构异常，已暂停写入"
		return
	if saved is Array:
		for d in saved:
			if d is Dictionary and d.get("counts") is Array and d.counts.size() in [33, 41]:
				while d.counts.size() < DB.CARDS.size():
					d.counts.append(0)
			if d is Dictionary and d.get("counts") is Array:
				DB.upgrade_counts(d.counts)
			if (
				d is Dictionary
				and d.get("name") is String
				and not d.name.strip_edges().is_empty()
				and valid(d.get("counts", []))
			):
				decks.append(make_deck(d.name, d.counts))
			else:
				blocked = true
				last_issue = "部分牌组无法读取，已保留存档并暂停写入"
	hero = clampi(int(config.get_value("heroes", "active", 0)), 0, 7)
	var looks = config.get_value("heroes", "outfits", [])
	if looks is Array and looks.size() == 8:
		for i in 8:
			if Wardrobe.valid(looks[i], i):
				outfits[i] = looks[i]
			else:
				outfits[i] = 0
	var pick = int(config.get_value("storage", "selected", 3))
	if int(config.get_value("storage", "version", 2)) < 3 and pick >= 4:
		pick += 16
	m.deck = pick if pick >= 0 and pick < DB.PRESETS + decks.size() else 3
	m.layout = clampi(int(config.get_value("settings", "layout", 1)), 0, 2)
	m.grid_level = clampi(int(config.get_value("settings", "grid", 1)), 0, 2)
	m.haste = bool(config.get_value("settings", "fast", false))
	m.quiet = bool(config.get_value("settings", "quiet", false))
	m.animals = bool(config.get_value("settings", "effects", true))
	full = bool(config.get_value("settings", "full", false))
	volume = clampi(int(config.get_value("settings", "volume", 80)), 0, 100)
	flash = clampi(int(config.get_value("settings", "flash", 2)), 0, 2)
	shake = clampi(int(config.get_value("settings", "shake", 2)), 0, 2)
	m.previous = clampi(int(config.get_value("settings", "previous", -1)), -1, 3)


func save(m):
	if blocked:
		return false
	if volatile_mode:
		return true
	var cfg = ConfigFile.new()
	cfg.set_value("storage", "version", 3)
	cfg.set_value("storage", "decks", decks)
	cfg.set_value("heroes", "active", hero)
	cfg.set_value("heroes", "outfits", outfits)
	cfg.set_value("storage", "selected", m.deck)
	var opts = {
		"layout": m.normal_layout if m.strategy == 1 else m.layout,
		"grid": m.grid_level,
		"fast": m.haste,
		"quiet": m.quiet,
		"effects": m.animals,
		"full": full,
		"volume": volume,
		"flash": flash,
		"shake": shake,
		"previous": m.previous
	}
	for key in opts:
		cfg.set_value("settings", key, opts[key])
	if (
		cfg.save(path + ".new") != OK
		or not verify_write(path + ".new", m)
		or DirAccess.rename_absolute(path + ".new", path) != OK
	):
		last_issue = "未能保存，请检查本地写入权限"
		return false
	last_issue = ""
	return true


func get_deck(n):
	return DB.preset(n, hero) if n < DB.PRESETS else decks[n - DB.PRESETS]


func verify_write(file, m):
	var check = ConfigFile.new()
	return (
		check.load(file) == OK
		and check.get_value("storage", "decks", null) == decks
		and check.get_value("storage", "selected", -1) == m.deck
		and check.get_value("heroes", "outfits", null) == outfits
		and check.get_value("heroes", "active", -1) == hero
	)
