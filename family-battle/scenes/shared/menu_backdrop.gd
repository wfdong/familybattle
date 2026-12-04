class_name MenuBackdrop
extends Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	if size.x <= 0.0:
		return
	var upper := Vector2(size.x * 0.86, -size.x * 0.18)
	var lower := Vector2(-size.x * 0.04, size.y * 0.89)
	for index in 3:
		draw_arc(upper, size.x * (0.37 + 0.10 * index), 0, TAU, 72, Color("#edb89034"), 2, true)
		draw_arc(lower, size.x * (0.26 + 0.088 * index), 0, TAU, 72, Color("#c3aaea35"), 2, true)
	for index in 5:
		var point := Vector2(size.x * 0.93 + float(index % 2) * 14, size.y * 0.38 + index * 16)
		draw_circle(point, 2.6, Color("#c798b356"), true, -1, true)
