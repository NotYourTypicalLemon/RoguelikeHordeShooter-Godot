extends Resource
class_name UpgradeData

# Which gun stat this upgrade touches. Each one maps to a current_* var in gun.gd
enum Stat {
	DAMAGE,
	FIRE_RATE,          # NOTE: fire_rate is seconds BETWEEN shots, so smaller = faster
	CRIT_CHANCE,        # percent. Every 100 = one crit tier (gun.gd caps crits at tier 3 = 300%)
	CRIT_MULTIPLIER,
	MULTISHOT_CHANCE,   # percent. Every 100 = one multishot proc, same tier rules as crit chance
	MULTISHOT_COUNT,
	BULLET_SPEED,
	SPREAD,             # degrees, smaller = more accurate
	PIERCING,
	FIRE_CHANCE,        # % chance per bullet to ignite (damage over time)
	ICE_CHANCE,         # % chance per bullet to slow enemies
	LIGHTNING_CHANCE,   # % chance per bullet to chain lightning
}

enum Mode { ADD, MULTIPLY }

# Upgrade rarity. The tier decides which value from `tier_values` is used.
# Want more tiers? Add one here AND one entry to RARITY_NAMES / RARITY_COLORS below,
# plus the three odds arrays at the top of upgrade_screen.gd.
enum Rarity { COMMON, RARE, SUPER_RARE, UNIQUE }

const RARITY_NAMES := ["Common", "Rare", "Super Rare", "Unique"]
const RARITY_COLORS := [Color("9aa3ad"), Color("3d8bff"), Color("b25cff"), Color("ffc928")]   # grey, blue, purple, gold

@export var title: String = "New Upgrade"
# {v} is replaced with the value of the rolled tier, e.g. "+{v}% damage" -> "+35% damage"
@export_multiline var description: String = "+{v} something"
@export var icon: Texture2D
@export var stat: Stat = Stat.DAMAGE
@export var mode: Mode = Mode.ADD
# The lowest rarity this upgrade can appear as. Items in `tier_values` start at this rarity.
@export var first_tier: Rarity = Rarity.COMMON
# One value per rarity, starting at first_tier. e.g. [1.10, 1.20, 1.35, 1.60] with MULTIPLY
# = Common +10%, Rare +20%, Super Rare +35%, Unique +60%.
# Shorter list = the upgrade stops at a lower max rarity.
@export var tier_values: Array[float] = [1.0]


func max_tier() -> int:
	return first_tier + tier_values.size() - 1


func has_tier(tier: int) -> bool:
	return not tier_values.is_empty() and tier >= first_tier and tier <= max_tier()


func value_for(tier: int) -> float:
	return tier_values[clampi(tier, first_tier, max_tier()) - first_tier]


# Takes the stat's current value, returns the new one. The gun decides how to clamp/round it.
func apply_to(current: float, tier: int) -> float:
	var v := value_for(tier)
	match mode:
		Mode.ADD:
			return current + v
		Mode.MULTIPLY:
			return current * v
	return current


func description_for(tier: int) -> String:
	return description.replace("{v}", _format_value(tier))


# Turns the raw value into what the player should read on the card
func _format_value(tier: int) -> String:
	var v := value_for(tier)
	if mode == Mode.MULTIPLY:
		if stat == Stat.FIRE_RATE:
			# the stat is a delay (smaller = faster), so show it as a speed bonus
			return str(roundi((1.0 / v - 1.0) * 100.0))
		return str(roundi(absf(v - 1.0) * 100.0))   # 1.35 -> "35", 0.7 -> "30"
	if is_equal_approx(v, roundf(v)):
		return str(roundi(v))                       # 10.0 -> "10" (no ugly ".0")
	return String.num(v, 2)                         # 0.5 -> "0.5", 0.25 -> "0.25"


# Lets us build upgrades in code (used for the fallback pool in upgrade_screen.gd)
static func make(p_title: String, p_description: String, p_icon: Texture2D, p_stat: Stat, p_mode: Mode, p_values: Array, p_first_tier: Rarity = Rarity.COMMON) -> UpgradeData:
	var u := UpgradeData.new()
	u.title = p_title
	u.description = p_description
	u.icon = p_icon
	u.stat = p_stat
	u.mode = p_mode
	u.first_tier = p_first_tier
	u.tier_values.assign(p_values)
	return u
