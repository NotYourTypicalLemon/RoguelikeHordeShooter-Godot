extends Resource
class_name WeaponData

@export_group("Weapon Information")
@export var weapon_name: String = "Pistol"


@export_group("Combat Statistics")
@export var damage: int = 10
@export var max_bullet: int = 7
@export var fire_interval: float = 0.3
@export var reload_duration: float = 1.5
@export var crit_multiplier: float = 1.5
@export var crit_chance: float = 0
@export var multishot_multiplier: int = 1
@export var multishot_chance: float = 0
@export var bullet_spread: float = 5
@export var pierecing_count: int = 8
@export var screen_shake_amount: float = 0.4
enum ReloadType { MAGAZINE, PER_BULLET }
@export var reload_type: ReloadType = ReloadType.MAGAZINE


@export_group("Bullet Statistics")
@export var bullet_speed: float = 800.0
