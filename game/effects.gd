extends AudioStreamPlayer

var clips := {}


func _ready() -> void:
	# Short, non-musical feedback for interactions.
	for kind in ["wrong", "lost", "spark"]:
		var sample := AudioStreamWAV.new()
		sample.mix_rate = 22050
		sample.format = AudioStreamWAV.FORMAT_16_BITS
		var data := PackedByteArray()
		var frames := 6500 if kind == "lost" else 3300
		data.resize(frames * 2)
		var phase := 0.0
		for i in frames:
			var t := float(i) / frames
			var hz: float = 470 + 920*t if kind == "spark" else (330 - 240*t if kind == "lost" else 135)
			phase += TAU * hz / sample.mix_rate
			data.encode_s16(i*2, int(3800*sin(phase)*sin(PI*t)*(1-t)))
		sample.data = data
		clips[kind] = sample


func play_event(kind: String) -> void:
	stream = clips[kind]
	play()
