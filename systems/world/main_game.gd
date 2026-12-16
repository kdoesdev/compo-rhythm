extends Node

class_name MainGame

# No big things happen without the say of the GameCoordinator

enum GameState {MAIN_MENU, SETUP, PLAY, FINISH}


var _game_state : GameState

# offset in ms applied to each beat attempt check
var note_offset : float = 0

# Called when the node enters the scene tree for t`he first time.
func _ready() -> void:
	Input.use_accumulated_input = false

signal state_changed(new_state : MainGame.GameState)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if FlowState.flow <= 0:
		finish_play()
		FlowState.flow = 1
	pass

func _move_to_state(new_state : GameState):
	assert(_game_state != new_state)

	_game_state = new_state
	state_changed.emit(new_state)
	
	match _game_state:
		GameState.MAIN_MENU:
			pass
		GameState.SETUP:
			pass
		GameState.PLAY:
			pass
		GameState.FINISH:
			return_to_main_menu()

func choose_song(spec : SongSpec):
	Conductor.setup(spec)
	
	
func set_note_offset(offset_ms : float):
	note_offset = offset_ms
	
func go_to_level():
	assert(_game_state == GameState.MAIN_MENU)
	get_tree().change_scene_to_file("res://Main.tscn")
	_move_to_state(GameState.SETUP)
	
func ready_to_play():
	assert(_game_state == GameState.SETUP)
	_move_to_state(GameState.PLAY)
	
func finish_play():
	assert(_game_state == GameState.PLAY)
	_move_to_state(GameState.FINISH)
	
func return_to_main_menu():
	assert(_game_state == GameState.FINISH)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	_move_to_state(GameState.MAIN_MENU)
