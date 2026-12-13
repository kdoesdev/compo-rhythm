extends AudioStreamPlayer

class_name Metronome

var _playing: bool = false
var _last_beat: float = -17  # 16 beat count-in
var _cached_latency: float = AudioServer.get_output_latency()


func _process(_delta: float) -> void:
	if Main._game_state != Main.GameState.PLAY:
		return

	# Note that this implementation is flawed since every tick is rounded to the
	# next mix window (~11ms at the default 44100 Hz mix rate) due to Godot's
	# audio mix buffer. Precise audio scheduling is requested in
	# https://github.com/godotengine/godot-proposals/issues/1151.
	var time : float = Conductor.get_current_time() + (_cached_latency / 1000)
	var curr_beat : float = time * Conductor.bpm / 60
	if floor(curr_beat) > floor(_last_beat):
		play()
	_last_beat = curr_beat
