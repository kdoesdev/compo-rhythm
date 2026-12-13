extends Node3D

var cube : Node = null

@export var selected_song : SongSpec

func _on_start_pressed() -> void:
	Main.choose_song(selected_song)
	Main.go_to_level()

func _on_quit_pressed() -> void:
	get_tree().quit(0)
