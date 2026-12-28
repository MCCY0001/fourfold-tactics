extends RefCounted
## Continuous air, the right-bank spillway, and widely spaced spot cues.
## Project real world anchors into the board view, then damp the listening
## position. No unit or hidden gameplay data enters the detail scheduler.
const Catalog = preload("res://src/app/audio/catalog.gd")
const FALLS = Vector3(5.9,.76,-1.75)
const SOURCES = {
	"bird0": Vector3(-5.8,2.6,-1.3), "bird1": Vector3(-3.2,2.,-5.2),
	"bird2": Vector3(2.7,1.9,-4.9), "cart":Vector3(4.8,.1,-2.3),
	"sign":Vector3(-5.3,1.2,.8), "drip":FALLS
}
var rng := RandomNumberGenerator.new()
var air
var weir
var gain = 0.
var active = false
var countdown = 0.
var previous = -1


func _init():
	rng.randomize()


func start(s):
	active = true
	countdown = rng.randf_range(1.,2.1)
	previous = -1
	if not air:
		air = s.player()
		weir = s.player(true)
		air.bus = "Ambience"
		weir.bus = "Ambience"
		air.stream = Catalog.looped(Catalog.SAMPLE+"canopy.ogg")
		weir.stream = Catalog.looped(Catalog.SAMPLE+"weir.ogg")
	for p in [air,weir]:
		if p.stream and not p.playing:
			p.volume_linear=0.
			p.play()


func set_paused(value):
	if air:
		air.stream_paused = value
		weir.stream_paused = value


func update(s, dt, duck, modal):
	if not air:
		return
	var m = s.get_parent()
	var viewing = m.scenic or (m.intro.active and m.intro.age<0.)
	var target = .48 if viewing else .235
	if modal:
		target *= .63
	gain = move_toward(gain,target if active else 0.,dt*.54)
	if not active and gain<=0.:
		clear()
		return
	var projected = s.screen_point(FALLS)
	weir.position = weir.position.lerp(projected,1.-exp(-dt*3.))
	var distance = clampf(weir.position.distance_to(Vector2(800,450))/760.,0.,1.)
	air.volume_linear = gain*duck
	weir.volume_linear = gain*duck*lerpf(.89,.62,distance)
	if not active or modal or m.profile.mix.Ambience<=0:
		return
	countdown -= dt
	if countdown<=0.:
		var count = Catalog.LOCAL.size()
		var i = rng.randi_range(0,count-1 if previous<0 else count-2)
		if previous>=0 and i>=previous:
			i+=1
		if previous<0:
			i = rng.randi_range(0,1)
		previous=i
		countdown = rng.randf_range(8.5,18.)
		var key = Catalog.LOCAL[i]
		# Ordinary ambience cannot impersonate the two-note preview signal.
		s.spot(key,SOURCES[key],-11. if viewing else -17.)


func clear():
	if air:
		for p in [air,weir]:
			p.stop()
			p.stream = null
			p.queue_free()
	air = null
	weir = null
	active = false
	gain = 0.
