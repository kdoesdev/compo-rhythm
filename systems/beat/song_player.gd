extends MidiPlayer

class_name SongPlayer

var main_track : AudioStreamPlayer = null

signal section_changed(new_section : String, section_index : int)
signal time_changed(new_time : float, delta_seconds : float)

var _current_section_start : int = 0
var _current_section : StringName
var _section_index : int = 0

# [track, fx_stack_count]
var track_fx : Dictionary[int, int]
var wants_fx : Dictionary[int, bool]

var bpm : float
var time_signature : Vector2

# [name, time]
var section_times : Dictionary[StringName, int]

var want_next_section : bool = false

var track_names : Dictionary[int, String]

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

func init(new_spec : SongSpec, new_main_track : AudioStreamPlayer):
	midi = new_spec.midi
	main_track = new_main_track
	assert(midi.format == 1)
	
	if midi.format != 1:
		return

	var section_time : int = 0
	var found_signature = false
	for track in midi.get_tracks():
		# first track contains song meta
		# set the tempo (plugin currently fails to do this for you)
		if track['events'][0]['track'] == 0:
			for event in track["events"]:
				var event_subtype : int = event['subtype']
				match event_subtype:
					81:
						midi.set_tempo(event['data'])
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

	bpm = 60000000.0/midi.tempo
	bpm = ceil(bpm) if is_equal_approx(bpm, ceil(bpm)) else bpm
	print(time_signature)


	# link the AudioStreamPlayer in your scene
	# that contains the music associated with the midi
	# NOTE: this must be an array, you can link multiple ASPs or one as
	# shown below and they will all sync with playback of the MIDI
	link_audio_stream_player([main_track])

	note.connect(note_event)
	meta.connect(meta_event)
	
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
			var seconds_per_tick : float = get_microseconds_per_tick() / 1000000.0;
			var prev_time : float = float(_current_section_start) * seconds_per_tick

			print("setting time: " + str(prev_time) + ", section : " +  _current_section, ", index: ", _section_index)
			var delta_seconds : float = delta * seconds_per_tick
			time_changed.emit(prev_time, -delta_seconds)
			main_track.seek(prev_time)
			set_current_time(prev_time)



func get_microseconds_per_tick() -> float:
	return float(midi.tempo) / midi.division
