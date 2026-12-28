extends RefCounted
## The two existing players never share a lane with combat. Busy deployments
## collapse into a single fresh line, and turn notices have short lifetimes.
const Catalog = preload("res://src/app/audio/catalog.gd")
const Lines = preload("res://data/troop_voices.gd")
const RANK = {"intro":100,"skill":80,"empty":70,"fullHand":50}
var queue := []
var reserve := {}
var last_loss = -10.
var last_soldier = -10.
var last_hero = -10.
var speaker = -1
var hero_side = -1
var priority = 0
var closed = false


func blocked(s):
	var g = s.get_parent()
	return closed or s.muted() or g.screen != "battle" or g.profile.mix.Voice == 0 or not s.speech


func clear(s):
	reserve.clear()
	queue.clear()
	last_loss = -10.
	last_soldier = -10.
	last_hero = -10.
	speaker = -1
	hero_side = -1
	priority = 0
	for p in [s.speech,s.troop_speech]:
		if p:
			p.stop()
			p.stream = null


func busy(s):
	return s.speech and (s.speech.playing or s.troop_speech.playing)


func allowed(g, id):
	if id < 0:
		return true
	for u in g.g.units.values():
		if u.id == id:
			return u.s == 0 or not g.visible_cover(u)
	return false


func hero(s, key, race, side = -1):
	if blocked(s) or key not in RANK or race not in range(8):
		return
	var game = s.get_parent()
	if side == 1 and game.visible_cover(game.g.heroes[1]):
		return
	var clip = s.clips.get(key + str(race))
	if not clip:
		return
	s.troop_speech.stop()
	speaker = -1
	if s.speech.playing and RANK[key] <= priority:
		return
	hero_side = side
	priority = RANK[key]
	last_hero = game.tick
	s.speech.stream = clip
	s.speech.volume_db = -1.
	s.speech.play()


func notice(s, key, side, delay, hand_size):
	if blocked(s) or key not in RANK or side not in [0,1]:
		return
	var game = s.get_parent()
	if game.g.winner >= 0 or (side == 1 and game.visible_cover(game.g.heroes[1])):
		return
	var now = game.tick
	for job in queue:
		if job.key == key and job.side == side and job.turn == game.g.turn:
			return
	var at = now + delay
	queue.append({"key":key,"side":side,"size":hand_size,"turn":game.g.turn,
		"at":at,"expires":at+1.45,"priority":RANK[key]})
	queue.sort_custom(func(a,b): return a.priority > b.priority)
	if queue.size()>3:
		queue.pop_back()


func soldier(s, k, fallen, id):
	if k in [55,93] and not s.in_forest:
		return
	if blocked(s) or k not in Lines.LINES or s.modal():
		return
	var g = s.get_parent()
	if g.g.winner >= 0 or not allowed(g,id) or (fallen and g.tick-last_loss<.38):
		return
	var path = Catalog.ROOT+"troops/%d_%s.ogg"%[k,"out" if fallen else "in"]
	if not ResourceLoader.exists(path):
		return
	if fallen:
		last_loss = g.tick
	# A death takes precedence over a routine deployment in the same batch.
	if not reserve.is_empty() and reserve.fallen and not fallen:
		return
	reserve = {"path":path,"expires":g.tick+.82,"id":id,"fallen":fallen,"turn":g.g.turn}
	update(s,false)


func update(s, paused):
	if blocked(s):
		if busy(s) or not queue.is_empty() or not reserve.is_empty():
			clear(s)
		return
	var game=s.get_parent()
	var now=game.tick
	for p in [s.speech,s.troop_speech]:
		if p.stream_paused != paused:
			p.stream_paused = paused
	if paused:
		return
	if speaker >= 0 and not allowed(game,speaker):
		s.troop_speech.stop()
		speaker = -1
	if hero_side==1 and game.visible_cover(game.g.heroes[1]):
		s.speech.stop()
		hero_side=-1
	for i in range(queue.size()-1,-1,-1):
		var job = queue[i]
		if job.turn != game.g.turn or now > job.expires or (job.side == 1 and game.visible_cover(game.g.heroes[1])):
			queue.remove_at(i)
		elif job.size>=0 and job.size != game.g.players[job.side].hand.size():
			queue.remove_at(i)
	if not reserve.is_empty() and (now>reserve.expires or reserve.turn != game.g.turn or not allowed(game,reserve.id)):
		reserve.clear()
	if game.g.winner >= 0:
		queue.clear()
		reserve.clear()
		return
	for i in queue.size():
		var job = queue[i]
		if now >= job.at:
			if s.speech.playing and priority>=job.priority:
				return
			queue.remove_at(i)
			hero(s,job.key,game.g.heroes[job.side].race,job.side)
			return
	if not reserve.is_empty() and not busy(s) and queue.is_empty() and now-last_soldier>=1.65 and now-last_hero>.4:
		s.troop_speech.stream = Catalog.stream(reserve.path)
		speaker=reserve.id
		reserve.clear()
		if s.troop_speech.stream:
			last_soldier=now
			s.troop_speech.volume_db=-2.5
			s.troop_speech.play()
