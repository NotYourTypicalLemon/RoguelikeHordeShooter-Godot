extends Area2D

@export var damage: int
@export var speed: float = 800
@onready var bullet_life_time: Timer = $bullet_life_time
var enemy: Node2D = null
const Gun = preload("res://scripts/gun.gd")



func _ready() -> void:
		bullet_life_time.start()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	global_position += global_transform.x * speed * delta


func _on_bullet_life_time_timeout() -> void:
	queue_free()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemy") and !body.has_died:
		body.take_damage(damage)
		queue_free()
		print(body.enemy_current_health)
	else: return
	
