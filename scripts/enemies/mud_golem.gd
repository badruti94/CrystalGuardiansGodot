extends BaseMonster
class_name MudGolem
## Basic melee enemy - Mud Golem

func _init() -> void:
	monster_name = "Mud Golem"
	max_health = 200
	move_speed = 1.0
	base_damage = 10
	attack_damage = 20
	attack_rate = 2.0

func calculate_damage(base_damage_val: int, element_type: BaseGem.ElementType) -> int:
	# Mud Golem is weak to lightning
	if element_type == BaseGem.ElementType.LIGHTNING:
		return roundi(base_damage_val * 1.5)
	
	return base_damage_val
