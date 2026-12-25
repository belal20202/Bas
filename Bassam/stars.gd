extends Control

var n := 0

func _draw() -> void:
	for i in 3:
		var c := Vector2(30 + i * 62, 28)
		var pts := PackedVector2Array()
		for k in 10:
			var r := 24.0 if k % 2 == 0 else 10.0
			var a := -PI / 2 + k * PI / 5
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		draw_colored_polygon(pts, Color("ffd24a") if i < n else Color(1, 1, 1, 0.18))
