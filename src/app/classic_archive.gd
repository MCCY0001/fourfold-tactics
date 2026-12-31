extends RefCounted
## The profile points to verified, immutable sidecars. Never replace a live report in-place.
const Mastery = preload("res://data/classic_mastery.gd")
const VERSION = 1
const KEEP = 5
var ram = {}
var issue = ""

static func fresh():
	return {"version":VERSION,"serial":0,"rows":[],"progress":{},"withdrawals":[]}

static func valid(book):
	if not book is Dictionary or book.get("version")!=VERSION or not book.get("serial") is int or not book.get("rows") is Array or not book.get("progress") is Dictionary: return false
	if not book.get("withdrawals") is Array or book.serial<0: return false
	var ids = {}
	for id in book.progress:
		if id not in range(24) or not book.progress[id] is Dictionary or book.progress[id].get("level") not in [1,2]: return false
		if not book.progress[id].get("origin") is int: return false
	for r in book.rows:
		if not r is Dictionary or not r.has_all(["id","revision","year","run","race","rival","won","stage","pinned","full","tries","wins","realm"]): return false
		if r.race not in range(8) or r.rival not in range(8) or r.realm not in range(8) or r.stage not in range(3): return false
		for field in ["id","revision","year","run","tries","wins"]:
			if not r[field] is int or r[field]<0: return false
		if r.id<1 or r.id in ids or r.revision<r.id or r.revision>book.serial: return false
		if not r.full is bool or not r.pinned is bool or not r.won is bool: return false
		if (r.pinned and not r.full) or (r.won and r.full) or r.wins>r.tries: return false
		ids[r.id] = true
	return true

# A crash can leave files from a yet unpublished revision. Only remove exact
# archive filenames from this profile after its index has passed validation.
func clean(p):
	if p.blocked or p.volatile_mode: return
	var dir = DirAccess.open(p.path+".classic")
	if not dir: return
	var referenced = {}
	for row in p.classic.rows:
		referenced[str(row.revision)+".report"] = true
		if row.full: referenced[str(row.id)+".turns"] = true
	for name in dir.get_files():
		if name in referenced or name.get_slice_count(".")!=2: continue
		var stem = name.get_slice(".",0)
		if not stem.is_valid_int() or str(int(stem))!=stem: continue
		if name.get_extension() in ["report","turns"]: dir.remove(name)

static func current(p):
	if p.volatile_mode: return true
	if p.blocked: return false
	if not FileAccess.file_exists(p.path): return p.classic.serial==0
	var cfg = ConfigFile.new()
	if cfg.load(p.path)!=OK: return false
	var stored = cfg.get_value("chronicle","classic",fresh())
	return stored is Dictionary and stored.get("serial")==p.classic.serial

func withdraw(m):
	var p = m.profile
	var t = p.festival
	if t.is_empty() or not current(p): return false
	var old = p.classic
	p.classic = old.duplicate(true)
	p.classic.serial += 1
	p.classic.withdrawals.push_front({"year":p.year,"race":t.race,"wins":t.round,"run":t.get("run",p.classic.serial)})
	p.festival = {}
	p.year += 1
	if m.save_options(): return true
	p.festival = t
	p.year -= 1
	p.classic = old
	return false

static func file(p, id, kind):
	return p.path+".classic/"+str(int(id))+"."+kind

func read(p,id,kind):
	if p.volatile_mode: return ram.get([id,kind],{}).duplicate(true)
	var f = FileAccess.open(file(p,id,kind),FileAccess.READ)
	if not f or f.get_length()<12: return {}
	var size = f.get_32()
	if size!=f.get_length()-12: return {}
	var checksum = f.get_64()
	var data = f.get_buffer(size)
	f.close()
	if hash(data)!=checksum: return {}
	var obj = bytes_to_var(data)
	return obj if obj is Dictionary else {}

func put(p,id,kind,data):
	if p.volatile_mode:
		ram[[id,kind]] = data.duplicate(true)
		return true
	var path = file(p,id,kind)
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir())!=OK: return false
	var f = FileAccess.open(path,FileAccess.WRITE)
	if not f: return false
	var bytes = var_to_bytes(data)
	f.store_32(bytes.size())
	f.store_64(hash(bytes))
	f.store_buffer(bytes)
	f.flush()
	var ok = f.get_error()==OK
	f.close()
	return ok and read(p,id,kind)==data

func remove(p,id,kind):
	if p.volatile_mode:
		ram.erase([id,kind])
		return
	var path = file(p,id,kind)
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)

static func find_row(p,id):
	for row in p.classic.rows:
		if row.id==id: return row
	return {}

func report(p,id):
	var row = find_row(p,id)
	if row.is_empty(): return {}
	var d = read(p,row.revision,"report")
	if d.get("id")!=id or not d.get("config") is Dictionary or not d.get("result") is Dictionary: return {}
	if not d.get("attempts") is Array or not d.result.has_all(["stats","cards","feats","rounds","hp","timeline","baseline","win"]): return {}
	if not d.config.has_all(["race","rival","stage","year","counts","hp","armor","first"]): return {}
	for key in ["race","rival","year","stage"]:
		if d.config[key]!=row[key]: return {}
	if d.result.win!=row.won or d.result.stats.size()!=2 or d.result.hp.size()!=2: return {}
	return d

func store_index(m, old):
	var p = m.profile
	var stale = []
	var losses = 0
	for row in p.classic.rows:
		if row.won: continue
		losses += 1
		if row.full and losses>KEEP and not row.pinned:
			stale.append(row.id)
			row.full = false
	if not m.save_options():
		p.classic = old
		issue = p.last_issue
		return false
	for id in stale: remove(p,id,"turns")
	return true

func pin(m,id):
	var p = m.profile
	var old = p.classic
	var row = find_row(p,id)
	if not row.get("full",false) or not current(p): return false
	p.classic = old.duplicate(true)
	p.classic.serial += 1
	find_row(p,id).pinned = not row.pinned
	return store_index(m,old)

func commit(m,session,without_turns=false):
	var p = m.profile
	issue = ""
	var old = p.classic
	if session.committed: return true
	if p.blocked:
		issue = "当前存档不可写，请检查存档"
		return false
	if session.expected!=old.serial or not current(p):
		issue = "战纪已更新，请重新打开战报"
		return false
	var rev = old.serial+1
	var practice = session.practice
	var result = session.result
	var id = session.source if practice else rev
	var doc
	var previous = 0
	var row
	if practice:
		doc = report(p,id)
		if doc.is_empty():
			issue = "原战报暂时不可用"
			return false
		row = find_row(p,id).duplicate(true)
		previous = row.revision
		row.tries += 1
		row.wins += int(result.win)
		var summary = result.duplicate(true)
		summary.erase("timeline")
		summary.erase("cards")
		summary.revision = rev
		summary.number = row.tries
		summary.start = session.start_round
		summary.counts = session.counts.duplicate()
		summary.changed = session.counts!=doc.config.counts
		doc.attempts.push_front(summary)
		if doc.attempts.size()>KEEP: doc.attempts.pop_back()
	else:
		var cfg = session.config
		var full = not result.win and not without_turns
		if full and not put(p,id,"turns",session.frames):
			issue = "回合记录写入失败"
			return false
		row = {"id":id,"race":cfg.race,"rival":cfg.rival,"year":cfg.year,"stage":cfg.stage,
			"run":cfg.run,"realm":cfg.realm,"tries":0,"wins":0,"pinned":false,"full":full,"won":result.win}
		doc = {"id":id,"config":cfg.duplicate(true),"result":result.duplicate(true),"attempts":[]}
	row.revision = rev
	if not put(p,rev,"report",doc):
		issue = "战报写入失败"
		return false
	p.classic = old.duplicate(true)
	p.classic.serial = rev
	if practice:
		p.classic.rows[p.classic.rows.find(find_row(p,id))] = row
	else:
		p.classic.rows.push_front(row)
	session.earned = Mastery.advance(p.classic.progress,result.feats,practice,rev)
	for badge in session.earned: p.classic.progress[badge].origin = id
	if not store_index(m,old):
		session.earned.clear()
		return false
	session.committed = true
	session.source = id
	if previous: remove(p,previous,"report")
	return true
