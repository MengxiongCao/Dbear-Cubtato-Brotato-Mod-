extends "res://weapons/shooting_behaviors/ranged_weapon_shooting_behavior.gd"

const PROJECTILE_INDEX_META: String = "cubtato_star_wand_projectile_index"
const SWING_COUNTERCLOCKWISE_DEGREES: float = 90.0
const SWING_CLOCKWISE_DEGREES: float = 150.0


func shoot(_distance: float) -> void:
	SoundManager.play(Utils.get_rand_element(_parent.current_stats.shooting_sounds), _parent.current_stats.sound_db_mod, 0.2)

	_parent.set_shooting(true)

	var attack_id: int = _get_next_attack_id()
	for projectile_index in _parent.current_stats.nb_projectiles:
		_parent.set_meta(PROJECTILE_INDEX_META, projectile_index)
		var projectile_rotation: float = rand_range(_parent.rotation - _parent.current_stats.projectile_spread, _parent.rotation + _parent.current_stats.projectile_spread)
		var projectile: Node = shoot_projectile(projectile_rotation, Vector2(cos(projectile_rotation), sin(projectile_rotation)))
		projectile._hitbox.player_attack_id = attack_id
	_parent.set_meta(PROJECTILE_INDEX_META, 0)

	var sprite: Sprite = _parent.sprite
	var base_rotation: float = 0.0
	var phase_unit: float = max(0.01, _parent.current_stats.recoil_duration)
	sprite.rotation_degrees = base_rotation

	# 挥舞：0° → 逆时针30° → 顺时针45°到+15° → 回到0°。
	_parent.tween.interpolate_property(
		sprite,
		"rotation_degrees",
		base_rotation,
		base_rotation - SWING_COUNTERCLOCKWISE_DEGREES,
		phase_unit * 0.55,
		Tween.TRANS_SINE,
		Tween.EASE_OUT
	)
	_parent.tween.start()
	yield(_parent.tween, "tween_all_completed")

	_parent.tween.interpolate_property(
		sprite,
		"rotation_degrees",
		base_rotation - SWING_COUNTERCLOCKWISE_DEGREES,
		base_rotation - SWING_COUNTERCLOCKWISE_DEGREES + SWING_CLOCKWISE_DEGREES,
		phase_unit * 0.8,
		Tween.TRANS_QUAD,
		Tween.EASE_IN_OUT
	)
	_parent.tween.start()
	yield(_parent.tween, "tween_all_completed")

	_parent.tween.interpolate_property(
		sprite,
		"rotation_degrees",
		base_rotation - SWING_COUNTERCLOCKWISE_DEGREES + SWING_CLOCKWISE_DEGREES,
		base_rotation,
		phase_unit * 0.65,
		Tween.TRANS_SINE,
		Tween.EASE_IN_OUT
	)
	_parent.tween.start()
	yield(_parent.tween, "tween_all_completed")

	_parent.set_shooting(false)
