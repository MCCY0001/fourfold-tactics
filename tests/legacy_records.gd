extends RefCounted
## Write historical fixtures in the exact storage format. The running game is read-only.
const DB=preload("res://data/cards.gd")

static func tour(race=6):
	var foes=range(8)
	foes.erase(race)
	return {"hp":13,"round":1,"choice":-1,"run":1,"race":race,"foes":foes.slice(0,5),
		"cards":DB.preset(DB.ROUTES[race][0],race).counts.duplicate()}

static func add(p,stage=0,won=true,race=6,rival=1,counts=[],run=1):
	if counts.is_empty(): counts=tour(race).cards
	var id=p.classic.serial+1
	var row={"id":id,"race":race,"rival":rival,"year":p.year,"stage":stage,"run":run,
		"realm":0,"tries":0,"wins":0,"pinned":false,"full":false,"won":won,"revision":id}
	var doc={"id":id,"attempts":[],"config":{"race":race,"rival":rival,"stage":stage,"year":p.year,
		"run":run,"counts":counts.duplicate(),"hp":20,"armor":0,"first":0},
		"result":{"stats":[{},{}],"cards":{},"feats":{},"rounds":9,"hp":[2,0],"win":won,
		"reason":"对局结束","timeline":[{"round":1,"text":"我方出牌"}],"baseline":{},"mulligan":[]}}
	if not put(p,id,"report",doc): return false
	p.classic.serial=id
	p.classic.rows.push_front(row)
	return true

static func put(p,id,kind,data):
	if p.volatile_mode:
		p.archive.ram[[id,kind]] = data.duplicate(true)
		return true
	var path = p.archive.file(p,id,kind)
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
	return ok and p.archive.read(p,id,kind)==data

static func remove(p,id,kind):
	if p.volatile_mode:
		p.archive.ram.erase([id,kind])
		return
	var path = p.archive.file(p,id,kind)
	if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
