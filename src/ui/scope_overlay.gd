extends Control

const BAND := 200.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	visibility_changed.connect(queue_redraw)


func _draw() -> void:
	var area := get_viewport_rect().size
	var c := area * 0.5 - global_position
	var r := minf(area.x, area.y) * 0.46
	var reach := c.length() + BAND
	var band_center := r + BAND * 0.5
	while band_center - BAND * 0.5 < reach:
		draw_arc(c, band_center, 0.0, TAU, 96, Color.BLACK, BAND + 2.0)
		band_center += BAND
	draw_arc(c, r, 0.0, TAU, 96, Color(0, 0, 0, 0.9), 4.0)
	draw_line(Vector2(c.x - r, c.y), Vector2(c.x + r, c.y), Color(0, 0, 0, 0.85), 1.5)
	draw_line(Vector2(c.x, c.y - r), Vector2(c.x, c.y + r), Color(0, 0, 0, 0.85), 1.5)
