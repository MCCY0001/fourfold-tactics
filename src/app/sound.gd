extends Node
var notes = []
var channels = []
var current = 0


func _ready():
	if DisplayServer.get_name() == "headless":
		return
	for j in 3:
		var player = AudioStreamPlayer.new()
		add_child(player)
		channels.append(player)
	for melody in [[588], [392, 523, 659], [523, 784], [128, 64], [523, 659, 784, 1046], [392, 330, 261]]:
		var audio = AudioStreamWAV.new()
		audio.mix_rate = 22050
		audio.format = AudioStreamWAV.FORMAT_16_BITS
		var data = PackedByteArray()
		var span = 1700 if melody.size() == 1 else 2360
		for f in melody:
			for i in span:
				var t = float(i) / 22050
				var a = sin(TAU * t * f) + 0.26 * sin(TAU * t * f * 2)
				var s = clampi(
					int(a * 6200 * minf(i / 80.0, 1.0) * pow(1.0 - float(i) / span, 1.65)), -32768, 32767
				)
				data.append(s & 255)
				data.append((s >> 8) & 255)
		audio.data = data
		notes.append(audio)


func play_note(i):
	if channels.is_empty():
		return
	var player = channels[current]
	current = (current + 1) % channels.size()
	player.stop()
	player.stream = notes[i]
	player.play()


func release_audio():
	for player in channels:
		player.stop()
		player.stream = null
	channels.clear()
	notes.clear()
