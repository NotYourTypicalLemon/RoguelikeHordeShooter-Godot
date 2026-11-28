class_name LightningChain
extends RefCounted
# Instant chain lightning: when a shocking bullet hits an enemy, a bolt jumps to the nearest
# unhit enemies, one hop at a time, each hop a little weaker than the last.

const CHAIN_RADIUS: float = 120.0        # how far a bolt can jump (pixels)
const HOP_DELAY: float = 0.07            # seconds between hops, so you can SEE it travel
const DAMAGE_FALLOFF: float = 0.85       # each hop deals 85% of the previous hop
const BOLT_OFFSET := Vector2(0, -10)     # aim at the middle of the enemy, not its feet


# source = the enemy the bullet hit. damage = what the FIRST jump deals. jumps = how many hops.
static func start(source: Node2D, damage: int, jumps: int) -> void:
	var tree := source.get_tree()
	var hit: Array[Node2D] = [source]
	var from_pos := source.global_position
	var current: Node2D = source
	var hop_damage := float(damage)
	var delay := 0.0

	# Work out the whole route NOW (so two bolts never fight over the same enemy)...
	for i in jumps:
		var next := _nearest_enemy(tree, current.global_position, hit)
		if next == null:
			break
		hit.append(next)
		delay += HOP_DELAY
		# ...then play each hop back with a delay. `false` = the timer respects pause.
		tree.create_timer(delay, false).timeout.connect(
			_hop.bind(from_pos, next.get_instance_id(), maxi(1, roundi(hop_damage)), tree))
		from_pos = next.global_position
		current = next
		hop_damage *= DAMAGE_FALLOFF


static func _nearest_enemy(tree: SceneTree, pos: Vector2, exclude: Array[Node2D]) -> Node2D:
	var best: Node2D = null
	var best_dist := CHAIN_RADIUS * CHAIN_RADIUS
	for e in tree.get_nodes_in_group("enemy"):
		if exclude.has(e) or e.get("has_died"):
			continue
		var d: float = pos.distance_squared_to(e.global_position)
		if d < best_dist:
			best_dist = d
			best = e
	return best


# Runs when a hop's timer fires. The target may have died or been freed in the meantime,
# so we look it up by id instead of holding the node.
static func _hop(from_pos: Vector2, target_id: int, damage: int, tree: SceneTree) -> void:
	var target := instance_from_id(target_id) as Node2D
	if target == null or not is_instance_valid(target) or target.get("has_died"):
		return
	if tree.current_scene == null:
		return
	_spawn_bolt(tree.current_scene, from_pos + BOLT_OFFSET, target.global_position + BOLT_OFFSET)
	if target.has_method("take_status_damage"):
		target.take_status_damage(damage, EffectFx.color(EffectFx.Kind.LIGHTNING), true)


# ---------------------------------------------------------------- visuals

static func _spawn_bolt(parent: Node, a: Vector2, b: Vector2) -> void:
	var bolt := Node2D.new()
	bolt.z_index = 90   # above enemies, below damage numbers (100)
	parent.add_child(bolt)
	bolt.global_position = Vector2.ZERO   # points below are in world space

	var glow_mat := CanvasItemMaterial.new()
	glow_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var lines: Array[Line2D] = []
	# A wide soft line under a thin bright one = a glowing bolt
	for layer in [[9.0, Color(EffectFx.color(EffectFx.Kind.LIGHTNING), 0.35)], [2.5, Color("fffbe0")]]:
		var line := Line2D.new()
		line.width = layer[0]
		line.default_color = layer[1]
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.material = glow_mat
		line.points = _jagged(a, b)
		bolt.add_child(line)
		lines.append(line)

	# Re-roll the zig-zag once for a flicker, then fade out
	var t := bolt.create_tween()
	t.tween_interval(0.07)
	t.tween_callback(func() -> void:
		var pts := _jagged(a, b)
		for l in lines:
			l.points = pts)
	t.tween_property(bolt, "modulate:a", 0.0, 0.18)
	t.tween_callback(bolt.queue_free)


static func _jagged(a: Vector2, b: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array([a])
	var dir := b - a
	var dist := dir.length()
	var steps := maxi(2, int(dist / 14.0))
	var normal := dir.orthogonal().normalized()
	for i in range(1, steps):
		pts.append(a + dir * (float(i) / steps) + normal * randf_range(-7.0, 7.0))
	pts.append(b)
	return pts
