extends Resource
class_name UpgradeData

# Which gun stat this upgrade touches. Each one maps to a current_* var in gun.gd
enum Stat {
	DAMAGE,
	FIRE_RATE,          # NOTE: fire_rate is seconds BETWEEN shots, so smaller = faster
	CRIT_CHANCE,        # percent. Every 100 = one crit tier (150 = tier 1 guaranteed + 50% for tier 2)
	CRIT_MULTIPLIER,
	MULTISHOT_CHANCE,   # percent. Every 100 = one multishot proc, same tier rules as crit chance
	MULTISHOT_COUNT,
	BULLET_SPEED,
	SPREAD,             # degrees, smaller = more accurate
	PIERCING,
}

enum Mode { ADD, MULTIPLY }

@export var title: String = "New Upgrade"
@export var description: String = ""
@export var stat: Stat = Stat.DAMAGE
@export var mode: Mode = Mode.ADD
@export var value: float = 1.0
@export var weight: float = 1.0   # higher = shows up more often (same idea as EnemyData.spawn_weight)


# Takes the stat's current value, returns the new one. The gun decides how to clamp/round it.
func apply_to(current: float) -> float:
	match mode:
		Mode.ADD:
			return current + value
		Mode.MULTIPLY:
			return current * value
	return current


# Lets us build upgrades in code (used for the fallback pool in upgrade_screen.gd)
static func make(p_title: String, p_description: String, p_stat: Stat, p_mode: Mode, p_value: float, p_weight: float = 1.0) -> UpgradeData:
	var u := UpgradeData.new()
	u.title = p_title
	u.description = p_description
	u.stat = p_stat
	u.mode = p_mode
	u.value = p_value
	u.weight = p_weight
	return u
