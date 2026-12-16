extends Resource

class_name BeatCombo

@export var midi : MidiResource

func get_notes() -> Array[Variant]:

	assert(midi)

	var notes : Array[Variant]

	if !midi:
		return notes
	print(Conductor.get_bpm())
	for event in midi.tracks[0]['events']:
		if event['type'] == 'note':
			# force copy so original is unaffected
			notes.append(event)
	return notes
