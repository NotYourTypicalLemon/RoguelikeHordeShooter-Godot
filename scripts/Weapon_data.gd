extends Resource
class_name WeaponData

@export_group("Weapon Information")
@export var weapon_name: String = "Pistol"


@export_group("Combat Statistics")
@export var damage: int = 10
@export var magazine_size: int = 7
@export var fire_interval: float = 0.3
@export var reload_duration: float = 1.5
@export var crit_multiplier: float = 1.5
@export var crit_chance: float = 20
@export var multishot_multiplier: int = 1
@export var multishot_chance: float = 20
@export var bullet_spread: float = 20



@export_group("Bullet Statistics")
@export var bullet_speed: float = 800.0
