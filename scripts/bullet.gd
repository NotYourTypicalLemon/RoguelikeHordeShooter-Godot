extends Area2D

@onready var GUN = preload("res://gun.tscn")
@export var damage: int = 1
@export var speed: float = 800.0
var has_pierced: int = 0
var crit_tier: int = 0   # 0 = normal hit, 1+ = crit tier (set by gun.gd)
var max_piercing_count: int


@onready var bullet_life_time: Timer = $bullet_life_time

func _ready() -> void:
	bullet_life_time.one_shot = true
	bullet_life_time.start()

func _physics_process(delta: float) -> void:
	global_position += global_transform.x * speed * delta

func _on_bullet_life_time_timeout() -> void:
	queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy"):
		if body.has_died:
			return  # dead enemies don't consume pierce
		body.take_damage(damage, crit_tier)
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
