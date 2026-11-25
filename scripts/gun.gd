extends Sprite2D

####################################################################

@export var weapon_data: WeaponData
@onready var gun_point_pos: Marker2D = $gun_point_pos
#@onready var reload_time: Timer = $reload_time
@onready var time_between_shot: Timer = $time_between_shot
#@onready var current_bullet: int
@onready var camera_2d: Camera2D = $"../Camera2D"

const bullet_scene = preload("res://bullet.tscn")
var can_shoot: bool = true
#var is_reloading: bool = false
var is_crit: bool = false

#var bullet_per_reload: int
var current_damage: int
var current_crit_chance: float
var current_crit_multiplier: float
var current_fire_rate: float
var current_bullet_speed: float
var current_multishot_chance: float
var current_multishot_multiplier: int
#var current_max_bullet: int
var current_bullet_spread: float
#var current_reload_time: float
var current_max_piercing_count: int = 1   # how many enemies it can hit
#signal ammo_update(current_bullet)


####################################################################

func _ready() -> void:
	#current_max_bullet = weapon_data.max_bullet
	current_damage = weapon_data.damage
	current_crit_chance = weapon_data.crit_chance
	current_crit_multiplier = weapon_data.crit_multiplier
	current_fire_rate = weapon_data.fire_rate
	current_bullet_speed = weapon_data.bullet_speed
	current_multishot_chance = weapon_data.multishot_chance
	current_multishot_multiplier = weapon_data.multishot_multiplier
	current_bullet_spread = weapon_data.bullet_spread
	current_max_piercing_count = weapon_data.pierecing_count
	#current_reload_time = weapon_data.reload_duration

	#reload_time.wait_time = current_reload_time
	time_between_shot.wait_time = current_fire_rate
	#current_bullet = current_max_bullet
	#ammo_update.emit(current_bullet)

	
func _process(delta: float) -> void:
	shoot()

#func _on_reload_time_timeout() -> void:
	#match weapon_data.reload_type:
		#WeaponData.ReloadType.MAGAZINE:
			#can_shoot = true
			#is_reloading = false
			#current_bullet = current_max_bullet
			#ammo_update.emit(current_bullet)
			#print("magazine reloaded")

		#WeaponData.ReloadType.PER_BULLET:
			#current_bullet += 1
			#print("shotgun ammo: ", current_bullet)
			#if current_bullet >= current_max_bullet:
				#current_bullet = current_max_bullet
				#is_reloading = false
				#can_shoot = true
				#reload_time.stop()
			#else: reload_time.start()

func _on_time_between_shot_timeout() -> void:
	can_shoot = true

func shoot() -> void:
	#if Input.is_action_pressed("shoot") and can_shoot and current_bullet > 0 and !is_reloading:
	if Input.is_action_pressed("shoot") and can_shoot:
		camera_2d.apply_shake(weapon_data.screen_shake_amount)
		var x: int = 1
		if randf_range(0.0, 100.0) <= current_multishot_chance:
			x *= current_multishot_multiplier
		for n in x:
			bullet_handling()
		can_shoot = false
		#ammo_update.emit(current_bullet)
		#current_bullet -= 1
		time_between_shot.start()
	#if (current_bullet == 0 or Input.is_action_just_pressed("reload")) and !is_reloading and current_bullet < current_max_bullet:
			#reloading_handling()

func bullet_handling() -> void:
	var new_bullet = bullet_scene.instantiate()
	new_bullet.max_piercing_count = current_max_piercing_count
	var final_damage = current_damage
	if randf_range(0.0, 100.0) <= current_crit_chance:
		final_damage = roundi(current_damage * current_crit_multiplier)
	var random_spread = deg_to_rad(randf_range(-current_bullet_spread, current_bullet_spread))
	new_bullet.damage = final_damage
	new_bullet.speed = weapon_data.bullet_speed
	get_tree().current_scene.add_child(new_bullet)
	new_bullet.global_position = gun_point_pos.global_position
	new_bullet.global_rotation = gun_point_pos.global_rotation + random_spread

#func reloading_handling() -> void: 
	#time_between_shot.stop()
	#can_shoot = false
	#is_reloading = true
	#print("reloading")
	#reload_time.start()
