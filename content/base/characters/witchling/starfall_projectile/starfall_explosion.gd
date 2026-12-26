extends "res://projectiles/player_explosion.gd"

onready var _star_ring: CPUParticles2D = $StarRing
onready var _base_ring_particle_size: float = _star_ring.scale_amount


func start_explosion() -> void:
	_hitbox.active = true
	.start_explosion()
	_star_ring.modulate.a = ProgressData.settings.explosion_opacity
	_star_ring.scale_amount = _base_ring_particle_size if _star_ring.local_coords else _base_ring_particle_size * abs(scale.x)
	if ProgressData.settings.visual_effects:
		_star_ring.restart()
		_star_ring.emitting = true


func end_explosion() -> void:
	# 先拦住已排队的受击回调，再让原版清空玩家编号并回收。
	_hitbox.active = false
	.end_explosion()


func emit_smoke() -> void:
	# 原版烟尘由落地时的星星环替代，命中窗口和对象池仍由父脚本管理。
	pass
