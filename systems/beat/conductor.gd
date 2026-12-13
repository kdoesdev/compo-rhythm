extends Node

@onready var main_track : AudioStreamPlayer = $MainTrack
@onready var sound_hit_player : AudioStreamPlayer = $EventResultSound
@export var sound_missed : AudioStreamWAV = null

@export var song_spec : SongSpec = null

var player : SongPlayer = null

func get_section_idx() -> int:
	return _section_index

var want_next_section : bool = false

# [track, fx_stack_count]
var track_fx : Dictionary[int, int]
var wants_fx : Dictionary[int, bool]

# [name, time]
var section_times : Dictionary[StringName, int]

var track_names : Dictionary[int, String]

var _current_section_start : int = 0
var _current_section : StringName
var _section_index : int = 0

signal song_started
signal time_changed(new_time : float, delta_seconds : float)
signal section_changed(new_section : String, section_index : int)
signal event_added(event : BeatEvent)
signal event_finished(event : BeatEvent, result : RuleSet.EventResult, delta : float)

class EventTiming:
	func update_telegraph(alpha : float, raw_ms : float):
		for event in events:
			event.telegraph_alpha = alpha
			event.telegraph_alpha_raw = 1 - (raw_ms / 1000)
		
	func update_status(new_status : RuleSet.WindowStatus):
		_status = new_status
		for event in events:
			event.update.emit(event, _status)
	var _status : RuleSet.WindowStatus = RuleSet.WindowStatus.CLOSED
	var events : Array[BeatEvent] = []

# all events that have been queued up [time][events]
var _timings : Dictionary[float, EventTiming]

var bpm : float
var time_signature : Vector2

func _ready():
	
	Main.state_changed.connect(_main_state_changed)

func _main_state_changed(new_state : MainGame.GameState):
	match new_state:
		MainGame.GameState.SETUP:
			await get_tree().create_timer(1.0).timeout
			if player:
				Main.ready_to_play()
		MainGame.GameState.PLAY:
			player.play()
			song_started.emit()
		MainGame.GameState.FINISH:
			player.pause()
			player.stop()



func _process(_delta: float) -> void:
	process_beat()


func setup(new_spec : SongSpec):
	
	song_spec = new_spec
	
	if player:
		player.queue_free()
	
	player = SongPlayer.new()
	player.init(new_spec)
	add_child(player)
	
	player.midi = song_spec.midi
	
	var stream_synced := AudioStreamSynchronized.new()
	stream_synced.stream_count = song_spec.layers.size() + 1
	
	stream_synced.set_sync_stream(0, song_spec.base_track)
	
	for i in song_spec.layers:
		stream_synced.set_sync_stream(i, song_spec.layers[i])
		stream_synced.set_sync_stream_volume(i, -80)
	
	main_track.stream = stream_synced
	
	assert(player.midi.format == 1)
	
	if player.midi.format != 1:
		return

	var section_time : int = 0
	var found_signature = false
	for track in player.midi.get_tracks():
		# first track contains song meta
		# set the tempo (plugin currently fails to do this for you)
		if track['events'][0]['track'] == 0:
			for event in track["events"]:
				var event_subtype : int = event['subtype']
				match event_subtype:
					81:
						player.midi.set_tempo(event['data'])
					6:
						var delta : int = event['delta']
						section_time += delta
						section_times.get_or_add(event['data'], section_time)
					88:
						var delta : int = event['delta']
						section_time += delta
						if !found_signature:
							found_signature = true
							_signature_event(event)
			continue
		
			# Note events won't contain the track name
			# So match it to the track number in advance
			var track_meta = track["events"][0]
			if track_meta["type"] == "meta":
				track_names.get_or_add(track_meta["track"], track_meta["data"])
				track_fx.get_or_add(track_meta["track"], 0)
				wants_fx.get_or_add(track_meta["track"], false)
			
	
	bpm = 60000000.0/player.midi.tempo
	bpm = ceil(bpm) if is_equal_approx(bpm, ceil(bpm)) else bpm
	print(time_signature)
	

	# link the AudioStreamPlayer in your scene
	# that contains the music associated with the midi
	# NOTE: this must be an array, you can link multiple ASPs or one as
	# shown below and they will all sync with playback of the MIDI
	player.link_audio_stream_player([main_track])

	player.note.connect(note_event)
	player.meta.connect(meta_event)
	
func _reset():
	pass

func meta_event(event, _track):
	
	match event['subtype']:
		6:
			_marker_event(event)
		88:
			_signature_event(event)
			
func _signature_event(event : Variant):
	var data = event['data']
	var numerator : int = data['numerator']
	var denominator : int = data['denominator']
	time_signature = Vector2(numerator, denominator)

	
			
func _marker_event(event : Variant):
	if event['subtype'] != 6:
		assert(false)
		return
	var marker_name : StringName = event['data']
	
	if marker_name.contains('Section'):
		
		# scenario: resetting to previous section start immediatly triggers its marker
		if marker_name == _current_section:
			return
		 
		var delta : int = event['delta']
		
		if _section_index == 0:
			want_next_section = true
			
		# TODO: fix bug where seeking back in time retriggers markers older than that time
		if _current_section && section_times[marker_name] <= section_times[_current_section]:
			return
		
		if want_next_section:
			_current_section = marker_name
			_current_section_start = section_times[_current_section]
			_section_index += 1
			section_changed.emit(_current_section, _section_index)
			want_next_section = false
			print("next section delta: " + str(delta))
			print("next section time: " + str(_current_section_start + delta))
		else:
			var seconds_per_tick : float = float(player.midi.tempo) / player.midi.division / 1000000.0;
			var prev_time : float = float(_current_section_start) * seconds_per_tick
			
			print("setting time: " + str(prev_time) + ", section : " +  _current_section, ", index: ", _section_index)
			var delta_seconds : float = delta * seconds_per_tick
			update_beat_timings(-delta_seconds)
			time_changed.emit(prev_time, -delta_seconds)
			main_track.seek(prev_time)
			player.set_current_time(prev_time)

func note_event(event, _track):
	var new_note : int = event['note']
	var layer := int(event['track'])
	
	if new_note == 0 && event['subtype'] == MIDI_MESSAGE_NOTE_OFF:
		
		pop_fx(layer)
		return
	else: queue_fx(layer)
	
	#var player : AudioStreamPlayer = AudioStreamPlayer.new()
	#add_child(player)
	#player.stream = sound
	#player.play()
	#player.finished.connect(player.queue_free)

	# print("[Track: " + str(_track) + "] Note played: " + str(event['note'] ))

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

func attempt_events():
	for timing in _timings:
		if _timings[timing]._status != RuleSet.WindowStatus.OPEN:
			continue
			
		var timing_result : RuleSet.EventResult = get_timing_result(timing)
		for beat_event in _timings.get(timing).events as Array[BeatEvent]:
			_finish_event(beat_event, timing, timing_result)
			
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
						try_fx(layer)
				RuleSet.EventResult.GOOD:
					sound_hit_player.play()
					if new_note['note'] == 0:
						try_fx(layer)
				RuleSet.EventResult.MISSED:
					sound_hit_player.play()
					duck_fx(layer)
					

func process_beat():
	for timing in _timings:
		
		var time_diff_ms_raw : float = get_time_diff_ms(timing)
		var time_diff_ms : float = abs(time_diff_ms_raw)
		var new_status : RuleSet.WindowStatus = get_beat_status_from_ms(time_diff_ms)
		
		var event_timing := _timings[timing]
		var alpha : float = RuleSet.telegraph_curve.sample(time_diff_ms)
		event_timing.update_telegraph(alpha, time_diff_ms_raw)
		
		if event_timing._status == new_status:
			continue
		
		event_timing.update_status(new_status)
		if (new_status == RuleSet.WindowStatus.CLOSED && time_diff_ms > 0):
			for event in event_timing.events:
				_finish_event(event, timing, RuleSet.EventResult.MISSED)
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
	return (event_beat - player.get_current_time()) * 1000

func get_beat_status_from_ms(time_diff_ms : float) -> RuleSet.WindowStatus:
	if abs(time_diff_ms) <= RuleSet.window_open_ms:
		return RuleSet.WindowStatus.OPEN
	
	# approaching is from one direction
	if time_diff_ms <= 0 && abs(time_diff_ms) <= RuleSet.window_approaching_ms:
		return RuleSet.WindowStatus.APPROACHING
		
	return RuleSet.WindowStatus.CLOSED
	
func queue_fx(track : int):
	if !_is_valid_track(track):
		return
	
	track_fx[track] += 1
	if wants_fx[track] == true:
		var synced := main_track.stream as AudioStreamSynchronized
		synced.set_sync_stream_volume(track, 0)
	
func try_fx(track : int):
	if !_is_valid_track(track):
		return
		
	if !track_fx.has(track):
		return
	
	if track_fx[track] > 0:
		var synced := main_track.stream as AudioStreamSynchronized
		synced.set_sync_stream_volume(track, 0)
	wants_fx[track] = true

func duck_fx(track : int):
	if !_is_valid_track(track):
		return
	
	var synced := main_track.stream as AudioStreamSynchronized
	synced.set_sync_stream_volume(track, -80)
	wants_fx[track] = false

func pop_fx(track : int, pop_all : bool = false):
	if !_is_valid_track(track):
		return
	
	if pop_all:
		track_fx[track] = 0
	else:
		track_fx[track] -= 1
		track_fx[track] = max(track_fx[track], 0)
		
	if track_fx[track] == 0:
		var synced := main_track.stream as AudioStreamSynchronized
		synced.set_sync_stream_volume(track, -80)
		wants_fx[track] = false

func _is_valid_track(track : int) -> bool:
	if track <= 0:
		return false
	if !track_names.has(track):
		return false
	
	return true

func update_beat_timings(delta : float):
	for time in _timings.keys():
		var new_time : float = time + delta
		var beat_events : EventTiming = _timings[time]
		for event in beat_events.events:
			event.time = new_time
		var timing : EventTiming = _timings[time]
		_timings.erase(time)
		_timings.get_or_add(new_time, timing)
	
func _finish_event(event : BeatEvent, timing : float, timing_result : RuleSet.EventResult):
	event.result.emit(event, timing_result)
	event_finished.emit(event, timing_result, get_time_diff_ms(timing))
	_timings.erase(timing)
	
func unlock_section(section : int):
	# Currently only the next section is supported for unlock
	assert(section == _section_index + 1)
	
	want_next_section = true	
