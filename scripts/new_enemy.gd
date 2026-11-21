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

#@export_group("Knockback")
#@export var knock_back_force: float = 250.0     # starting push speed (px/s)
#@export var knockback_decay: float = 1000.0     # how fast the push fades (px/s²)
#@export var knockback_stun_speed: float = 30.0  # chasing is paused while the push is above this

var knockback_velocity: Vector2 = Vector2.ZERO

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
		velocity = direction * enemy_data.speed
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



func take_damage(amount: int) -> void:
	if has_died:
		return
	hit_flash()
	enemy_current_health -= amount
	if enemy_current_health <= 0:
		die()

func die() -> void:
	collision_shape_2d.set_deferred("disabled", true)
	has_died = true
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
