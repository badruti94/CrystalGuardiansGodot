extends Node3D
## Simplified Crystal Guardians - PvZ Style

# Gem scenes
var shard_shooter_scene: PackedScene
var energy_gem_scene: PackedScene
var mud_golem_scene: PackedScene

var selected_gem_type: String = ""
var gems_in_scene: Array[Node3D] = []
var monsters_in_scene: Array[Node3D] = []
var current_wave: int = 0
var is_wave_running: bool = false

func _ready() -> void:
	# Load scenes
	shard_shooter_scene = load("res://scenes/gems/shard_shooter.tscn")
	energy_gem_scene = load("res://scenes/gems/energy_gem.tscn")
	mud_golem_scene = load("res://scenes/enemies/mud_golem.tscn")
	
	# Connect UI
	$UI/GemButtons/ShardShooterBtn.pressed.connect(func(): select_gem("shooter"))
	$UI/GemButtons/EnergyGemBtn.pressed.connect(func(): select_gem("energy"))
	$UI/StartWaveBtn.pressed.connect(_on_start_wave)
	
	# Connect resource signals
	ResourceManager.energy_changed.connect(_on_energy_changed)
	
	# Initialize
	GameManager.initialize_game()
	_update_ui()
	
	print("=== CRYSTAL GUARDIANS ===")
	print("1. Click gem button (right)")
	print("2. Click grid to place")
	print("3. Click START WAVE")
	print("========================")
	
	# Create visual grid
	_create_visual_grid()

func _create_visual_grid() -> void:
	# Create 5x9 visual tiles
	for row in range(5):
		for col in range(9):
			var tile := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.9, 0.05, 0.9)
			tile.mesh = mesh
			
			var material := StandardMaterial3D.new()
			material.albedo_color = Color(0.3, 0.5, 0.3, 1) if (row + col) % 2 == 0 else Color(0.25, 0.45, 0.25, 1)
			tile.material_override = material
			
			tile.position = Vector3(col * 1.0, 0, row * 1.0)
			add_child(tile)

func select_gem(type: String) -> void:
	selected_gem_type = type
	var name_str := "Shard Shooter" if type == "shooter" else "Energy Gem"
	var cost := 100 if type == "shooter" else 50
	$UI/StatusLabel.text = "Selected: %s (%d energy) - Click grid to place" % [name_str, cost]
	print("Selected: %s" % name_str)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if selected_gem_type != "":
			_place_gem_simple(event.position)

func _place_gem_simple(screen_pos: Vector2) -> void:
	# Simple raycast to find grid position
	var camera: Camera3D = $Camera3D
	var from: Vector3 = camera.project_ray_origin(screen_pos)
	var to: Vector3 = from + camera.project_ray_normal(screen_pos) * 100
	
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	var result: Dictionary = space_state.intersect_ray(query)
	
	if result.is_empty():
		# No collision, use plane intersection
		var plane: Plane = Plane(Vector3.UP, 0)
		var intersection: Variant = plane.intersects_ray(from, to - from)
		if intersection:
			_try_place_gem(intersection)
	else:
		_try_place_gem(result.position)

func _try_place_gem(world_pos: Vector3) -> void:
	# Snap to grid
	var col := roundi(world_pos.x)
	var row := roundi(world_pos.z)
	
	# Check bounds (5 rows x 9 cols)
	if row < 0 or row >= 5 or col < 0 or col >= 9:
		$UI/StatusLabel.text = "Out of bounds! Click inside grid"
		print("Out of bounds: (%d, %d)" % [row, col])
		return
	
	# Check if tile already occupied
	for gem in gems_in_scene:
		if gem == null:
			continue
		var gem_col := roundi(gem.position.x)
		var gem_row := roundi(gem.position.z)
		if gem_col == col and gem_row == row:
			$UI/StatusLabel.text = "Tile occupied!"
			print("Tile (%d, %d) already occupied" % [row, col])
			return
	
	# Check energy cost
	var cost := 100 if selected_gem_type == "shooter" else 50
	if not ResourceManager.spend_energy(cost):
		$UI/StatusLabel.text = "Not enough energy! Need %d" % cost
		return
	
	# Place gem!
	var gem: Node3D
	if selected_gem_type == "shooter":
		gem = shard_shooter_scene.instantiate()
	else:
		gem = energy_gem_scene.instantiate()
	
	add_child(gem)
	gem.position = Vector3(col, 0.3, row)
	
	# Store reference
	gems_in_scene.append(gem)
	
	# Configure gem
	if gem.has_method("on_placed"):
		gem.on_placed(row, col)
	gem.add_to_group("gems")
	
	# Set grid position for combat (CRITICAL FIX!)
	if gem is BaseGem:
		var base_gem_ref := gem as BaseGem
		base_gem_ref.grid_row = row
		base_gem_ref.grid_column = col
	
	# Load projectile scene for shooters
	if selected_gem_type == "shooter" and gem.has("projectile_scene"):
		gem.projectile_scene = load("res://scenes/projectile.tscn")
	
	var gem_name := "Shard Shooter" if selected_gem_type == "shooter" else "Energy Crystal"
	print("✅ Placed %s at grid (%d, %d)" % [gem_name, row, col])
	$UI/StatusLabel.text = "Placed %s at (%d, %d)" % [gem_name, row, col]
	
	selected_gem_type = ""

func _on_start_wave() -> void:
	if is_wave_running:
		return
	
	is_wave_running = true
	$UI/StartWaveBtn.disabled = true
	$UI/StatusLabel.text = "WAVE STARTING!"
	print("\n=== WAVE %d STARTING ===" % (current_wave + 1))
	
	# Spawn monsters
	_spawn_wave()

func _spawn_wave() -> void:
	current_wave += 1
	var monster_count := 3 + current_wave
	
	for i in range(monster_count):
		await get_tree().create_timer(2.0).timeout
		_spawn_monster()
	
	# Wait for all monsters to die
	await _wait_for_wave_clear()
	
	is_wave_running = false
	$UI/StartWaveBtn.disabled = false
	$UI/StatusLabel.text = "Wave %d cleared! Click START WAVE for next" % current_wave
	print("=== WAVE %d CLEARED ===" % current_wave)

func _spawn_monster() -> void:
	var monster: Node3D = mud_golem_scene.instantiate()
	add_child(monster)
	
	# Random lane (row 0-4)
	var lane: int = randi() % 5
	monster.position = Vector3(9, 0.5, lane)  # Spawn at right edge
	
	# Set lane for targeting (CRITICAL FIX!)
	if monster is BaseMonster:
		var base_monster_ref := monster as BaseMonster
		base_monster_ref.current_lane = lane
	
	monster.add_to_group("monsters")
	monsters_in_scene.append(monster)
	
	print("👾 Monster spawned in lane %d at x=%.1f" % [lane, monster.position.x])

func _wait_for_wave_clear() -> void:
	while true:
		# Clean up dead monsters
		monsters_in_scene = monsters_in_scene.filter(func(m): return m != null and is_instance_valid(m))
		
		if monsters_in_scene.size() == 0:
			break
		
		await get_tree().create_timer(0.5).timeout

func _on_energy_changed(amount: int) -> void:
	$UI/EnergyLabel.text = "Energy: %d" % amount
	_update_ui()

func _update_ui() -> void:
	$UI/EnergyLabel.text = "Energy: %d" % ResourceManager.get_current_energy()
	$UI/WaveLabel.text = "Wave: %d" % current_wave
	$UI/HealthLabel.text = "Base Health: %d" % GameManager.get_base_health()
