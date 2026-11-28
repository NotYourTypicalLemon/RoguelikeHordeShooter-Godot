class_name Gun
extends Sprite2D

####################################################################

@export var weapon_data: WeaponData
@onready var gun_point_pos: Marker2D = $gun_point_pos
#@onready var reload_time: Timer = $reload_time
@onready var time_between_shot: Timer = $time_between_shot
#@onready var current_bullet: int
@onready var camera_2d: Camera2D = $"../Camera2D"

const bullet_scene = preload("res://bullet.tscn")
const MIN_FIRE_INTERVAL: float = 0.05   # floor so fire rate upgrades can never reach 0
const MAX_CRIT_TIER: int = 3            # yellow, orange, red. Crit chance above 300% adds nothing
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

# Elemental effects: chance is per BULLET, in percent (0-100)
var current_fire_chance: float
var current_burn_ratio: float          # burn damage per second, as a fraction of the hit's damage
var current_ice_chance: float
var current_slow_amount: float         # 0.35 = 35% slower
var current_lightning_chance: float
var current_chain_count: int           # extra enemies the bolt jumps to
var current_chain_damage_ratio: float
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
	current_fire_chance = weapon_data.fire_chance
	current_burn_ratio = weapon_data.burn_damage_ratio
	current_ice_chance = weapon_data.ice_chance
	current_slow_amount = weapon_data.slow_amount
	current_lightning_chance = weapon_data.lightning_chance
	current_chain_count = weapon_data.chain_count
	current_chain_damage_ratio = weapon_data.chain_damage_ratio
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
		# Multishot tiers: every full 100% = one guaranteed "proc", the leftover % is a chance for one more.
		# Each proc adds (multiplier - 1) extra bullets, so tier 1 behaves exactly like before.
		var shot_tier := roll_tier(current_multishot_chance)
		var shot_count := 1 + shot_tier * (maxi(1, current_multishot_multiplier) - 1)
		for n in shot_count:
			bullet_handling()
		can_shoot = false
		#ammo_update.emit(current_bullet)
		#current_bullet -= 1
		time_between_shot.start()
	#if (current_bullet == 0 or Input.is_action_just_pressed("reload")) and !is_reloading and current_bullet < current_max_bullet:
			#reloading_handling()

# Warframe-style tier roll. Whole hundreds are guaranteed, the remainder is the chance of one more:
#    85%  -> 85% chance of tier 1, otherwise tier 0
#   100%  -> always tier 1
#   185%  -> tier 1 guaranteed + 85% chance of tier 2
#   300%  -> always tier 3
# max_tier caps the result (crit passes 3, multishot passes nothing so it stays uncapped)
static func roll_tier(chance_percent: float, max_tier: int = -1) -> int:
	var tier := int(chance_percent / 100.0)
	var leftover := fmod(chance_percent, 100.0)
	if randf_range(0.0, 100.0) < leftover:
		tier += 1
	tier = maxi(tier, 0)
	if max_tier >= 0:
		tier = mini(tier, max_tier)
	return tier


func bullet_handling() -> void:
	var new_bullet = bullet_scene.instantiate()
	new_bullet.max_piercing_count = current_max_piercing_count
	var final_damage = current_damage
	# Crit tiers: tier 0 = no crit, tier N deals damage * (1 + N * (crit_multiplier - 1))
	# e.g. 2.0x crit multiplier: tier 1 = 2x, tier 2 = 3x, tier 3 = 4x
	var crit_tier := roll_tier(current_crit_chance, MAX_CRIT_TIER)
	if crit_tier > 0:
		final_damage = roundi(current_damage * (1.0 + crit_tier * (current_crit_multiplier - 1.0)))
	var random_spread = deg_to_rad(randf_range(-current_bullet_spread, current_bullet_spread))
	new_bullet.damage = final_damage
	new_bullet.crit_tier = crit_tier
	new_bullet.speed = current_bullet_speed
	# Elemental procs are rolled per bullet, so the bullet itself carries (and shows) its effect
	if randf_range(0.0, 100.0) < current_fire_chance:
		new_bullet.burn_ratio = current_burn_ratio
	if randf_range(0.0, 100.0) < current_ice_chance:
		new_bullet.slow_amount = current_slow_amount
	if randf_range(0.0, 100.0) < current_lightning_chance:
		new_bullet.chain_jumps = current_chain_count
		new_bullet.chain_damage_ratio = current_chain_damage_ratio
	get_tree().current_scene.add_child(new_bullet)
	new_bullet.global_position = gun_point_pos.global_position
	new_bullet.global_rotation = gun_point_pos.global_rotation + random_spread

#func reloading_handling() -> void: 
	#time_between_shot.stop()
	#can_shoot = false
	#is_reloading = true
	#print("reloading")
	#reload_time.start()


# Called by upgrade_screen.gd when the player picks a card.
# We only ever touch the current_* values - never weapon_data, which is a shared
# Resource and would permanently change the .tres for every weapon/run using it.
func apply_upgrade(upgrade: UpgradeData, tier: int = 0) -> void:
	match upgrade.stat:
		UpgradeData.Stat.DAMAGE:
			current_damage = maxi(1, roundi(upgrade.apply_to(current_damage, tier)))
		UpgradeData.Stat.FIRE_RATE:
			current_fire_rate = maxf(MIN_FIRE_INTERVAL, upgrade.apply_to(current_fire_rate, tier))
			time_between_shot.wait_time = current_fire_rate   # timer only reads this on its next start()
		UpgradeData.Stat.CRIT_CHANCE:
			current_crit_chance = clampf(upgrade.apply_to(current_crit_chance, tier), 0.0, MAX_CRIT_TIER * 100.0)   # 300% = guaranteed max tier
		UpgradeData.Stat.CRIT_MULTIPLIER:
			current_crit_multiplier = upgrade.apply_to(current_crit_multiplier, tier)
		UpgradeData.Stat.MULTISHOT_CHANCE:
			current_multishot_chance = maxf(0.0, upgrade.apply_to(current_multishot_chance, tier))   # no upper cap: >100% raises the tier
		UpgradeData.Stat.MULTISHOT_COUNT:
			current_multishot_multiplier = maxi(1, roundi(upgrade.apply_to(current_multishot_multiplier, tier)))
		UpgradeData.Stat.BULLET_SPEED:
			current_bullet_speed = upgrade.apply_to(current_bullet_speed, tier)
		UpgradeData.Stat.SPREAD:
			current_bullet_spread = maxf(0.0, upgrade.apply_to(current_bullet_spread, tier))
		UpgradeData.Stat.PIERCING:
			current_max_piercing_count = maxi(0, roundi(upgrade.apply_to(current_max_piercing_count, tier)))
		UpgradeData.Stat.FIRE_CHANCE:
			current_fire_chance = clampf(upgrade.apply_to(current_fire_chance, tier), 0.0, 100.0)
		UpgradeData.Stat.ICE_CHANCE:
			current_ice_chance = clampf(upgrade.apply_to(current_ice_chance, tier), 0.0, 100.0)
		UpgradeData.Stat.LIGHTNING_CHANCE:
			current_lightning_chance = clampf(upgrade.apply_to(current_lightning_chance, tier), 0.0, 100.0)
