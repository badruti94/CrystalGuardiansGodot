extends Node3D
class_name BaseMonster
## Base class for all enemy monsters

@export var monster_name: String = "Base Monster"
@export var max_health: int = 200
@export var move_speed: float = 1.0
@export var base_damage: int = 10  # Damage to player base
@export var attack_rate: float = 2.0  # Seconds between attacks
@export var attack_damage: int = 20  # Damage to gems

var current_lane: int
var current_health: int
var is_alive_flag: bool = true
var is_attacking: bool = false
var attack_timer: float = 0.0
var target_gem: BaseGem = null

# Signals
signal monster_died()
signal reached_base()

func _ready() -> void:
	current_health = max_health
	add_to_group("monsters")

func _process(delta: float) -> void:
	if not is_alive_flag:
		return
	
	if is_attacking:
		attack_behavior(delta)
	else:
		move_behavior(delta)

func move_behavior(delta: float) -> void:
	# Move left towards base
	global_position += Vector3.LEFT * move_speed * delta
	
	# Check if reached base (x < -1)
	if global_position.x <= -1.0:
		reached_base_action()
	
	# Check for gems to attack
	check_for_gems()

func attack_behavior(delta: float) -> void:
	# Stop moving
	if target_gem == null or not target_gem.is_alive():
		is_attacking = false
		target_gem = null
		return
	
	attack_timer += delta
	if attack_timer >= attack_rate:
		attack_gem()
		attack_timer = 0.0

func check_for_gems() -> void:
	# Check for gems in front of us (using area or distance check)
	var gems := get_tree().get_nodes_in_group("gems")
	
	for gem in gems:
		if not gem is BaseGem:
			continue
		var base_gem := gem as BaseGem
		
		# Check distance
		var distance := global_position.distance_to(gem.global_position)
		if distance < 0.5 and base_gem.is_alive():
			# Found a gem to attack
			target_gem = base_gem
			is_attacking = true
			attack_timer = 0.0
			return

func attack_gem() -> void:
	if target_gem != null:
		target_gem.take_damage(attack_damage)
		print("%s attacked gem for %d damage" % [monster_name, attack_damage])

func reached_base_action() -> void:
	# Deal damage to player base
	GameManager.take_damage(base_damage)
	
	print("%s reached base! Dealt %d damage" % [monster_name, base_damage])
	reached_base.emit()
	die()

func take_damage(damage: int, element_type: BaseGem.ElementType) -> void:
	# Apply element resistances/weaknesses
	var final_damage := calculate_damage(damage, element_type)
	
	current_health -= final_damage
	
	if current_health <= 0:
		die()

# Override in child classes for specific resistances
func calculate_damage(base_damage_val: int, _element_type: BaseGem.ElementType) -> int:
	return base_damage_val

func die() -> void:
	is_alive_flag = false
	
	# Drop resources
	drop_rewards()
	
	# Play death VFX (TODO)
	monster_died.emit()
	
	queue_free()

# Override in specific monster classes
func drop_rewards() -> void:
	pass

func is_alive() -> bool:
	return is_alive_flag and current_health > 0

func get_current_health() -> int:
	return current_health
