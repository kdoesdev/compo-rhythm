extends Node3D

var cube : Node = null


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_start_pressed() -> void:
	Main.go_to_level()

func _on_quit_pressed() -> void:
	get_tree().quit(0)
