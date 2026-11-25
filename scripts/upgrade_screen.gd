extends CanvasLayer

@export var upgrade_pool: Array[UpgradeData] = []
const CHOICES_PER_LEVEL: int = 3   # the screen always offers exactly this many cards

@onready var title_label: Label = $Center/VBox/TitleLabel
@onready var cards: HBoxContainer = $Center/VBox/Cards

var player: Node2D = null
var pending_level_ups: int = 0   # level-ups waiting for the player to pick
var is_open: bool = false


func _ready() -> void:
	# This node must keep running while the tree is paused, otherwise the buttons are dead.
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()

	player = get_tree().get_first_node_in_group("Player")
	if player == null:
		push_warning("UpgradeScreen: no node in group 'Player'")
		return
	player.leveled_up.connect(_on_player_leveled_up)

	if upgrade_pool.is_empty():
		return


func _on_player_leveled_up(levels_gained: int) -> void:
	pending_level_ups += levels_gained
	if not is_open:
		_open_next()


# Shows one upgrade choice. Called again after each pick while level-ups are still pending.
func _open_next() -> void:
	if pending_level_ups <= 0:
		_close()
		return

	pending_level_ups -= 1
	is_open = true
	get_tree().paused = true
	show()

	title_label.text = "LEVEL UP!"
	if pending_level_ups > 0:
		title_label.text += "  (+%d more)" % pending_level_ups

	# remove_child (not just queue_free) so old cards are gone immediately
	for child in cards.get_children():
		cards.remove_child(child)
		child.queue_free()

	for upgrade in _roll_choices():
		cards.add_child(_make_card(upgrade))

	# Lets keyboard / controller players pick too
	if cards.get_child_count() > 0:
		cards.get_child(0).grab_focus.call_deferred()


func _close() -> void:
	is_open = false
	hide()
	get_tree().paused = false


func _make_card(upgrade: UpgradeData) -> Button:
	var card := Button.new()
	card.custom_minimum_size = Vector2(160, 90)
	card.text = "%s\n\n%s" % [upgrade.title, upgrade.description]
	card.pressed.connect(_on_card_picked.bind(upgrade))
	return card


func _on_card_picked(upgrade: UpgradeData) -> void:
	player.gun.apply_upgrade(upgrade)
	print("Picked upgrade: ", upgrade.title)
	_open_next()


# Always returns CHOICES_PER_LEVEL upgrades.
func _roll_choices() -> Array[UpgradeData]:
	var result: Array[UpgradeData] = _pick_unique(_valid_upgrades(upgrade_pool), CHOICES_PER_LEVEL)

	# Your pool has fewer than 3 usable upgrades? Top up from the built-in ones,
	# skipping any with the same title as a card already chosen.
	if result.size() < CHOICES_PER_LEVEL:
		var taken: Array[String] = []
		for u in result:
			taken.append(u.title)
		var extra: Array[UpgradeData] = []
		for u in _valid_upgrades(_default_pool()):
			if not taken.has(u.title):
				extra.append(u)
		result.append_array(_pick_unique(extra, CHOICES_PER_LEVEL - result.size()))

	return result


func _valid_upgrades(source: Array[UpgradeData]) -> Array[UpgradeData]:
	var valid: Array[UpgradeData] = []
	for u in source:
		if u != null and u.weight > 0.0:
			valid.append(u)
	return valid


# Weighted pick WITHOUT replacement, so the cards are always different from each other.
func _pick_unique(pool: Array[UpgradeData], count: int) -> Array[UpgradeData]:
	var remaining: Array[UpgradeData] = pool.duplicate()
	var result: Array[UpgradeData] = []
	while result.size() < count and not remaining.is_empty():
		var total := 0.0
		for u in remaining:
			total += u.weight

		var roll := randf() * total
		var picked: UpgradeData = remaining.back()   # safety net for float rounding
		for u in remaining:
			roll -= u.weight
			if roll <= 0.0:
				picked = u
				break

		result.append(picked)
		remaining.erase(picked)
	return result


 #Used when the upgrade_pool isn't filled in the inspector, so you can test immediately.
func _default_pool() -> Array[UpgradeData]:
	var list: Array[UpgradeData] = [
		#UpgradeData.make("Heavy Rounds", "+25% damage", UpgradeData.Stat.DAMAGE, UpgradeData.Mode.MULTIPLY, 1.25),
		#UpgradeData.make("Rapid Fire", "~15% faster shooting", UpgradeData.Stat.FIRE_RATE, UpgradeData.Mode.MULTIPLY, 0.87),
		#UpgradeData.make("Sharpshooter", "+10% crit chance", UpgradeData.Stat.CRIT_CHANCE, UpgradeData.Mode.ADD, 10.0),
		#UpgradeData.make("Brutal Crits", "+0.5x crit damage", UpgradeData.Stat.CRIT_MULTIPLIER, UpgradeData.Mode.ADD, 0.5),
		#UpgradeData.make("Lucky Shots", "+10% multishot chance", UpgradeData.Stat.MULTISHOT_CHANCE, UpgradeData.Mode.ADD, 10.0),
		#UpgradeData.make("Double Barrel", "+1 bullet on multishot", UpgradeData.Stat.MULTISHOT_COUNT, UpgradeData.Mode.ADD, 1.0, 0.5),
		#UpgradeData.make("Steady Hands", "-30% bullet spread", UpgradeData.Stat.SPREAD, UpgradeData.Mode.MULTIPLY, 0.7),
		#UpgradeData.make("Piercing Rounds", "+1 pierce", UpgradeData.Stat.PIERCING, UpgradeData.Mode.ADD, 1.0),
		#UpgradeData.make("Velocity", "+20% bullet speed", UpgradeData.Stat.BULLET_SPEED, UpgradeData.Mode.MULTIPLY, 1.2),
	]
	return list
