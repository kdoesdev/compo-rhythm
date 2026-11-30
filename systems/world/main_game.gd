extends Node

class_name MainGame

# No big things happen without the say of the GameCoordinator

enum GameState {MAIN_MENU, SETUP, PLAY, FINISH}


var game_state : GameState

# Called when the node enters the scene tree for t`he first time.
func _ready() -> void:
	Input.use_accumulated_input = false

signal state_changed(new_state : MainGame.GameState)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if FlowState.flow <= 0:
		_move_to_state(GameState.FINISH)
		finish_play()
		FlowState.flow = 1
	pass

func _move_to_state(new_state : GameState):
	assert(game_state != new_state)

	game_state = new_state
	match game_state:
		GameState.MAIN_MENU:
			pass
		GameState.SETUP:
			pass
		GameState.PLAY:
			pass
		GameState.FINISH:
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


	state_changed.emit(new_state)
	
	
func go_to_level():
	assert(game_state == GameState.MAIN_MENU)
	get_tree().change_scene_to_file("res://Main.tscn")
	_move_to_state(GameState.SETUP)
	
func ready_to_play():
	assert(game_state == GameState.SETUP)
	_move_to_state(GameState.PLAY)
	
func finish_play():
	assert(game_state == GameState.PLAY)
	_move_to_state(GameState.FINISH)
	
func return_to_main_menu():
	assert(game_state == GameState.FINISH)
	_move_to_state(GameState.MAIN_MENU)
