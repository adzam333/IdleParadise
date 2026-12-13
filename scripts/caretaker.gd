class_name Caretaker
extends RefCounted

signal tended(plot: int)

const SPEED: float = 48.0
const GESTURE_SECONDS: float = 1.2
var position := Vector2.ZERO
var target := Vector2.ZERO
var destination_plot: int = -1
var gesture_left: float = 0.0


func walk_to(point: Vector2, plot: int = -1) -> void:
	target = point
	destination_plot = plot
	gesture_left = GESTURE_SECONDS if plot >= 0 else 0.0


func advance(delta: float) -> void:
	var remaining: float = maxf(delta, 0.0)
	var travel: float = position.distance_to(target) / SPEED
	position = position.move_toward(target, remaining * SPEED)
	remaining = maxf(remaining - travel, 0.0)
	if position == target and destination_plot >= 0:
		gesture_left = maxf(gesture_left - remaining, 0.0)
		if is_zero_approx(gesture_left):
			var plot: int = destination_plot
			destination_plot = -1
			gesture_left = 0.0
			tended.emit(plot)
