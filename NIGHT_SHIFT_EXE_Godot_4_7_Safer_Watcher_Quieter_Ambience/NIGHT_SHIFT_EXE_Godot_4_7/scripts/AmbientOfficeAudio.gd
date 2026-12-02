extends AudioStreamPlayer
## Quiet continuous ventilation, fan and monitor-electronics room tone.

@export var ambient_volume_db: float = -36.0

func _ready() -> void:
	var stream := load("res://assets/audio/office_ambience.wav") as AudioStreamWAV
	if stream == null:
		return
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = stream.data.size() / 4
	stream.mix_rate = 22050
	stream.stereo = true
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.data = stream.data
	self.stream = stream
	volume_db = ambient_volume_db
	autoplay = true
	play()
