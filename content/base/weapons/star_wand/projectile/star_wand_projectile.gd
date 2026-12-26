extends "res://mods-unpacked/Dbear-Cubtato/content/base/characters/witchling/starfall_projectile/starfall_projectile.gd"

const PROJECTILE_INDEX_META: String = "cubtato_star_wand_projectile_index"
export(float, 0.0, 1.0, 0.01) var hitbox_enable_time: float = 0.56

var _star_wand_falling: bool = false
var _star_wand_hitbox_activated: bool = false


func shoot() -> void:
	.shoot()
	_star_wand_falling = true
	_star_wand_hitbox_activated = false
	set_process(true)


func _process(_delta: float) -> void:
	if not _star_wand_falling or _star_wand_hitbox_activated:
		return
	if _animation_player.current_animation != "fall":
		return
	if _animation_player.current_animation_position < hitbox_enable_time:
		return
	_star_wand_hitbox_activated = true
	# 落星已经接近落点时才开启实际命中箱，命中后由原版爆炸效果结算。
	_hitbox.active = true
	_hitbox.enable()


func _apply_explosion_size_to_visuals() -> void:
	# 星星大小固定，不随玩家爆炸范围属性放大。
	pass


func _explode_on_impact() -> void:
	# 武器只在命中敌人时通过原版 ExplodingEffect 爆炸，未命中的落点不爆炸。
	pass


func _on_AnimationPlayer_animation_finished(animation: String) -> void:
	if animation == "fall":
		_star_wand_falling = false
		_hitbox.active = false
		_hitbox.disable()
		_animation_player.play("impact")
	elif animation == "impact":
		stop()


func stop(from_screen_border: bool = false) -> void:
	_star_wand_falling = false
	_star_wand_hitbox_activated = false
	set_process(false)
	.stop(from_screen_border)


func _pick_landing(target_position: Vector2) -> Vector2:
	var targets: Array = _cubtato_get_valid_targets()
	if targets.empty():
		return ._pick_landing(target_position)

	var projectile_index: int = 0
	if is_instance_valid(_hitbox.from) and _hitbox.from.has_meta(PROJECTILE_INDEX_META):
		projectile_index = int(_hitbox.from.get_meta(PROJECTILE_INDEX_META))

	var chosen_target: Node2D = null
	if projectile_index <= 0:
		var nearest: Array = Utils.get_nearest_no_max(targets, spawn_position)
		if not nearest.empty():
			chosen_target = nearest[0] as Node2D
	else:
		chosen_target = Utils.get_rand_element(targets) as Node2D

	if not is_instance_valid(chosen_target):
		return ._pick_landing(target_position)

	var target_point: Vector2 = Utils.get_target_position(chosen_target, spawn_position)
	# 轻轻预判：按落星坠落时间和敌人当前移动向量，把落点前移。
	if chosen_target.has_method("get_move_input"):
		var capybara_fall_duration: float = _cubtato_get_fall_duration()
		target_point += chosen_target.get_move_input() * capybara_fall_duration
	return ._pick_landing(target_point)


func _cubtato_get_fall_duration() -> float:
	if not is_instance_valid(_animation_player) or not _animation_player.has_animation("fall"):
		return 0.0
	var capybara_speed: float = max(0.01, _animation_player.playback_speed)
	return _animation_player.get_animation("fall").length / capybara_speed


func _cubtato_get_valid_targets() -> Array:
	var targets: Array = []
	if not is_instance_valid(_room) or not ("_entity_spawner" in _room):
		return targets
	var spawner = _room.get("_entity_spawner")
	if not is_instance_valid(spawner):
		return targets
	for candidate in spawner.get_all_enemies(false):
		if _cubtato_is_valid_target(candidate):
			targets.append(candidate)
	return targets


func _cubtato_is_valid_target(candidate) -> bool:
	if not is_instance_valid(candidate) or candidate == self:
		return false
	if candidate.get("dead") == true or candidate.get("_pending_die") == true:
		return false
	if candidate.is_queued_for_deletion() or candidate.get("cleaning_up") == true:
		return false
	if candidate.get("_prevent_targeting") == true:
		return false
	if candidate.has_method("get_charmed_by_player_index") and candidate.get_charmed_by_player_index() >= 0:
		return false
	return true
