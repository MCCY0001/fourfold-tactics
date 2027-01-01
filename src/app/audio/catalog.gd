extends RefCounted
## One catalog for all eight boards. The four equipment phases and 112 identity banks
## still use their original indices. A missing overlay never changes those ids.
const Takes = preload("res://src/app/audio/takes.gd")
const ROOT = "res://assets/audio/"
const SAMPLE = ROOT + "grove/"
const REGIONS = ROOT + "realms/"
const MAPS = ["forest","fjord","altar","ferry","capital","foundry","canyon","mirror"]
const RULES = ["grass","ice","fire","soul","flag","rail","drum","mirror"]
const Profiles = preload("res://src/app/audio/identities.gd")
const BUSES = {
	"Music":"Master", "Ambience":"Master", "Combat":"Master", "UI":"Master",
	"Voice":"Master", "Stinger":"Master", "Weapons":"Combat", "Spells":"Combat", "Units":"Combat"
}
const LEVELS = ["Music","Combat","Ambience","UI","Voice"]
const SCORE = {"hall":"covenant","forest":"old_road","pulse":"undertow","win":"return","loss":"farewell"}
const VARIANTS = {"tap":3, "draw":3, "play":3, "impact":3}
const LOCAL = ["bird0","bird1","bird2","cart","sign","drip"]
const CATEGORIES = {
	"UI":["tap","deal","card","draw","play","lift","cancel","refuse","charge","turn","turn0","turn1","rush","clasp"],
	"Weapons":["slash","chop","fracture","arrow","swing"],
	"Spells":["mark","pierce","ward","shatter","heal","spring","trap","magic","flame","ice","fox","mist","quake","leaves"],
	"Stinger":["victory","defeat","honour","face","unlock","banner","challenge"],
	"Ambience":LOCAL,
}
# One cooldown family can cover several source ids, e.g. a simultaneous rout.
# Explicitly separate real hits, defences, and loud one-off milestones.
const PRIORITY = {
	"detail":5, "idle":8, "tap":13, "select":16, "move":19, "draw":22, "work":23,
	"play":30, "wind":35, "cast":43, "release":51, "deploy":52, "loss":58,
	"armour":62, "shatter":72, "heal":60, "impact":63, "contact":65, "trap":65,
	"heavy":77, "forecast":67, "realm":72, "arrival":66, "protection":56,
	"curse":61,"chill":59, "repel":55, "land":49, "afterimage":48,
	"guard":66, "armour_crack":67, "step":12, "hurt_unit":39, "overgrow":71, "fatigue":78, "final":94,
	"turn_start":80, "stinger":92, "hurt":66, "end":91
}
const INTERVAL = {
	"tap":.065, "move":.095, "select":.090, "draw":.076, "work":.12,
	"loss":.12, "heavy":.14, "ward":.14, "shatter":.12, "impact":.09,
	"heal":.14, "armour":.105, "charge":.25, "overgrow":.3, "forecast":.4,
	"step":.14,"hurt_unit":.108,"land":.13,"repel":.13,"afterimage":.18,
	"realm":.19,"arrival":.18,"chill":.17,"curse":.18,"protection":.17,
	"grass":.25, "detail":1., "stinger":.4, "final":.6, "refuse":.28
}
const LIMIT = {"UI":3,"Combat":5,"Spells":4,"Weapons":4,"Units":4,"Ambience":2,"Stinger":1,"Voice":2}
var pcm := PackedByteArray()
var slices := {}


static func install():
	# Godot sends to the left. Add the parent before any of its children.
	for name in BUSES:
		if AudioServer.get_bus_index(name) < 0:
			var index = AudioServer.bus_count
			AudioServer.add_bus()
			AudioServer.set_bus_name(index,name)
			AudioServer.set_bus_send(index,BUSES[name])
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0,i) is AudioEffectHardLimiter:
			return
	var limiter = AudioEffectHardLimiter.new()
	limiter.ceiling_db = -2.0
	limiter.pre_gain_db = 0.
	limiter.release = .12
	AudioServer.add_bus_effect(0,limiter)


static func apply_levels(levels):
	for name in LEVELS + ["Stinger"]:
		var bus = AudioServer.get_bus_index(name)
		if bus < 0:
			continue
		var percent = levels.get("Music" if name == "Stinger" else name,100)
		AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(.0001,percent / 100.)))
		AudioServer.set_bus_mute(bus,percent <= 0)


static func place_details(index):
	if index==0:
		return LOCAL
	if index not in range(MAPS.size()):
		return []
	var keys=[]
	for j in 4:
		keys.append("spot%d_%d"%[index,j])
	return keys


static func stream(path):
	return load(path) if ResourceLoader.exists(path) else null


static func looped(path):
	var source = stream(path) as AudioStreamOggVorbis
	if source:
		source.loop = true
	return source


static func bus_for(key):
	if key.begins_with("cast"):
		return "Spells"
	if key.begins_with("spot"):
		return "Ambience"
	if key.begins_with("hurt_") or key.begins_with("step_"):
		return "Units"
	if key.begins_with("hurt") or key.begins_with("end"):
		return "Voice"
	for bus in CATEGORIES:
		if key in CATEGORIES[bus]:
			return bus
	return "Combat"


func attach(bank):
	pcm.clear()
	slices.clear()
	if not bank is AudioStreamWAV or bank.stereo or bank.mix_rate != Takes.RATE or bank.format != AudioStreamWAV.FORMAT_16_BITS:
		return false
	var data = bank.data
	if data.size() != 2 * Takes.TOTAL:
		return false
	var cursor = 0
	for pair in Takes.INDEX.values():
		if pair[0] != cursor or pair[1] <= 0:
			return false
		cursor += pair[1]
	if cursor != Takes.TOTAL:
		return false
	pcm = data
	return true


# The extra layers are short echoes of the same material as the action.
# Cache them along with ordinary slices, without duplicating the sound bank.
const EXTRA={"w171_equip": ["w17_equip", 171], "w171_wind": ["w17_wind", 171], "w171_release": ["w17_release", 171], "w171_contact": ["w17_contact", 171], "w181_equip": ["w39_equip", 181], "w181_wind": ["w39_wind", 181], "w181_release": ["w39_release", 181], "w181_contact": ["w39_contact", 181], "cast170": ["cast22", 170], "cast172": ["cast21", 172], "cast175": ["cast14", 175], "cast176": ["cast23", 176], "cast182": ["cast24", 182], "cast186": ["cast43", 186], "cast189": ["cast52", 189], "cast191": ["pierce", 191], "cast196": ["cast59", 196], "cast198": ["cast70", 198], "cast202": ["cast71", 202], "cast204": ["cast79", 204], "cast207": ["cast85", 207], "cast208": ["cast88", 208]}
func take(key):
	if slices.has(key):return slices[key]
	if key in EXTRA and not pcm.is_empty():
		var layer=take(EXTRA[key][0])
		if not layer:return null
		var mix=layer.duplicate()
		var src=layer.data
		var data=src.duplicate()
		var delay=470+int(EXTRA[key][1]-169)*41
		for i in range(delay,src.size()/2):
			var x=src.decode_s16(i*2)*.81+src.decode_s16((i-delay)*2)*.19
			data.encode_s16(i*2,roundi(x))
		mix.data=data
		if slices.size()>=32:slices.erase(slices.keys()[0])
		slices[key]=mix
		return mix
	if key not in Takes.INDEX or pcm.is_empty():
		return null
	if slices.has(key):
		return slices[key]
	var bounds = Takes.INDEX[key]
	var clip = AudioStreamWAV.new()
	clip.mix_rate = Takes.RATE
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.data = pcm.slice(2*bounds[0],2*(bounds[0]+bounds[1]))
	if slices.size() >= 32:
		slices.erase(slices.keys()[0])
	slices[key] = clip
	return clip


func clear():
	pcm.clear()
	slices.clear()
