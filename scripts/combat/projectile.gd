extends Node3D
class_name Projectile
## Projectile fired by shooter gems

var damage: float
var speed: float
var target: Node3D
var element_type: BaseGem.ElementType
var has_hit: bool = false

@onready var mesh_instance := $MeshInstance3D
@onready var trail := $Trail3D

func initialize(dmg: float, spd: float, tgt: Node3D, element: BaseGem.ElementType) -> void:
	damage = dmg
	speed = spd
	target = tgt
	element_type = element
	has_hit = false
	
	# Set projectile color based on element
	set_element_color()

func _process(delta: float) -> void:
	if has_hit:
		return
	
	# Check if target is still valid
	if target == null or not is_instance_valid(target):
		queue_free()
		return
	
	# Move towards target
	var direction := (target.global_position - global_position).normalized()
	global_position += direction * speed * delta
	
	# Face movement direction
	if direction != Vector3.ZERO:
		look_at(target.global_position)
	
	# Check if reached target
	var distance := global_position.distance_to(target.global_position)
	if distance < 0.2:
		hit()

func hit() -> void:
	if has_hit:
		return
	has_hit = true
	
	# Apply damage
	if target is BaseMonster:
		var monster := target as BaseMonster
		monster.take_damage(int(damage), element_type)
	
	# Spawn hit effect (TODO)
	
	# Destroy projectile
	queue_free()

func _on_area_entered(area: Area3D) -> void:
	if has_hit:
		return
	
	if area.get_parent() == target:
		hit()

func set_element_color() -> void:
	if mesh_instance == null:
		return
	
	var material := StandardMaterial3D.new()
	
	match element_type:
		BaseGem.ElementType.FIRE:
			material.albedo_color = Color(1.0, 0.3, 0.0)  # Orange
		BaseGem.ElementType.ICE:
			material.albedo_color = Color(0.3, 0.7, 1.0)  # Light blue
		BaseGem.ElementType.LIGHTNING:
			material.albedo_color = Color(1.0, 1.0, 0.3)  # Yellow
		BaseGem.ElementType.EARTH:
			material.albedo_color = Color(0.6, 0.4, 0.2)  # Brown
		BaseGem.ElementType.NEUTRAL:
			material.albedo_color = Color(0.7, 0.9, 1.0)  # Light cyan
		_:
			material.albedo_color = Color.WHITE
	
	material.emission_enabled = true
	material.emission = material.albedo_color
	material.emission_energy_multiplier = 0.5
	
	mesh_instance.material_override = material
