extends AnimatableBody3D

var slide_offset := Vector3.ZERO
var is_open := false


func open() -> void:
	if is_open:
		return
	is_open = true
	var slide := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	slide.tween_property(self, "position", position + slide_offset, 0.44) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	slide.tween_callback(_finish_opening)


func _finish_opening() -> void:
	collision_layer = 0
	hide()
