extends Node

@onready var section_label : Label = $VBoxContainer/Section
@onready var section_index_label: Label = $VBoxContainer/SectionIndex
@onready var game_state_label: Label = $VBoxContainer/GameState
@onready var calibrated_offset_label = $VBoxContainer/Offset


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	section_label.text = "Section: " + Conductor.player._current_section
	section_index_label.text = "SectionIdx: " + str(Conductor.player._section_index)
	game_state_label.text = "GameState: " + str(Main._game_state)
	calibrated_offset_label.text = "Offset_ms: " + str(int(UserSettings.note_offset * 1000))
	pass
