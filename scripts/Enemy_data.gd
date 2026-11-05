extends Resource
class_name EnemyData

@export_group("Enemies' Stats")
@export var attack_range: float = 30
@export var enemy_name: String = "Thief"
@export var speed: float = 50
@export var enemy_max_health: int = 50
@export var detection_range: float = 250.0
@export var attack_dmg: int = 5
@export var enemy_attack_interval: float = 1
@export var xp_reward: float = 0.5
@export var enemy_level: int = 1

@export_group("Spawning Stats")
@export var spawn_cost: float = 1.0
@export var enemy_scene: PackedScene
