extends Control

@onready var flow_bar : ProgressBar = $ReferenceRect/FlowBar

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	flow_bar.max_value = FlowState.max_flow
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	flow_bar.value = FlowState.flow
