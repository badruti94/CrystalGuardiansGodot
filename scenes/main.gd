extends Node
## Simple game controller for testing

var selected_gem_scene: PackedScene = null

func _ready() -> void:
	# Connect UI buttons
	$UI/GemButtons/ShardShooterBtn.pressed.connect(_on_shard_shooter_selected)
	$UI/GemButtons/EnergyGemBtn.pressed.connect(_on_energy_gem_selected)
	$UI/StartWaveBtn.pressed.connect(_on_start_wave)
	
	# Connect resource manager signals
	ResourceManager.energy_changed.connect(_on_energy_changed)
	
	# Connect game manager signals
	GameManager.wave_completed.connect(_on_wave_completed)
	GameManager.base_damaged.connect(_on_base_damaged)
	
	# Initialize game
	GameManager.initialize_game()
	
	print("Crystal Guardians loaded!")
	print("Controls:")
	print("  1. Click gem buttons to select")
	print("  2. Click grid to place")
	print("  3. Click START WAVE to begin")

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if selected_gem_scene != null:
			place_gem_at_mouse()

func place_gem_at_mouse() -> void:
	var camera: Camera3D = $Camera3D
	var from: Vector3 = camera.project_ray_origin(get_viewport().get_mouse_position())
	var to: Vector3 = from + camera.project_ray_normal(get_viewport().get_mouse_position()) * 100
	
	var space_state: PhysicsDirectSpaceState3D = get_tree().root.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var result: Dictionary = space_state.intersect_ray(query)
	
	if result:
		var world_pos: Vector3 = result.position
		var grid_pos: Vector2i = GridManager.world_to_grid_position(world_pos)
		
		if GridManager.can_place_gem(grid_pos.x, grid_pos.y):
			# Instantiate gem
			var gem: Node3D = selected_gem_scene.instantiate()
			add_child(gem)
			
			# Get cost
			var base_gem: BaseGem = gem as BaseGem
			if base_gem:
				if ResourceManager.spend_energy(base_gem.energy_cost):
					gem.global_position = GridManager.grid_to_world_position(grid_pos.x, grid_pos.y)
					GridManager.place_gem(grid_pos.x, grid_pos.y, gem)
					base_gem.on_placed(grid_pos.x, grid_pos.y)
					gem.add_to_group("gems")
					print("Placed %s at (%d, %d)" % [base_gem.gem_name, grid_pos.x, grid_pos.y])
				else:
					gem.queue_free()
		else:
			print("Cannot place here!")

func _on_shard_shooter_selected() -> void:
	selected_gem_scene = load("res://scenes/gems/shard_shooter.tscn")
	print("Selected: Shard Shooter (100 energy)")

func _on_energy_gem_selected() -> void:
	selected_gem_scene = load("res://scenes/gems/energy_gem.tscn")
	print("Selected: Energy Gem (50 energy)")

func _on_start_wave() -> void:
	print("Starting waves...")
	WaveManager.start_waves()
	$UI/StartWaveBtn.disabled = true

func _on_energy_changed(amount: int) -> void:
	$UI/EnergyLabel.text = "Energy: %d" % amount

func _on_wave_completed(wave: int) -> void:
	$UI/WaveLabel.text = "Wave: %d/%d" % [wave, GameManager.get_total_waves()]

func _on_base_damaged(current: int, maximum: int) -> void:
	$UI/HealthLabel.text = "Base Health: %d/%d" % [current, maximum]
