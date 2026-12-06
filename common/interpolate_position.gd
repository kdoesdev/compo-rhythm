@tool
extends Node3D
@onready var spring_arm : SpringArm3D = $".."

@export var nodes : Array[Node3D]

@export var speed : float = 1

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	var target_position : Vector3
	if (Engine.is_editor_hint()):
		target_position = spring_arm.global_position + (spring_arm.spring_length * spring_arm.basis.z)
	else:
		target_position = global_position
	for node in nodes:
		node.global_position = node.global_position.lerp(target_position, delta * speed)
	pass
