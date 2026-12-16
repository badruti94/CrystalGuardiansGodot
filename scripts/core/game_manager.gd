extends Node
## Game state manager - Singleton (Autoload)
## Handles game flow, win/loss conditions, pause, restart

enum GameState { MENU, PLAYING, PAUSED, VICTORY, DEFEAT }

@export var base_health := 100
@export var total_waves := 10

var current_base_health: int
var current_wave: int = 0
var is_game_over: bool = false
var is_paused: bool = false
var current_state: GameState = GameState.MENU

# Signals
signal game_started()
signal game_over(victory: bool)
signal wave_completed(wave_number: int)
signal base_damaged(current_health: int, max_health: int)
signal game_paused(paused: bool)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # Always process even when paused
	
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		toggle_pause()

func initialize_game() -> void:
	current_base_health = base_health
	current_wave = 0
	is_game_over = false
	is_paused = false
	current_state = GameState.PLAYING
	get_tree().paused = false
	game_started.emit()
	print("Game initialized!")

func take_damage(damage: int) -> void:
	if is_game_over:
		return
		
	current_base_health -= damage
	base_damaged.emit(current_base_health, base_health)
	print("Base took %d damage! Health: %d/%d" % [damage, current_base_health, base_health])
	
	if current_base_health <= 0:
		end_game(false)

func wave_complete() -> void:
	current_wave += 1
	wave_completed.emit(current_wave)
	print("Wave %d/%d completed!" % [current_wave, total_waves])
	
	if current_wave >= total_waves:
		end_game(true)

func end_game(victory: bool) -> void:
	if is_game_over:
		return
		
	is_game_over = true
	current_state = GameState.VICTORY if victory else GameState.DEFEAT
	get_tree().paused = true
	game_over.emit(victory)
	print("VICTORY!" if victory else "DEFEAT!")

func toggle_pause() -> void:
	if is_game_over:
		return
		
	is_paused = !is_paused
	get_tree().paused = is_paused
	current_state = GameState.PAUSED if is_paused else GameState.PLAYING
	game_paused.emit(is_paused)
	print("Game Paused" if is_paused else "Game Resumed")

func restart_level() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func return_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

# Getters
func get_base_health() -> int:
	return current_base_health

func get_current_wave() -> int:
	return current_wave

func get_total_waves() -> int:
	return total_waves

func is_game_over_state() -> bool:
	return is_game_over

func is_paused_state() -> bool:
	return is_paused

func get_game_state() -> GameState:
	return current_state
