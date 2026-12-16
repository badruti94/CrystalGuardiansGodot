extends BaseGem
class_name ShardShooter
## Basic attacker gem - shoots crystal shards at enemies

@export var damage: float = 20.0
@export var attack_rate: float = 1.5
@export var projectile_speed: float = 10.0
@export var projectile_scene: PackedScene

var attack_timer: float = 0.0
var current_target: Node3D = null

func _init() -> void:
	gem_name = "Shard Shooter"
	energy_cost = 100
	cooldown = 7.0
	max_health = 100
	element_type = ElementType.NEUTRAL
	tier = GemTier.BASIC

func gem_behavior(delta: float) -> void:
	attack_timer += delta
	
	# Find target if we don't have one
	if current_target == null or not is_valid_target(current_target):
		current_target = find_target()
		if current_target != null:
			print("🎯 Shooter found target in lane %d at x=%.1f" % [grid_row, current_target.global_position.x])
	
	# Attack if we have a target and cooldown is ready
	if current_target != null and attack_timer >= attack_rate:
		attack()
		attack_timer = 0.0

func gem_behavior_setup() -> void:
	add_to_group("gems")

func find_target() -> Node3D:
	# Find first enemy in this lane
	var monsters := get_tree().get_nodes_in_group("monsters")
	
	var closest: Node3D = null
	var closest_distance := INF
	
	for monster in monsters:
		if not monster is BaseMonster:
			continue
		var base_monster := monster as BaseMonster
		
		# Check if in same lane
		if base_monster.current_lane != grid_row:
			continue
		
		# Check if in front of us
		var distance: float = monster.global_position.x - global_position.x
		if distance > 0 and distance < closest_distance:
			closest = monster
			closest_distance = distance
	
	return closest

func is_valid_target(target: Node3D) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	
	if not target is BaseMonster:
		return false
	var monster := target as BaseMonster
	
	if not monster.is_alive():
		return false
	
	# Check if still in lane and in front
	if monster.current_lane != grid_row:
		return false
	if target.global_position.x <= global_position.x:
		return false
	
	return true

func attack() -> void:
	if current_target == null:
		return
	
	# Debug print
	print("🔫 Shooter attacking target at (%.1f, %.1f)" % [current_target.global_position.x, current_target.global_position.z])
	
	# Create projectile
	if projectile_scene != null:
		var projectile := projectile_scene.instantiate()
		get_tree().root.add_child(projectile)
		projectile.global_position = global_position + Vector3.UP * 0.5
		
		if projectile.has_method("initialize"):
			projectile.initialize(damage, projectile_speed, current_target, element_type)
	else:
		# Direct damage if no projectile scene
		if current_target is BaseMonster:
			var monster := current_target as BaseMonster
			monster.take_damage(int(damage), element_type)
	
	# Play attack animation/sound (TODO)
