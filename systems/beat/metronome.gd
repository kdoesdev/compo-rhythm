extends AudioStreamPlayer

class_name Metronome

var _playing: bool = false
var _last_beat: float = -17  # 16 beat count-in


func _process(_delta: float) -> void:
	if not Conductor.playing || Conductor.main_track.volume_db <= -80:
		return

	# Note that this implementation is flawed since every tick is rounded to the
	# next mix window (~11ms at the default 44100 Hz mix rate) due to Godot's
	# audio mix buffer. Precise audio scheduling is requested in
	# https://github.com/godotengine/godot-proposals/issues/1151.
	var time : float = Conductor.get_current_time() + (Conductor.get_audio_server_latency_ms() / 1000)
	var curr_beat : float = time * Conductor.get_bpm() / 60
	if floor(curr_beat) > floor(_last_beat):
		play()
	_last_beat = curr_beat
