extends Area2D

@onready var GUN = preload("res://gun.tscn")
@export var damage: int = 1
@export var speed: float = 800.0
var has_pierced: int = 0
var crit_tier: int = 0   # 0 = normal hit, 1+ = crit tier (set by gun.gd)
var max_piercing_count: int

# Elemental effects. The gun rolls these per bullet, so a bullet visibly CARRIES its effect.
# 0 means "this bullet doesn't have that effect".
var burn_ratio: float = 0.0          # > 0 = sets enemies on fire. Burn damage per second, as a fraction of `damage`
var slow_amount: float = 0.0         # > 0 = chills enemies. 0.35 = 35% slower
var chain_jumps: int = 0             # > 0 = chain lightning. How many extra enemies the bolt jumps to
var chain_damage_ratio: float = 0.6  # first jump deals this fraction of `damage`


@onready var bullet_life_time: Timer = $bullet_life_time

func _ready() -> void:
	bullet_life_time.one_shot = true
	bullet_life_time.start()
	_build_effect_visuals()


# Tints the bullet and gives it a particle trail for each element it carries
func _build_effect_visuals() -> void:
	var kinds: Array[int] = []
	if burn_ratio > 0.0:
		kinds.append(EffectFx.Kind.FIRE)
	if slow_amount > 0.0:
		kinds.append(EffectFx.Kind.ICE)
	if chain_jumps > 0:
		kinds.append(EffectFx.Kind.LIGHTNING)
	if kinds.is_empty():
		return

	var tint := Color(0, 0, 0, 1)
	for kind in kinds:
		add_child(EffectFx.trail(kind))
		var c: Color = EffectFx.BULLET_TINTS[kind]
		tint += Color(c.r, c.g, c.b, 0.0)
	modulate = Color(tint.r / kinds.size(), tint.g / kinds.size(), tint.b / kinds.size(), 1.0)   # 2+ elements = averaged colour

func _physics_process(delta: float) -> void:
	global_position += global_transform.x * speed * delta

func _on_bullet_life_time_timeout() -> void:
	queue_free()


func _apply_effects(enemy: Node2D) -> void:
	# has_method() keeps the old enemy.gd (which has no effects) from erroring
	if burn_ratio > 0.0 and enemy.has_method("apply_burn"):
		enemy.apply_burn(damage * burn_ratio)
	if slow_amount > 0.0 and enemy.has_method("apply_slow"):
		enemy.apply_slow(slow_amount)
	if chain_jumps > 0:
		# Chains from the enemy that was hit, even if this hit killed it
		LightningChain.start(enemy, maxi(1, roundi(damage * chain_damage_ratio)), chain_jumps)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy"):
		if body.has_died:
			return  # dead enemies don't consume pierce
		body.take_damage(damage, crit_tier)
		_apply_effects(body)
		has_pierced += 1
		if has_pierced >= max_piercing_count + 1:
			queue_free()
		#elif max_piercing_count == 0:
			#queue_free()
			
		else: return
	elif body.is_in_group("Player"):
		return
	else:
		queue_free()  # hit a wall or other solid body
