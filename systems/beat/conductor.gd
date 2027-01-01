extends Node

@onready var main_track : AudioStreamPlayer = $MainTrack
@onready var sound_hit_player : AudioStreamPlayer = $EventResultSound
@export var sound_missed : AudioStreamWAV = null

var player : SongPlayer = null
var playing : bool = false

func get_section_idx() -> int:
	return player._section_index

var bpm

signal song_started
signal time_changed(new_time : float, delta_seconds : float)
signal section_changed(new_section : String, section_index : int)
signal event_added(event : BeatEvent)
signal event_finished(event : BeatEvent, result : RuleSet.EventResult, delta : float)

class EventTiming:
	func update_telegraph(alpha : float, raw_ms : float):
		for event in events:
			event.telegraph_alpha = alpha
			event.telegraph_alpha_beat = RuleSet.telegraph_beat_curve.sample(raw_ms)
		
	func update_status(new_status : RuleSet.WindowStatus):
		_status = new_status
		for event in events:
			event.update.emit(event, _status)
	var _status : RuleSet.WindowStatus = RuleSet.WindowStatus.CLOSED
	var events : Array[BeatEvent] = []

# all events that have been queued up [time][events]
var _timings : Dictionary[float, EventTiming]


var _cached_latency: float = AudioServer.get_output_latency()

func _ready():
	
	Main.state_changed.connect(_main_state_changed)

func _main_state_changed(new_state : MainGame.GameState):
	match new_state:
		MainGame.GameState.SETUP:
			await get_tree().create_timer(1.0).timeout
			if player:
				Main.ready_to_play()
		MainGame.GameState.PLAY:
			_play_song()
		MainGame.GameState.FINISH:
			_stop_song()

func _process(_delta: float) -> void:
	process_beat()

func setup(new_spec : SongSpec):

	print("note_offset: ", UserSettings.note_offset)

	var stream_synced := AudioStreamSynchronized.new()
	stream_synced.stream_count = new_spec.layers.size() + 1
	
	stream_synced.set_sync_stream(0, new_spec.base_track)
	
	for i in new_spec.layers:
		stream_synced.set_sync_stream(i, new_spec.layers[i])
		stream_synced.set_sync_stream_volume(i, -80)
	
	main_track.stream = stream_synced
	
	if player:
		player.queue_free()
	
	player = SongPlayer.new()
	player.init(new_spec, main_track)
	add_child(player)
	
	player.section_changed.connect(_on_section_changed)
	player.time_changed.connect(_on_time_changed)
	
func _play_song():
	player.note_offset = UserSettings.note_offset
	player.play()
	playing = true
	song_started.emit()

func _stop_song():
	playing = false
	player.pause()
	_timings.clear()
	player.stop()

func override_main_volume(new_db : float):
	main_track.volume_db = new_db

func unlock_section(section : int):
	# Currently only the next section is supported for unlock
	assert(section == player._section_index + 1)

	player.want_next_section = true

func _on_section_changed(new_section : String, section_index : int):
	section_changed.emit(new_section, section_index)
	
func _on_time_changed(new_time : float, delta_seconds : float):
	update_beat_timings(delta_seconds)
	time_changed.emit(new_time, delta_seconds)

func _reset():
	player.queue_free()

func get_note_delta_seconds(delta : int) -> float:
	return delta * player.get_microseconds_per_tick() / 1000000.0

func get_queued_events() -> Dictionary[float, EventTiming]:
	return _timings
	
func get_current_time() -> float:
	return player.get_current_time()
	
func get_notes_in_range(start_time : float, end_time : float) -> Array[Variant]:
	return player.get_notes_in_range(start_time, end_time)

# The timing track is an updatable list of ACTIVE beat events
func add_event(event: BeatEvent):
	_timings.get_or_add(event.time, EventTiming.new())
	_timings[event.time].events.append(event)
	event_added.emit(event)

func add_event_to_track(timing : float, new_note : Variant) -> BeatEvent:

	if player.get_state() == 2 || player.get_current_time() <= 0:
		return
	var event : BeatEvent = BeatEvent.create(timing, new_note)
	add_event(event)
	return event

func attempt_events() -> float:
	var delta : float = 0
	for timing in _timings:
		delta = get_time_diff_ms(timing)
		if _timings[timing]._status != RuleSet.WindowStatus.OPEN:
			continue
		var timing_result : RuleSet.EventResult = get_timing_result(timing)
		for beat_event in _timings.get(timing).events as Array[BeatEvent]:
			_finish_event(beat_event, timing, timing_result, delta)
			
			#var track_name : String = Conductor.track_names.get(beat_event.note['track'])
			#var sound : AudioStreamWAV = load("res://sound/songs/" + track_name + ".wav")
			#var player : AudioStreamPlayer = AudioStreamPlayer.new()
			#add_child(player)
			#player.stream = sound
			#player.finished.connect(player.queue_free)
			
			var new_note : Variant = beat_event.note
			var layer := int(new_note['track'])
			
			match timing_result:
				RuleSet.EventResult.PERFECT:
					sound_hit_player.play()
					if new_note['note'] == 0:
						player.try_fx(layer)
				RuleSet.EventResult.GOOD:
					sound_hit_player.play()
					if new_note['note'] == 0:
						player.try_fx(layer)
				RuleSet.EventResult.MISSED:
					sound_hit_player.play()
					player.duck_fx(layer)
	return delta

func process_beat():
	for timing in _timings:
		
		var delta_raw : float = get_time_diff_ms_raw(timing)
		var delta_signed : float = get_time_diff_ms(timing)
		var delta : float = abs(delta_signed)
		var new_status : RuleSet.WindowStatus = get_beat_status_from_ms(delta)
		
		var event_timing := _timings[timing]
		var alpha : float = RuleSet.telegraph_curve.sample(delta_raw - (get_audio_server_latency_ms() * 1000 + (get_process_delta_time() + UserSettings.note_offset) * 1000))
		event_timing.update_telegraph(alpha, delta_raw - get_audio_server_latency_ms() * 1000 + (get_process_delta_time() + UserSettings.note_offset) * 1000)
		
		if event_timing._status == new_status:
			continue
		
		event_timing.update_status(new_status)
		if (new_status == RuleSet.WindowStatus.CLOSED && delta_signed < 0):
			for event in event_timing.events:
				_finish_event(event, timing, RuleSet.EventResult.MISSED, delta_signed)
				#sound_hit_player.stream = sound_missed

func get_timing_result(timing : float) -> RuleSet.EventResult:
	var time_diff_ms : float = abs(get_time_diff_ms(timing))
	for timing_window in RuleSet.timing_windows_ms:
		if time_diff_ms <= timing_window:
			return RuleSet.timing_windows_ms[timing_window]
		
	return RuleSet.EventResult.MAX

func get_beat_status(event_beat : float) -> RuleSet.WindowStatus:
	var time_diff_ms : float = get_time_diff_ms(event_beat)
	return get_beat_status_from_ms(time_diff_ms)

func get_time_diff_ms(event_beat: float) -> float:
	return (event_beat - player.get_current_time() - AudioServer.get_time_since_last_mix()) * 1000 - get_audio_server_latency_ms() 
func get_time_diff_ms_raw(event_beat: float) -> float:
	return (event_beat - player.get_current_time()) * 1000

func get_beat_status_from_ms(time_diff_ms : float) -> RuleSet.WindowStatus:
	if abs(time_diff_ms) <= RuleSet.window_open_ms:
		return RuleSet.WindowStatus.OPEN
	
	# approaching is from one direction
	if time_diff_ms <= 0 && abs(time_diff_ms) <= RuleSet.window_approaching_ms:
		return RuleSet.WindowStatus.APPROACHING
		
	return RuleSet.WindowStatus.CLOSED

func update_beat_timings(delta : float):
	for time in _timings.keys():
		var new_time : float = time + delta
		var beat_events : EventTiming = _timings[time]
		for event in beat_events.events:
			event.time = new_time
		var timing : EventTiming = _timings[time]
		_timings.erase(time)
		_timings.get_or_add(new_time, timing)
	
func _finish_event(event : BeatEvent, timing : float, timing_result : RuleSet.EventResult, delta : float):
	event.result.emit(event, timing_result, delta)
	event_finished.emit(event, timing_result, delta)
	_timings.erase(timing)


func get_bpm() -> float:
	return player.bpm

func get_audio_server_latency_ms() -> float:
	return _cached_latency
