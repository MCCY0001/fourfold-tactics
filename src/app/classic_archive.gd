extends RefCounted
## The profile points to verified, immutable sidecars. Never replace a live report in-place.
const VERSION = 1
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
