extends Control

@onready var offset_label : Label = $HBoxContainer/ms

@export var offset_calibrator : Node

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	assert(offset_calibrator)
	await get_tree().create_timer(1.0).timeout
	print("previous offset: ", Conductor.player.note_offset)
	Conductor.note_offset = 0.0
	pass


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	offset_label.text = str(offset_calibrator.offset_ms)
	pass


func _on_cancel_pressed() -> void:
	Conductor.note_offset = 0.0
	offset_calibrator.queue_free()

func _on_accept_pressed() -> void:
	Conductor.note_offset = -offset_calibrator.offset_ms / 1000
	offset_calibrator.queue_free()
