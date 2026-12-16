extends Node
## Wave Manager - Singleton (Autoload)
## Manages enemy wave spawning

enum MonsterType { MUD_GOLEM, STONE_ELEMENTAL, MAGMA_RUNNER }

@export var total_waves := 10
@export var time_between_waves := 20.0
@export var time_between_spawns := 2.0

@export var mud_golem_scene: PackedScene
@export var spawn_point_container: Node3D

var current_wave: int = 0
var is_spawning: bool = false
var active_monsters: Array[BaseMonster] = []
var lane_spawn_points: Array[Vector3] = []

signal wave_started(wave_number: int)
signal wave_cleared()
signal monster_spawned(monster: BaseMonster)

func _ready() -> void:
	generate_spawn_points()

func generate_spawn_points() -> void:
	lane_spawn_points.clear()
	for i in range(5):
		lane_spawn_points.append(Vector3(10.0, 0.0, i * 1.0))

func start_waves() -> void:
	wave_routine()

func wave_routine() -> void:
	while current_wave < total_waves:
		# Wait before starting next wave
		if current_wave > 0:
			print("Next wave in %.0f seconds..." % time_between_waves)
			await get_tree().create_timer(time_between_waves).timeout
		
		current_wave += 1
		print("Wave %d starting!" % current_wave)
		wave_started.emit(current_wave)
		
		await spawn_wave(current_wave)
		
		# Wait for all monsters to be defeated
		await wait_for_wave_clear()
		
		# Notify game manager
		GameManager.wave_complete()
	
	print("All waves completed!")

func spawn_wave(wave_number: int) -> void:
	is_spawning = true
	
	# Calculate monsters for this wave
	var wave_data := generate_wave_data(wave_number)
	
	for spawn in wave_data:
		spawn_monster(spawn.monster_type, spawn.lane)
		await get_tree().create_timer(time_between_spawns).timeout
	
	is_spawning = false

func generate_wave_data(wave_number: int) -> Array:
	var data := []
	
	# Simple scaling: more monsters each wave
	var monster_count := 5 + (wave_number * 2)
	
	for i in range(monster_count):
		var spawn := {
			"monster_type": MonsterType.MUD_GOLEM,
			"lane": randi() % 5
		}
		data.append(spawn)
	
	return data

func spawn_monster(type: MonsterType, lane: int) -> void:
	if lane < 0 or lane >= lane_spawn_points.size():
		return
	
	var prefab := get_monster_scene(type)
	if prefab == null:
		return
	
	var monster := prefab.instantiate() as BaseMonster
	get_tree().root.add_child(monster)
	monster.global_position = lane_spawn_points[lane]
	monster.current_lane = lane
	
	active_monsters.append(monster)
	monster_spawned.emit(monster)
	
	# Connect signals
	monster.monster_died.connect(_on_monster_died.bind(monster))

func get_monster_scene(type: MonsterType) -> PackedScene:
	match type:
		MonsterType.MUD_GOLEM:
			return mud_golem_scene
		_:
			return mud_golem_scene

func wait_for_wave_clear() -> void:
	while true:
		# Clean up dead monsters
		active_monsters = active_monsters.filter(func(m): return m != null and m.is_alive())
		
		if active_monsters.size() == 0 and not is_spawning:
			print("Wave cleared!")
			wave_cleared.emit()
			break
		
		await get_tree().create_timer(0.5).timeout

func _on_monster_died(monster: BaseMonster) -> void:
	active_monsters.erase(monster)

func get_current_wave() -> int:
	return current_wave

func get_active_monster_count() -> int:
	return active_monsters.size()
