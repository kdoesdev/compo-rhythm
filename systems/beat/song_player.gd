extends MidiPlayer

class_name SongPlayer


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

func init(new_spec : SongSpec):
	midi = new_spec.midi
