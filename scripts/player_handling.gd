extends CharacterBody2D

@export var moving_speed: float = 130
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var gun = $gun
@onready var gun_pivot: Marker2D = $gun_pivot


@export_group("Player's Stats")
@export var gun_hold_distance: float
@export var player_max_health: int = 100
@export var player_current_xp: float = 0
@export var acceleration_speed: float = 200
@export var iframe_duration: float = 1
@export var camera_shake_amount: float = 5
@export var damage_number_offset: Vector2 = Vector2(0, -24)   # where the red number appears above the player

@export_group("Player's XP")
@export var base_xp_cap: float = 100
@export var xp_growth_multiplier: float = 1.25
var current_xp_cap: float
var player_current_level: int = 1
var current_xp: float = 0
var xp_to_next_level


@onready var player_collision: CollisionShape2D = $player_collision
@onready var player_iframe_after_damaged: Timer = $player_iframe_after_damaged
@onready var is_invicible: bool = false
var player: Node2D = null
var has_died: bool = false
@onready var pause_game_after_player_dies: Timer = $pause_game_after_player_dies
@onready var camera_2d: Camera2D = $Camera2D
@onready var effect_animation: AnimatedSprite2D = $effect_animation


var player_current_health: int
var player_current_speed: float
signal update_health(player_current_health, player_max_health)
signal leveled_up(levels_gained: int)

var current_weapon_slot = 1

func _ready() -> void:
	current_xp_cap = base_xp_cap
	xp_to_next_level = current_xp_cap
	player_iframe_after_damaged.wait_time = iframe_duration
	player_current_health = player_max_health
	player_current_speed = moving_speed

func _physics_process(delta: float) -> void:

	if !has_died:
		gun_handling()
		#new_gunhandling()
		get_input(delta)
		move_and_slide()
	else: return
	animation_handling()
	
	

func animation_handling() -> void:
	if !has_died:
		if velocity != Vector2.ZERO:
			animated_sprite_2d.play("running")
		else: animated_sprite_2d.play("default")
	elif has_died: animated_sprite_2d.play("die")

func get_input(delta: float) -> void:
		var direction := Input.get_vector("left", "right", "up", "down")
		velocity = velocity.move_toward(direction * player_current_speed, acceleration_speed * delta)
	
func gun_handling() -> void:
	var mouse_direction := gun_pivot.global_position.direction_to(get_global_mouse_position())
	gun.global_position = gun_pivot.global_position + mouse_direction * gun_hold_distance
	#gun.scale.y = 0.5 if mouse_direction.x > 0 else -0.5
	if mouse_direction.x > 0:
		gun.flip_v = false
		animated_sprite_2d.flip_h = false
	else:
		gun.flip_v = true
		animated_sprite_2d.flip_h = true
	gun.look_at(get_global_mouse_position())
	
#func new_gunhandling() -> void:
	#var mouse_direction := gun_pivot.global_position.direction_to(get_global_mouse_position())
	#if mouse_direction.x > 0:
		#gun.flip_v = false
		#animated_sprite_2d.flip_h = false
	#else:
		#gun.flip_v = true
		#animated_sprite_2d.flip_h = true
	#gun.look_at(get_global_mouse_position())

func take_damage(amount: int):
	if is_invicible == false:
		player_collision.set_deferred("disabled", true)
		camera_2d.apply_shake(camera_shake_amount)
		player_current_health -= amount
		DamageNumber.spawn(get_tree().current_scene, global_position + damage_number_offset, amount, 0, DamageNumber.PLAYER_HIT_COLOR)
		player_iframe_after_damaged.start()
		is_invicible = true
		animated_sprite_2d.set_deferred("modulate", "ffffff97")
		update_health.emit(player_current_health)
	elif is_invicible == true:
		return
	if (player_current_health <= 0):
		die()

func die() -> void:
	has_died = true
	animated_sprite_2d.play("die")
	print("player has died")
	pause_game_after_player_dies.start()


func _on_player_iframe_after_damaged_timeout() -> void:
	player_collision.set_deferred("disabled", false)
	is_invicible = false
	animated_sprite_2d.set_deferred("modulate", "ffffff")


func _on_pause_game_after_player_dies_timeout() -> void:
	get_tree().paused = true
	
	
func gain_xp(xp_amount: float) -> void:
	print("Player gain: ", xp_amount, "xp! Player now have: ",current_xp, " total xp. Next level require: ", current_xp_cap)
	current_xp += xp_amount
	check_level_up()

func check_level_up() -> void:
	var levels_gained := 0
	while current_xp >= xp_to_next_level:
		current_xp -= xp_to_next_level
		player_current_level += 1
		levels_gained += 1
		xp_to_next_level = ceil(xp_to_next_level * xp_growth_multiplier)
	# Only fire when we actually levelled (before, this ran on EVERY xp pickup)
	if levels_gained > 0:
		level_up(levels_gained)

func level_up(levels_gained: int = 1) -> void:
	effect_animation.play("level_up")
	leveled_up.emit(levels_gained)
	print("======================")
	print("LEVEL UP!")
	print("Current Level: ", player_current_level)
	print("XP remaining: ", current_xp)
	print("XP required: ", xp_to_next_level)
	print("======================")

func switch_weapon() -> void:
	pass
