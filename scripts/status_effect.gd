class_name StatusEffects
extends Node2D
# Lives on an enemy and handles its lingering effects: BURN (damage over time) and SLOW.
# (Lightning has no lingering state - it is an instant chain, see lightning_chain.gd.)
# It is a Node2D, not a Node, so the particles it owns follow the enemy's transform.

const BURN_DURATION: float = 3.0
const BURN_TICK: float = 0.5             # seconds between burn damage ticks
const SLOW_DURATION: float = 2.5
const MIN_SPEED_MULT: float = 0.25       # a slow can never take more than 75% of an enemy's speed
const AURA_OFFSET := Vector2(0, -8)      # where the flames / frost sit relative to the enemy origin

var burn_dps: float = 0.0
var slow_amount: float = 0.0

var _enemy: Node2D
var _sprite: CanvasItem
var _burn_left: float = 0.0
var _burn_tick_left: float = 0.0
var _slow_left: float = 0.0
var _fire_fx: CPUParticles2D
var _ice_fx: CPUParticles2D
var _time: float = 0.0
var _was_tinted: bool = false


func setup(enemy: Node2D, sprite: CanvasItem) -> void:
	_enemy = enemy
	_sprite = sprite
	position = AURA_OFFSET


func is_burning() -> bool:
	return _burn_left > 0.0


func is_slowed() -> bool:
	return _slow_left > 0.0


# dps = burn damage per second. A stronger burn replaces a weaker one; either way the timer restarts.
func apply_burn(dps: float) -> void:
	burn_dps = maxf(burn_dps if is_burning() else 0.0, dps)
	if not is_burning():
		_burn_tick_left = BURN_TICK
	_burn_left = BURN_DURATION
	if _fire_fx == null:
		_fire_fx = EffectFx.aura(EffectFx.Kind.FIRE)
		add_child(_fire_fx)
	_fire_fx.emitting = true


# amount = 0.35 means "35% slower"
func apply_slow(amount: float) -> void:
	slow_amount = maxf(slow_amount if is_slowed() else 0.0, amount)
	_slow_left = SLOW_DURATION
	if _ice_fx == null:
		_ice_fx = EffectFx.aura(EffectFx.Kind.ICE)
		add_child(_ice_fx)
	_ice_fx.emitting = true


# Multiply an enemy's movement by this (1.0 = normal speed)
func speed_multiplier() -> float:
	if not is_slowed():
		return 1.0
	return maxf(1.0 - slow_amount, MIN_SPEED_MULT)


func _process(delta: float) -> void:
	if not is_instance_valid(_enemy):
		return
	if _enemy.get("has_died"):
		_clear()
		set_process(false)
		return

	_time += delta
	_update_burn(delta)
	_update_slow(delta)
	_update_look()


func _update_burn(delta: float) -> void:
	if not is_burning():
		return
	_burn_left -= delta
	_burn_tick_left -= delta
	if _burn_tick_left <= 0.0:
		_burn_tick_left += BURN_TICK
		_enemy.take_status_damage(maxi(1, roundi(burn_dps * BURN_TICK)), EffectFx.color(EffectFx.Kind.FIRE))
		if _enemy.get("has_died"):
			return
	if _burn_left <= 0.0:
		burn_dps = 0.0
		_fire_fx.emitting = false


func _update_slow(delta: float) -> void:
	if not is_slowed():
		return
	_slow_left -= delta
	if _slow_left <= 0.0:
		slow_amount = 0.0
		_ice_fx.emitting = false


func _update_look() -> void:
	# Slow the animation too, so chilled enemies also swing at you slower
	if _sprite is AnimatedSprite2D:
		_sprite.speed_scale = speed_multiplier()

	var tint := Color.WHITE
	if is_burning():
		var flicker := 0.5 + 0.15 * sin(_time * 18.0)   # fire flickers
		tint = tint.lerp(EffectFx.ENEMY_TINTS[EffectFx.Kind.FIRE], flicker)
	if is_slowed():
		tint = tint.lerp(EffectFx.ENEMY_TINTS[EffectFx.Kind.ICE], 0.6)

	var tinted := is_burning() or is_slowed()
	if tinted or _was_tinted:   # also runs once on the frame the effect ends, to restore white
		_sprite.modulate = tint
	_was_tinted = tinted


# Called when the enemy dies: stop the particles and put the sprite back to normal
func _clear() -> void:
	burn_dps = 0.0
	slow_amount = 0.0
	_burn_left = 0.0
	_slow_left = 0.0
	if _fire_fx != null:
		_fire_fx.emitting = false
	if _ice_fx != null:
		_ice_fx.emitting = false
	if _sprite is AnimatedSprite2D:
		_sprite.speed_scale = 1.0
	if _was_tinted:
		_sprite.modulate = Color.WHITE
		_was_tinted = false
