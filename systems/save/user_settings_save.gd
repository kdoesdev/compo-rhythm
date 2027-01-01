extends Node

var path : String = "res://usersettings.ini"

var note_offset : float = 0

func _ready() -> void:
	load_data()

func save():
	var config := ConfigFile.new()
	config.load(path)
	

	config.set_value("timing", "offset", note_offset)
	
	config.save(path)

func load_data():
	var config := ConfigFile.new()
	config.load(path)
	if config.has_section("timing"):
		if config.has_section_key("timing", "offset"):
			note_offset = config.get_value("timing", "offset")
