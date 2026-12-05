extends Node

class_name FlowState

# the flow state is the player's health bar
# increases with successful beat hits, scaled with accuracy
# decreases with missed beats

static var flow : float = 1
static var max_flow : float = 2
@export var delta_to_flow : float = 0.001

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Conductor.event_finished.connect(process_event_finish)
	pass # Replace with function body.

func process_event_finish(_event : BeatEvent, result : RuleSet.EventResult, delta : float):
	delta = abs(delta)
	var flow_change := delta * delta_to_flow
	
	if result == RuleSet.EventResult.MISSED:
		flow -= flow_change
	else: flow += flow_change
	
	flow = clampf(flow, 0, max_flow)
			
		

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
