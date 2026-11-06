extends CharacterBody2D

@export var moving_speed: float = 130
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var gun: Sprite2D = $gun
@onready var gun_pivot: Marker2D = $gun_pivot
@export var gun_hold_distance: float
@export var player_max_health: int = 100
@export var player_current_xp: float = 0
@export var acceleration_speed: float = 200

@onready var player_collision: CollisionShape2D = $player_collision
@onready var player_iframe_after_damaged: Timer = $player_iframe_after_damaged
@onready var is_invicible: bool = false
var player: Node2D = null
var has_died: bool = false
@onready var pause_game_after_player_dies: Timer = $pause_game_after_player_dies
@onready var camera_2d: Camera2D = $Camera2D
@export var camera_shake_amount: float = 5

var player_current_health: int
var player_current_speed: float


func _ready() -> void:
	
	player_current_health = player_max_health
	player_current_speed = moving_speed

func _physics_process(delta: float) -> void:
	if !has_died:
		gun_handling()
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

func take_damage(amount: int):
	if is_invicible == false:
		camera_2d.apply_shake(camera_shake_amount)
		player_current_health -= amount
		player_iframe_after_damaged.start()
		is_invicible = true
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
	is_invicible = false


func _on_pause_game_after_player_dies_timeout() -> void:
	get_tree().paused = true
