extends Node

@onready var section_label : Label = $VBoxContainer/Section
@onready var section_index_label: Label = $VBoxContainer/SectionIndex

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	section_label.text = "Section: " + Conductor._current_section
	section_index_label.text = "SectionIdx : " + str(Conductor._section_index)
	pass
