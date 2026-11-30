extends CharacterBody2D

@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D

@export var enemy_data: EnemyData

enum EnemyState { IDLE, CHASE, ATTACK }

var current_enemy_state: EnemyState = EnemyState.IDLE
var player: Node2D = null
var enemy_current_health: float
var has_died: bool = false
var current_hit_frame: int
@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D
const XP_COIN = preload("res://xp_coin.tscn")
var flash_tween: Tween


@onready var seperation_area: Area2D = $seperation_area
@export var separation_radius: float = 24.0
@export var separation_strength: float = 1.5
var lateral_bias: float
@export var damage_number_offset: Vector2 = Vector2(0, -20)   # where the number appears, relative to the enemy origin
@export var crit_shake_amount: float = 3.0                    # camera shake for a tier 1 crit (higher tiers shake more)
var _last_number: DamageNumber = null                         # most recent number, so quick hits can merge into it

#@export_group("Knockback")
#@export var knock_back_force: float = 250.0     # starting push speed (px/s)
#@export var knockback_decay: float = 1000.0     # how fast the push fades (px/s²)
#@export var knockback_stun_speed: float = 30.0  # chasing is paused while the push is above this

var knockback_velocity: Vector2 = Vector2.ZERO
var status_effects: StatusEffects   # burn / slow, created in _ready()

var is_attacking: bool = false
@onready var despawn_after_time: Timer = $despawn_after_time
@onready var attack_interval: Timer = $attack_interval

signal died(power_cost: float)

func _ready() -> void:
	lateral_bias = randf_range(-0.4, 0.4)
	animated_sprite_2d.sprite_frames = enemy_data.animated_sprite_frame
	attack_interval.wait_time = enemy_data.enemy_attack_interval
	current_hit_frame = enemy_data.hit_frame
	enemy_current_health = enemy_data.enemy_max_health
	player = get_tree().get_first_node_in_group("Player")
	status_effects = StatusEffects.new()
	add_child(status_effects)
	status_effects.setup(self, animated_sprite_2d)

func _physics_process(delta: float) -> void:
	if is_instance_valid(player) and !has_died:
		animated_sprite_2d.flip_h = player.global_position.x < global_position.x
	if has_died:
		return

	match current_enemy_state:
		EnemyState.IDLE:
			enemy_idle()
		EnemyState.CHASE:
			enemy_chase()
		EnemyState.ATTACK:
			enemy_attack()
			
	move_and_slide()

func enemy_idle() -> void:
	velocity = Vector2.ZERO
	animated_sprite_2d.play("idle")
	if is_instance_valid(player) and not player.has_died:
		current_enemy_state = EnemyState.CHASE

func enemy_chase() -> void:
	if not is_instance_valid(player) or player.has_died:
		current_enemy_state = EnemyState.IDLE
		attack_interval.stop()
		return

	var distance = global_position.distance_to(player.global_position)
	if distance > enemy_data.attack_range:
		var to_player := global_position.direction_to(player.global_position)
		to_player += to_player.orthogonal() * lateral_bias
		var direction := (to_player + get_separation() * separation_strength).normalized()
		velocity = direction * enemy_data.speed * status_effects.speed_multiplier()   # chilled enemies are slower
		attack_interval.stop()
		animated_sprite_2d.play("running")
	else:
		current_enemy_state = EnemyState.ATTACK

func enemy_attack() -> void:
	velocity = Vector2.ZERO

	# Let the current attack animation finish before doing anything else
	if is_attacking:
		return

	if not is_instance_valid(player) or player.has_died:
		current_enemy_state = EnemyState.IDLE
		return

	# Only checked between attacks, so the swing is never cut off
	if global_position.distance_to(player.global_position) > enemy_data.attack_range:
		current_enemy_state = EnemyState.CHASE
		return

	is_attacking = true
	animated_sprite_2d.play("attack")



func take_damage(amount: int, crit_tier: int = 0) -> void:
	if has_died:
		return
	hit_flash()
	_show_damage_number(amount, crit_tier)
	if crit_tier > 0:
		_crit_camera_shake(crit_tier)
	enemy_current_health -= amount
	if enemy_current_health <= 0:
		die()

# --- Elemental effects (called by bullet.gd) ---
func apply_burn(dps: float) -> void:
	if not has_died:
		status_effects.apply_burn(dps)


func apply_slow(amount: float) -> void:
	if not has_died:
		status_effects.apply_slow(amount)


# Damage that isn't a direct bullet hit (burn ticks, chain lightning). Skips the crit shake and
# the number-merging, and only flashes white when asked (burn ticks would flash constantly).
func take_status_damage(amount: int, color: Color, flash: bool = false) -> void:
	if has_died:
		return
	if flash:
		hit_flash()
	DamageNumber.spawn(get_tree().current_scene, global_position + damage_number_offset, amount, 0, color)
	enemy_current_health -= amount
	if enemy_current_health <= 0:
		die()


# Hits landing within DamageNumber.MERGE_WINDOW_MS of each other (shotgun spread, piercing,
# multishot) are added into ONE number instead of spawning a pile of overlapping ones.
func _show_damage_number(amount: int, crit_tier: int) -> void:
	if is_instance_valid(_last_number) and _last_number.can_merge():
		_last_number.merge_hit(amount, crit_tier)
	else:
		# Parent is the level, not this enemy, so the number survives when the enemy despawns
		_last_number = DamageNumber.spawn(get_tree().current_scene, global_position + damage_number_offset, amount, crit_tier)


func _crit_camera_shake(crit_tier: int) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null or not cam.has_method("apply_shake"):
		return
	# apply_shake() OVERWRITES the current strength, so never let a small crit shake cut a bigger one short
	# Higher tiers shake harder: x1.0, x1.5, x2.0 ...
	var strength := crit_shake_amount * (1.0 + 0.5 * (crit_tier - 1))
	cam.apply_shake(maxf(float(cam.get("shake_strength")), strength))


func die() -> void:
	collision_shape_2d.set_deferred("disabled", true)
	has_died = true
	remove_from_group("enemy")

	is_attacking = false
	velocity = Vector2.ZERO
	animated_sprite_2d.play("die")
	despawn_after_time.start()
	died.emit(enemy_data.spawn_cost)
	spawn_xp_coin()

func spawn_xp_coin() -> void:
	var coin = XP_COIN.instantiate()
	coin.global_position = global_position
	get_tree().current_scene.call_deferred("add_child", coin)

func _on_despawn_after_time_timeout() -> void:
	queue_free()


func _on_animated_sprite_2d_frame_changed() -> void:
	if has_died or not is_attacking:
		return
	if animated_sprite_2d.animation != "attack" or animated_sprite_2d.frame != current_hit_frame:
		return
	if not is_instance_valid(player) or player.has_died:
		return

	var dist_now := global_position.distance_to(player.global_position)
	if dist_now <= enemy_data.attack_range:
		player.take_damage(enemy_data.attack_dmg)





func _on_animated_sprite_2d_animation_finished() -> void:
	if animated_sprite_2d.animation != "attack":
		return

	is_attacking = false

	if not is_instance_valid(player) or player.has_died:
		current_enemy_state = EnemyState.IDLE
	elif global_position.distance_to(player.global_position) > enemy_data.attack_range:
		current_enemy_state = EnemyState.CHASE
	# else: stay in ATTACK, and enemy_attack() starts the next swing
	


func hit_flash() -> void:
	var mat := animated_sprite_2d.material as ShaderMaterial
	if mat == null:
		return

	if flash_tween and flash_tween.is_valid():
		flash_tween.kill()  # restart cleanly if hit again mid-flash

	mat.set_shader_parameter("flash_amount", 1)
	flash_tween = create_tween()
	flash_tween.tween_property(mat, "shader_parameter/flash_amount", 0.0, 0.15)

func get_separation() -> Vector2:
	var push := Vector2.ZERO
	for other in seperation_area.get_overlapping_bodies():
		if other == self or other.get("has_died"):
			continue
		var offset: Vector2 = global_position - other.global_position
		var dist := maxf(offset.length(), 0.01)
		# closer neighbours push harder
		push += (offset / dist) * (1.0 - clampf(dist / separation_radius, 0.0, 1.0))
	return push
