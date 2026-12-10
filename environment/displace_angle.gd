extends Node
class_name DisplaceAngle

#[node, angle_multiplier
@export var nodes : Dictionary[Node3D, float]
var initial_rotations : Array[Quaternion]
var accumulated_rotation : Vector3
@export var axis_alpha : Vector3 = Vector3(1,1,1)

@export_range(0.1, 10, 0.1) var displacement_intensity : float = 1

@export_range(-180, 0, 1) var angle_diff_min : float = 0
@export_range(1, 180, 1) var angle_diff_max : float = 90
var reverse_direction : bool = false


func _ready() -> void:
	initial_rotations.clear()
	for node in nodes:
		initial_rotations.append(node.quaternion)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	var magnitude = TrackAnalyzer.magnitude * displacement_intensity
	
	var angles_to_add : Vector3 = axis_alpha * magnitude
		
	if reverse_direction:
		angles_to_add *= -1
	
	accumulated_rotation += angles_to_add
	
	
	var angle_diff : float = angle_diff_min if reverse_direction else angle_diff_max
	var max_accumulated := axis_alpha * angle_diff
	
	# behold, my abomination
	if reverse_direction && accumulated_rotation <= max_accumulated	|| !reverse_direction && accumulated_rotation >= max_accumulated:
		accumulated_rotation = max_accumulated
		reverse_direction = !reverse_direction
	
	

	
	for i in range(0, nodes.keys().size()):
		var offset_mult : float = nodes[nodes.keys()[i]]
			# Convert accumulated Euler angles into a quaternion
		var offset := Quaternion.from_euler(
			accumulated_rotation * offset_mult * (PI / 180.0)
		)
		nodes.keys()[i].quaternion = initial_rotations[i] * offset

func _angle_diff(rot_a : Vector3, rot_b : Vector3) -> float:
	var diff : float = abs(rot_a.normalized().dot(rot_b.normalized()) - 1) * 90
	print(diff)
	return diff
