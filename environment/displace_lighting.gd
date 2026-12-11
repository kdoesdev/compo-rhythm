extends Node3D

@export var lights : Array[Light3D]
var energies : Array[float]



var light_scale : float = 1
var displacement_intensity : float = 10
@export var minimum_relative_energy : float = 0.5


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	energies.resize(lights.size())
	for i in range(0, lights.size()):
		energies[i] = lights[i].light_energy


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if randf() > 0.98:
		var magnitude = minf(TrackAnalyzer.magnitude * displacement_intensity, 1.0) 
		
		for i in range(0, lights.size()):
			lights[i].light_energy = maxf(energies[i] * (1 -  magnitude), energies[i] * minimum_relative_energy)
