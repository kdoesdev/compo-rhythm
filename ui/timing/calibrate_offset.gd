extends Node

@export var spec : SongSpec = null

var deltas : Array[float]
var sample_size : int = 8
var sample_idx : int = 0

var last_timing : float = 0

var offset_ms : float = 0

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("acknowledge_beat"):
		deltas[sample_idx] = Conductor.attempt_events()
		sample_idx = (sample_idx + 1) % sample_size
		
		var sum : float = 0
		for delta in deltas:
			sum += delta
		offset_ms = sum / sample_size

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	deltas.resize(8)
	# Conductor.event_finished.connect(event_finished)
	start_calibration()

func start_calibration():
	Conductor.setup(spec)
	Conductor._play_song()
	
func finish_calibration():
	Conductor._stop_song()
	Conductor._reset()
	
# func event_finished(event : BeatEvent, result : RuleSet.EventResult, delta : float):
# 	if event.time == last_timing:
# 		return
# 	last_timing = event.time
# 	offset_ms = delta

func _exit_tree() -> void:
	finish_calibration()
