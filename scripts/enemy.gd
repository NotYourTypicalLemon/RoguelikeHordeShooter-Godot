extends CharacterBody2D

signal died(power_cost: float)
@export var enemy_data: EnemyData
@onready var enemy_collision: CollisionShape2D = $CollisionShape2D
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var attack_interval: Timer = $attack_interval
@onready var attack_range_collision: CollisionShape2D = $attack_range/CollisionShape2D
var enemy_current_health: int
var has_died = false
@onready var despawn_after_time: Timer = $despawn_after_time
var player: Node2D = null
var can_attack: bool = true
var is_crit: bool = false
const XP_COIN: PackedScene = preload("res://xp_coin.tscn")


func _ready() -> void:
	enemy_current_health = enemy_data.enemy_max_health
	attack_interval.wait_time = enemy_data.enemy_attack_interval


func _physics_process(delta: float) -> void:
	if !has_died:
		# Find player
		if player == null:
			player = get_tree().get_first_node_in_group("Player")
		if player == null:
			return
		var distance = global_position.distance_to(player.global_position)
		if distance > enemy_data.attack_range and !has_died:
			var direction = global_position.direction_to(player.global_position)
			velocity = direction * enemy_data.speed
		else:
			velocity = Vector2.ZERO
		move_and_slide()
		if velocity != Vector2.ZERO:
			animated_sprite_2d.play("running")
			if velocity.x > 0:
				animated_sprite_2d.flip_h = false
			elif velocity.x < 0:
				animated_sprite_2d.flip_h = true
		elif velocity == Vector2.ZERO and !has_died: 
			animated_sprite_2d.play("idle")
	else: return
	



func _on_attack_range_body_entered(body: Node2D) -> void:
	if body == player:
		attack_interval.start()



func _on_attack_interval_timeout() -> void:
	if can_attack and !player.has_died:
		print("enemy is attacking")
		player.take_damage(enemy_data.attack_dmg)
		print("player takes ", enemy_data.attack_dmg, " damages! Player remaining health: ", player.player_current_health)
		if player.player_current_health <= 0:
			attack_interval.stop()
			print("enemy has stopped attacking")
			return



func _on_attack_range_body_exited(body: Node2D) -> void:
	if body == player:
		attack_interval.stop()

func take_damage(amount: int) -> void:
	if has_died:
		return

	enemy_current_health -= amount

	if enemy_current_health <= 0:
		die()
		return

func die() -> void:
	animated_sprite_2d.set_deferred("z_index", -100)
	enemy_collision.set_deferred("disabled", true)
	despawn_after_time.start()
	has_died = true
	can_attack = false
	velocity = Vector2.ZERO
	animated_sprite_2d.play("die")
	print("enemy has died!")
	died.emit(enemy_data.spawn_cost)
	var new_xp_coin = XP_COIN.instantiate()
	get_tree().current_scene.add_child(new_xp_coin)
	new_xp_coin.global_position = global_position

func _on_despawn_after_time_timeout() -> void:
	queue_free()
	
