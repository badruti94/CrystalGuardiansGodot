extends Node
## Resource Manager - Singleton (Autoload)
## Manages Crystal Energy economy

@export var starting_energy := 150
@export var passive_energy_amount := 5
@export var passive_energy_interval := 6.0  # seconds

var current_energy: int
var passive_timer: float = 0.0

# Signals
signal energy_changed(amount: int)
signal energy_spent(amount: int, remaining: int)
signal energy_gained(amount: int, remaining: int)

func _ready() -> void:
	current_energy = starting_energy
	energy_changed.emit(current_energy)

func _process(delta: float) -> void:
	# Passive energy generation
	passive_timer += delta
	if passive_timer >= passive_energy_interval:
		passive_timer = 0.0
		add_energy(passive_energy_amount)

func get_current_energy() -> int:
	return current_energy

func has_energy(amount: int) -> bool:
	return current_energy >= amount

func spend_energy(amount: int) -> bool:
	if not has_energy(amount):
		print("Not enough energy! Need %d, have %d" % [amount, current_energy])
		return false
	
	current_energy -= amount
	energy_spent.emit(amount, current_energy)
	energy_changed.emit(current_energy)
	return true

func add_energy(amount: int) -> void:
	current_energy += amount
	energy_gained.emit(amount, current_energy)
	energy_changed.emit(current_energy)

func reset_energy() -> void:
	current_energy = starting_energy
	passive_timer = 0.0
	energy_changed.emit(current_energy)

# Called by Energy Generator gems
func start_energy_production(interval: float, amount: int) -> void:
	var timer := Timer.new()
	timer.wait_time = interval
	timer.timeout.connect(func(): add_energy(amount))
	add_child(timer)
	timer.start()
