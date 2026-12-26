extends Area2D

signal returned_to_pool(puddle)

export(Array, Texture) var puddle_sprites: Array
export(Array, Texture) var puddle_sprites_outline: Array
export(float) var spawn_duration: float = 0.2
export(float) var despawn_duration: float = 0.3
export(float, 0.05, 10.0, 0.05) var check_interval: float = 1.0
export(Color) var effect_color: Color = Color.darkorange

var player_index: int = -1
var slow_percent: int = 0
var honey_effect: Resource
var _ignition_pending: bool = false

onready var _base_scale: Vector2 = scale
onready var _sprite: Sprite = $Sprite
onready var _outline: Sprite = $Sprite/outline_sprite
onready var _collision: CollisionShape2D = $CollisionShape2D
onready var _tween: Tween = $Tween
onready var _lifetime_timer: Timer = $LifetimeTimer
onready var _despawn_timer: Timer = $DespawnTimer
onready var _check_timer: Timer = $CheckTimer


func _ready() -> void:
	connect("body_entered", self, "_on_body_entered")
	connect("body_exited", self, "_on_body_exited")
	connect("tree_exiting", self, "_clear_slow")


func init_honey(effect: Resource, owner_index: int) -> void:
	_ignition_pending = false
	honey_effect = effect
	player_index = owner_index
	slow_percent = clamp(effect.value, 0, 100)

	if not puddle_sprites.empty():
		var index: int = randi() % puddle_sprites.size()
		_sprite.texture = puddle_sprites[index]
		_outline.texture = puddle_sprites_outline[index] if index < puddle_sprites_outline.size() else null
	_sprite.rotation_degrees = rand_range(0, 360)
	_animate(Vector2.ZERO, _base_scale * effect.puddle_scale, 0.0, 1.0, spawn_duration, true)
	_lifetime_timer.start(effect.puddle_lifetime)
	_check_timer.start(check_interval)


func is_active() -> bool:
	return is_inside_tree() and honey_effect != null


func get_remaining_lifetime() -> float:
	return _lifetime_timer.time_left


func _on_body_entered(body) -> void:
	if honey_effect != null and body.has_method("cubtato_set_honey_slow"):
		body.cubtato_set_honey_slow(self, slow_percent)
		if body.cubtato_can_ignite_honey():
			ignite()


func _on_body_exited(body) -> void:
	if is_instance_valid(body) and body.has_method("cubtato_set_honey_slow"):
		body.cubtato_set_honey_slow(self, 0)


func _on_CheckTimer_timeout() -> void:
	# 兜底检测其他模组直接切换燃烧状态的情况，不按敌人重复结算。
	if honey_effect == null or _ignition_pending:
		return
	for body in get_overlapping_bodies():
		if body.has_method("cubtato_can_ignite_honey") and body.cubtato_can_ignite_honey():
			ignite()
			return


func ignite() -> void:
	if _ignition_pending or honey_effect == null:
		return
	# 同一帧多个敌人进入时只排一次爆炸，避开物理查询刷新期间添加碰撞箱。
	_ignition_pending = true
	call_deferred("_detonate")


func _detonate() -> void:
	if not _ignition_pending or not is_active():
		return
	var effect: Resource = honey_effect
	var index: int = player_index
	var pos: Vector2 = global_position
	despawn()
	var room: Node = get_tree().current_scene
	if is_instance_valid(room) and not room._cleaning_up:
		effect.cubtato_explode_at(pos, index)


func _on_LifetimeTimer_timeout() -> void:
	despawn()


func despawn() -> void:
	if honey_effect == null:
		return
	honey_effect = null
	_ignition_pending = false
	_check_timer.stop()
	_lifetime_timer.stop()
	_clear_slow()
	_collision.set_deferred("disabled", true)
	_animate(scale, scale * 0.3, modulate.a, 0.0, despawn_duration, false)
	_despawn_timer.start(despawn_duration)


func _animate(from_scale: Vector2, to_scale: Vector2, from_alpha: float, to_alpha: float, duration: float, appearing: bool) -> void:
	_tween.remove_all()
	scale = from_scale
	modulate.a = from_alpha
	var transition: int = Tween.TRANS_BACK if appearing else Tween.TRANS_QUAD
	var easing: int = Tween.EASE_OUT if appearing else Tween.EASE_IN
	_tween.interpolate_property(self, "scale", from_scale, to_scale, duration, transition, easing)
	_tween.interpolate_property(self, "modulate:a", from_alpha, to_alpha, duration * 0.5 if appearing else duration)
	_tween.start()


func _on_DespawnTimer_timeout() -> void:
	emit_signal("returned_to_pool", self)
	Utils.disconnect_all_signal_connections(self, "returned_to_pool")
	_tween.remove_all()
	scale = _base_scale
	modulate.a = 1.0
	_collision.set_deferred("disabled", false)
	player_index = -1
	slow_percent = 0
	var room: Node = get_tree().current_scene
	if has_meta("pool_id") and is_instance_valid(room) and room.has_method("add_node_to_pool"):
		room.add_node_to_pool(self, get_meta("pool_id"))
	else:
		queue_free()


func _clear_slow() -> void:
	for body in get_overlapping_bodies():
		_on_body_exited(body)
