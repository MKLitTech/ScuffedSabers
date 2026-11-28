class_name HeightPreview
extends Control
## Draws the block rows against eye level and shoulder height so the height slider is easy to judge.

var height := 0.0:
	set(v):
		height = v
		queue_redraw()


func _draw() -> void:
	var S := 150.0
	var eye_y := 190.0
	var cx := size.x * 0.5
	var py := func(y: float) -> float: return eye_y - (y - 1.6) * S
	draw_dashed_line(Vector2(0, py.call(1.6)), Vector2(size.x, py.call(1.6)), Color("6cc8ff"), 2.0, 10.0)
	draw_dashed_line(Vector2(0, py.call(1.35)), Vector2(size.x, py.call(1.35)), Color("8d7fc7"), 2.0, 10.0)
	var f := ThemeDB.fallback_font
	draw_string(f, Vector2(8, py.call(1.6) - 8), "eye level", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("6cc8ff"))
	draw_string(f, Vector2(8, py.call(1.35) + 24), "shoulders", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("8d7fc7"))
	var sz := Chart.BLOCK * S
	for r in 3:
		for l in 4:
			var c := Color("ff2a55") if l < 2 else Color("2a8cff")
			var bx: float = cx + float(Chart.LANES[l]) * S
			var by: float = py.call(float(Chart.ROWS[r]) + height)
			draw_rect(Rect2(bx - sz * 0.5, by - sz * 0.5, sz, sz), c)
			draw_rect(Rect2(bx - sz * 0.5, by - sz * 0.5, sz, sz), Color.WHITE, false, 2.0)
