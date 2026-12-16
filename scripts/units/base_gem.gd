extends Node3D
class_name BaseGem
## Base class for all defensive gems/towers

enum ElementType { NEUTRAL, FIRE, ICE, LIGHTNING, EARTH, VOID }
enum GemTier { BASIC, ELEMENTAL, SPECIAL, FUSED }

@export var gem_name: String = "Base Gem"
@export var energy_cost: int = 100
@export var cooldown: float = 7.5
@export var max_health: int = 100
@export var element_type: ElementType = ElementType.NEUTRAL
@export var tier: GemTier = GemTier.BASIC

var grid_row: int
var grid_column: int
var current_health: int
var is_active: bool = true

# Fusion data
var is_fused: bool = false
var fusion_partner: BaseGem = null

# Signals
signal gem_died()
signal health_changed(current: int, maximum: int)

func _ready() -> void:
	current_health = max_health
	gem_behavior_setup()

func _process(delta: float) -> void:
	if not is_active:
		return
	gem_behavior(delta)

# Override in child classes
func gem_behavior_setup() -> void:
	pass

# Override in child classes for gem-specific behavior
func gem_behavior(_delta: float) -> void:
	pass

func take_damage(damage: int) -> void:
	current_health -= damage
	health_changed.emit(current_health, max_health)
	
	if current_health <= 0:
		die()

func die() -> void:
	is_active = false
	
	# Remove from grid
	GridManager.remove_gem(grid_row, grid_column)
	
	# Play death VFX (TODO)
	gem_died.emit()
	
	queue_free()

func on_placed(row: int, col: int) -> void:
	grid_row = row
	grid_column = col
	global_position = GridManager.grid_to_world_position(row, col)

# Override for gems with special fusion behavior
func fuse(other: BaseGem) -> BaseGem:
	return null  # Fusion logic handled by FusionController

# Getters
func get_current_health() -> int:
	return current_health

func is_alive() -> bool:
	return is_active and current_health > 0
