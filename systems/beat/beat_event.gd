extends RefCounted

class_name BeatEvent

@warning_ignore("unused_signal")
signal result(event : BeatEvent, result : RuleSet.EventResult, delta : float)
@warning_ignore("unused_signal")
signal update(event : BeatEvent, status : RuleSet.WindowStatus)

# The when of this events validity, in practice it is this +- the timing window
var time : float = -1
var spec : BeatEventSpec = null
var note : Variant

var telegraph_alpha_beat : float = 0
var telegraph_alpha : float = 0

static func create(at_time : float, new_note : Variant) -> BeatEvent:
	var instance : BeatEvent = BeatEvent.new()
	instance.time = at_time
	instance.note = new_note
	return instance
