extends Node3D

var cube : Node = null

@export var selected_song : SongSpec

@export var calibration_scene : PackedScene
var current_tab : Node = null

func _on_start_pressed() -> void:
	Main.choose_song(selected_song)
	Main.go_to_level()

func _on_quit_pressed() -> void:
	get_tree().quit(0)

func _on_calibrate_pressed() -> void:
	if current_tab:
		current_tab.queue_free()
	current_tab = calibration_scene.instantiate()
	add_child(current_tab)
