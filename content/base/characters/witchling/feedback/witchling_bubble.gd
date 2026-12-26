extends Node2D

export(bool) var happy: bool = false

onready var _animation_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	$Art/Happy.visible = happy
	$Art/Sad.visible = not happy
	_animation_player.play("show")
	_animation_player.advance(0.0)
