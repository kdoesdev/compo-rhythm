extends Node

@export var bus_layout : AudioBusLayout

var magnitude : float = 0

var analyzer : AudioEffectSpectrumAnalyzerInstance

@export var frequency_range : Vector2 = Vector2(0, 250)

@export var amplifier : float = 1

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var index : int = AudioServer.get_bus_index("MainTrack")
	analyzer = AudioServer.get_bus_effect_instance(index, 0)
	assert(analyzer)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	var magnitude_lr : Vector2 = analyzer.get_magnitude_for_frequency_range(frequency_range.x, frequency_range.y, analyzer.MAGNITUDE_MAX)
	var target_magnitude : float = (magnitude_lr.x + magnitude_lr.y) / 2 * amplifier
	print(magnitude)
	magnitude = lerp(magnitude, target_magnitude, 0.2)
	RenderingServer.global_shader_parameter_set('sound_magnitude', magnitude)
