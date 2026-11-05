extends Sprite2D

####################################################################

@export var weapon_data: WeaponData
@onready var gun_point_pos: Marker2D = $gun_point_pos
@onready var reload_time: Timer = $reload_time
@onready var time_between_shot: Timer = $time_between_shot
@onready var current_bullet: int
const bullet_scene = preload("res://bullet.tscn")
var can_shoot: bool = true
var is_reloading: bool = false
var is_crit: bool = false


####################################################################

func _ready() -> void:
	reload_time.wait_time = weapon_data.reload_duration
	time_between_shot.wait_time = weapon_data.fire_interval
	current_bullet = weapon_data.magazine_size

func _process(delta: float) -> void:
	shoot()


func _on_reload_time_timeout() -> void:
	print("gun is reloaded")
	can_shoot = true
	is_reloading = false
	current_bullet = weapon_data.magazine_size


func _on_time_between_shot_timeout() -> void:
	can_shoot = true
	
func shoot() -> void:
	if Input.is_action_pressed("shoot") and can_shoot and current_bullet > 0 and !is_reloading:
		var new_bullet = bullet_scene.instantiate()
		var final_damage = weapon_data.damage
		if randf_range(0.0, 100.0) <= weapon_data.crit_chance:
			final_damage *= weapon_data.crit_multiplier
			print("crit!")
		var random_spread = deg_to_rad(randf_range(-weapon_data.bullet_spread, weapon_data.bullet_spread))
		new_bullet.damage = final_damage
		new_bullet.speed = weapon_data.bullet_speed
		get_tree().current_scene.add_child(new_bullet)
		new_bullet.global_position = gun_point_pos.global_position
		new_bullet.global_rotation = gun_point_pos.global_rotation + random_spread
		can_shoot = false
		current_bullet -= 1
		time_between_shot.start()
	if current_bullet == 0 and !is_reloading:
		can_shoot = false
		is_reloading = true
		print("reloading")
		reload_time.start()
		
		
	
