extends BaseGem
class_name EnergyGem
## Energy generator gem - produces crystal energy over time

@export var energy_amount: int = 25
@export var production_interval: float = 24.0  # seconds
@export var initial_delay: float = 7.0  # First production delay

var production_timer: float = 0.0
var first_production: bool = true

func gem_behavior_setup() -> void:
	add_to_group("gems")

func _init() -> void:
	gem_name = "Energy Crystal"
	energy_cost = 50
	cooldown = 7.0
	max_health = 50
	element_type = ElementType.NEUTRAL
	tier = GemTier.BASIC

func gem_behavior(delta: float) -> void:
	production_timer += delta
	
	var required_time := initial_delay if first_production else production_interval
	
	if production_timer >= required_time:
		produce_energy()
		production_timer = 0.0
		first_production = false

func produce_energy() -> void:
	ResourceManager.add_energy(energy_amount)
	
	# Visual feedback (TODO: Add particle effect)
	print("Energy Crystal produced %d energy!" % energy_amount)
