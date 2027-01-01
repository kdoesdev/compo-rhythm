extends Node

@export var spec : SongSpec = null

var deltas : Array[float]
var sample_size : int = 4
var sample_idx : int = 0

var last_timing : float = 0

var offset_ms : float = 0

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("acknowledge_beat"):
		var new_delta : float = Conductor.attempt_events()
		if deltas.size() <= sample_idx:
			deltas.append(new_delta)
		else: deltas[sample_idx] = new_delta
		sample_idx = (sample_idx + 1) % sample_size
		
		var sum : float = 0
		for delta in deltas:
			sum += delta
		offset_ms = sum / sample_size

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	deltas.resize(sample_size)
	start_calibration()

func start_calibration():
	Conductor.setup(spec)
	Conductor.override_main_volume(-80)
	Conductor._play_song()
	
func finish_calibration():
	Conductor._stop_song()
	Conductor.override_main_volume(0)
	Conductor._reset()

func cancel():
	exit()

func accept():
	UserSettings.note_offset = offset_ms / 1000
	UserSettings.save()
	exit()
	
func exit():
	finish_calibration()
	queue_free()
