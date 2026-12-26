extends Node2D

export(Shape2D) var knockback_shape: Shape2D
export(float, 0.0, 200.0) var smoke_knockback: float = 55.0

var knockback_origin: Vector2 = Vector2.ZERO
var hit_direction: Vector2 = Vector2.ZERO


func _ready() -> void:
	# 特效入树就放烟，不依赖动画关键帧或全局粒子开关。
	$AshEdge.emitting = true
	$BlackSmoke.emitting = true


func _physics_process(_delta: float) -> void:
	set_physics_process(false)
	if knockback_shape == null or smoke_knockback <= 0.0:
		return
	var query: Physics2DShapeQueryParameters = Physics2DShapeQueryParameters.new()
	query.set_shape(knockback_shape)
	query.transform = global_transform
	query.collision_layer = Utils.ENEMIES_BIT
	query.collide_with_bodies = true
	query.collide_with_areas = false
	var space: Physics2DDirectSpaceState = get_world_2d().direct_space_state
	var limit: int = 32
	var hits: Array = space.intersect_shape(query, limit)
	while hits.size() == limit:
		limit *= 2
		hits = space.intersect_shape(query, limit)
	for hit in hits:
		var target: Node2D = hit.collider
		if not is_instance_valid(target) or not "enemy_id" in target or target.dead or target._pending_die or target._is_charmed:
			continue
		var direction: Vector2 = knockback_origin.direction_to(target.global_position)
		if direction == Vector2.ZERO:
			direction = hit_direction.normalized() if hit_direction != Vector2.ZERO else Vector2.UP
		# 只交给原版的击退衰减和抗性，不触发伤害或二次命中。
		target.knockback_vector = direction * smoke_knockback
