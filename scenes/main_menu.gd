extends Node3D

var cube : Node = null


func _on_start_pressed() -> void:
	Main.go_to_level()

func _on_quit_pressed() -> void:
	get_tree().quit(0)
