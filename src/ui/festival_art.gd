extends RefCounted
## Each row matches the packed sheet. IDs stay independent of discovery order
## and save schema. Underscored keys denote general-purpose reward artwork.
const ART=preload("res://assets/festival/regalia.png")
const WIDTH=14
const CELL=208
const IDS=[
	"lion","drum","fetters","_medal","_book","_champion","gear","fang","coal","clan","glass","wake","ghost","banner",
	"anchor","scroll","vow","marshal","kiln","rivet","lure","arrow","pact","ember","howl","charge","veil","crescent",
	"wing","scale","ferry","chime","salve","lens","stone","oil","sand","dust","rope","plume","torchpot","grove",
	"sleet","cinder","bell","castle","rail","beat","moon","chalice","casket","censer","reverse","wall","heat","hunt",
	"blood","mirror","frost","soul","torch","watch","trail","oath","join","white","light","cavalry","oldwall","boiler",
	"cast","thunder","pathfinder","quiver","range","beast","still","firebrand","pyre","drain","surge","rage","march","raid",
	"pinch","shimmer","silk","double","rime","blizzard","hatch","reserve","wick","harbor","whisper","lullaby","vigil","morning",
	"craft","sprint","accord","scout","sundown","stones","rescue","bannerlight","attune","shelter","parry","truce","valor","settle",
	"fern","floe","ash","lantern","fort","motor","canyon","ripples","warm","sheltercamp","wild","afterglow","redsong","convert",
	"redguard","revive","favor","wisdom","walker","crown","water","wash","reborn","clearheart","malice","hexmark","transfer","breakpin",
	"weight","scar","night","burden","ban","dusk","rust","snare","silence","debt","sorrow","chill","levy","seal",
	"toll","thirst","spent","greed","wither","hunger","erosion","forget","crack","abyss","lost","alone","tracks","lament",
	"fracture","thorns","permafrost","offering","dues","solitary","overheat","backbeat","shards","_chest","_empty","_scroll","_compass",
]
static var regions:Dictionary=build_regions()

static func build_regions():
	var boxes={}
	for i in IDS.size():
		var corner=Vector2(i%WIDTH,i/WIDTH)*CELL
		boxes[IDS[i]]=Rect2(corner,Vector2.ONE*CELL)
	return boxes

static func draw(h,id,p,w,tint=Color.WHITE):
	h.draw_texture_rect_region(ART,Rect2(p-Vector2.ONE*w*.5,Vector2.ONE*w),regions[id],tint)

# Read back the atlas once when the first relief is built. Reliefs only use
# the full-resolution layer.
static var pixels:Image
static func picture(id):
	if not pixels:
		pixels=ART.get_image()
		if pixels.is_compressed():pixels.decompress()
		pixels.clear_mipmaps()
	return pixels.get_region(Rect2i(regions[id]))
