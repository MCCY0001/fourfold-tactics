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
var mute_unfocused = true
var mix = {"Music":100,"Combat":100,"Ambience":100,"UI":100,"Voice":100}
var flash = 2
var shake = 2
var reduced_motion = false
var full = false
const CURRENT = "user://fourfold-tactics-v4.cfg"
const LEGACY_V4 = "user://fangjing-v4.cfg"
const PREVIOUS = "user://fangjing-v3.cfg"
var path = CURRENT
var volatile_mode = false
var last_issue = ""
var blocked = false
var prologue_seen = false
# Missing fields in an existing profile belong to returning commanders.
var guide_enabled = true
var guide_done = false
var lesson_mask = 0
var story_clear = 0
var puzzle_clear = 0
var cups = 0
var year = 16
var festival = {}
const Archive = preload("res://src/app/classic_archive.gd")
var archive = Archive.new()
var classic = Archive.fresh()
const Run = preload("res://src/app/festival_run.gd")
var saga = Run.fresh()
const Path = Run.Path


func read_chronicle(cfg):
	var opened = cfg.get_value("chronicle","opened",false)
	prologue_seen = opened is bool and opened
	var season = cfg.get_value("chronicle","year",16)
	year = season if season is int and season>=16 and season<1000000 else 16
	var masks = []
	for key in ["story","puzzles","cups"]:
		var v = cfg.get_value("chronicle",key,0)
		masks.append(v if v is int and v >= 0 else 0)
	story_clear = masks[0] & 255
	puzzle_clear = masks[1] & 255
	cups = masks[2]
	var stored = cfg.get_value("chronicle","classic",Archive.fresh())
	if Archive.valid(stored):
		classic = stored
	else:
		blocked = true
		last_issue = "经典战纪索引异常，已保留原存档并暂停写入"
	var record = cfg.get_value("chronicle","festival",{})
	festival = record if preload("res://src/app/journey.gd").valid_tour(record) else {}
	var book = cfg.get_value("chronicle","pilgrimage",Run.fresh())
	Path.expand_collections(book,cfg.get_value("storage","slots",0))
	Run.upgrade(book)
	if Run.valid(book) and Path.valid(book) and (festival.is_empty() or book.run.is_empty()):
		Path.migrate(book,self)
		if not Path.valid(book):
			blocked=true
			last_issue="英雄之路记录无法识别，已保留原存档并暂停写入"
			return
		saga = book
	else:
		blocked = true
		last_issue = "大典记录无法识别，已保留原存档并暂停写入"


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


static func profile_source(current, older):
	if not FileAccess.file_exists(current):
		for legacy in older:
			if FileAccess.file_exists(legacy):
				return legacy
	return current


func read_data(m):
	if volatile_mode:
		return
	var config = ConfigFile.new()
	var source = profile_source(path,[LEGACY_V4,PREVIOUS,OLD]) if path == CURRENT else path
	var code = config.load(source)
	if code == ERR_FILE_NOT_FOUND:
		return
	if code != OK:
		blocked = true
		last_issue = "存档读取失败，已保留原文件并暂停写入"
		return
	decks.clear()
	read_chronicle(config)
	var guided = config.get_value("settings","guide",false)
	var complete = config.get_value("settings","guide_done",true)
	guide_done = complete if complete is bool else true
	guide_enabled = guided is bool and guided and not guide_done
	var lessons = config.get_value("settings","lessons",0)
	lesson_mask = lessons if lessons is int and lessons in range(32) else 0
	var version = int(config.get_value("storage", "version", 2))
	var width = int(config.get_value("storage", "slots", 0))
	if version > 4 or (version == 4 and (width not in [89,105,121,137,153,169,209] or width > DB.CARDS.size())):
		blocked = true
		last_issue = "存档版本不兼容，已保留原文件"
		return
	var saved = config.get_value("storage", "decks", [])
	if not (saved is Array) or saved.size() > LIMIT:
		blocked = true
		last_issue = "存档结构异常，已暂停写入"
		return
	if saved is Array:
		for d in saved:
			if d is Dictionary and d.get("counts") is Array and d.counts.size() in ([width] if version == 4 else [33, 41, 89]):
				while d.counts.size() < DB.CARDS.size():
					d.counts.append(0)
				if version < 4:
					DB.upgrade_counts(d.counts)
			else:
				blocked = true
				last_issue = "牌组长度异常，已保留存档并暂停写入"
				continue
			if (
				d is Dictionary
				and d.get("name") is String
				and not d.name.strip_edges().is_empty()
				and valid(d.get("counts", []))
			):
				var deck_data = make_deck(d.name, d.counts)
				if d.get("styles") is Dictionary: deck_data.styles=d.styles
				decks.append(deck_data)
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
	if version == 4:
		if config.get_value("storage", "custom", false):
			pick = DB.PRESETS + pick if pick >= 0 and pick < decks.size() else 3
		elif pick >= DB.PRESETS:
			pick = 3
	else:
		var base = 4 if version < 3 else 20
		if pick >= base:
			pick = DB.PRESETS + pick - base
	m.deck = pick if pick >= 0 and pick < DB.PRESETS + decks.size() else 3
	m.layout = clampi(int(config.get_value("settings", "layout", 1)), 0, 2)
	m.grid_level = clampi(int(config.get_value("settings", "grid", 1)), 0, 2)
	m.haste = bool(config.get_value("settings", "fast", false))
	m.quiet = bool(config.get_value("settings", "quiet", false))
	m.animals = bool(config.get_value("settings", "effects", true))
	var reduce = config.get_value("settings", "reduced_motion", false)
	reduced_motion = reduce is bool and reduce
	full = bool(config.get_value("settings", "full", false))
	volume = clampi(int(config.get_value("settings", "volume", 80)), 0, 100)
	var focus_option = config.get_value("audio","mute_unfocused",true)
	mute_unfocused = focus_option if focus_option is bool else true
	for group in mix:
		var gain = config.get_value("audio",group,100)
		mix[group] = clampi(gain,0,100) if gain is int else 100
	flash = clampi(int(config.get_value("settings", "flash", 2)), 0, 2)
	shake = clampi(int(config.get_value("settings", "shake", 2)), 0, 2)
	m.previous = int(config.get_value("settings", "previous", -1))
	if source==path: archive.clean(self)
	if m.previous < -1 or m.previous >= m.Game.THEMES.size():
		m.previous = -1
	if not blocked and not festival.is_empty(): seal_legacy(m)


# Store the entire unfinished enrollment alongside earlier withdrawals.
# The current year and all counters remain unchanged, even on a retry.
func seal_legacy(m):
	if festival.is_empty(): return true
	if blocked or not Archive.current(self): return false
	var old=classic
	var tour=festival
	classic=old.duplicate(true)
	classic.serial+=1
	classic.withdrawals.push_front({"year":year,"race":tour.race,"wins":tour.round,
		"run":tour.get("run",classic.serial),"sealed":tour})
	festival={}
	if save(m): return true
	festival=tour
	classic=old
	return false


func save(m):
	if blocked:
		return false
	if volatile_mode:
		return true
	var cfg = ConfigFile.new()
	cfg.set_value("storage", "version", 4)
	cfg.set_value("chronicle","opened",prologue_seen)
	cfg.set_value("chronicle","story",story_clear)
	cfg.set_value("chronicle","puzzles",puzzle_clear)
	cfg.set_value("chronicle","cups",cups)
	cfg.set_value("chronicle","year",year)
	cfg.set_value("chronicle","festival",festival)
	cfg.set_value("chronicle","classic",classic)
	cfg.set_value("chronicle","pilgrimage",saga)
	cfg.set_value("storage", "slots", DB.CARDS.size())
	cfg.set_value("storage", "custom", m.deck >= DB.PRESETS)
	cfg.set_value("storage", "decks", decks)
	cfg.set_value("heroes", "active", hero)
	cfg.set_value("heroes", "outfits", outfits)
	cfg.set_value("storage", "selected", m.deck - DB.PRESETS if m.deck >= DB.PRESETS else m.deck)
	var opts = {
		"layout": m.normal_layout if m.strategy != 0 and m.screen == "battle" else m.layout,
		"guide": guide_enabled,
		"guide_done": guide_done,
		"lessons": lesson_mask,
		"grid": m.grid_level,
		"fast": m.haste,
		"quiet": m.quiet,
		"effects": m.environment_enabled,
		"reduced_motion": reduced_motion,
		"full": full,
		"volume": volume,
		"flash": flash,
		"shake": shake,
		"previous": m.previous
	}
	cfg.set_value("audio","mute_unfocused",mute_unfocused)
	for key in mix:
		cfg.set_value("audio",key,mix[key])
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
		and check.get_value("settings","volume") == volume
		and check.get_value("settings","quiet") == m.quiet
		and check.get_value("settings","reduced_motion") == reduced_motion
		and check.get_value("settings","effects") == m.environment_enabled
		and check.get_value("audio","mute_unfocused") == mute_unfocused
		and mix.keys().all(func(k): return check.get_value("audio",k) == mix[k])
		and check.get_value("storage", "decks", null) == decks
		and check.get_value("storage", "selected", -1) == (m.deck - DB.PRESETS if m.deck >= DB.PRESETS else m.deck)
		and check.get_value("storage", "custom") == (m.deck >= DB.PRESETS)
		and check.get_value("storage", "slots") == DB.CARDS.size()
		and check.get_value("heroes", "outfits", null) == outfits
		and check.get_value("heroes", "active", -1) == hero
		and check.get_value("settings", "guide") == guide_enabled
		and check.get_value("settings", "guide_done") == guide_done
		and check.get_value("settings","lessons") == lesson_mask
		and check.get_value("chronicle","opened") == prologue_seen
		and check.get_value("chronicle","story") == story_clear
		and check.get_value("chronicle","puzzles") == puzzle_clear
		and check.get_value("chronicle","cups") == cups
		and check.get_value("chronicle","year") == year
		and check.get_value("chronicle","festival") == festival
		and check.get_value("chronicle","classic") == classic
		and check.get_value("chronicle","pilgrimage") == saga
	)
