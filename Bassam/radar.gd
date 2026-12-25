extends Control

var pos := Vector3.ZERO
var yaw := 0.0
var target := Vector3.ZERO
var dots := []
var stations := []

func _draw() -> void:
	var c := Vector2(90, 90)
	draw_circle(c, 90, Color(0, 0, 0, 0.6))
	for i in range(-3, 4):
		var gx := (roundf(pos.x / 30.0) + i) * 30.0
		var gz := (roundf(pos.z / 30.0) + i) * 30.0
		for seg in [[Vector2(gx, pos.z - 90), Vector2(gx, pos.z + 90)], [Vector2(pos.x - 90, gz), Vector2(pos.x + 90, gz)]]:
			var a := to_map(seg[0])
			var b := to_map(seg[1])
			for n in 12:
				var p := a.lerp(b, n / 12.0)
				var q := a.lerp(b, (n + 1) / 12.0)
				if p.length() < 86 and q.length() < 86:
					draw_line(c + p, c + q, Color(0.7, 0.7, 0.7), 4)
	for st in stations:
		var q := to_map(Vector2(st.x, st.z))
		if q.length() < 80:
			draw_rect(Rect2(c + q - Vector2(5, 5), Vector2(10, 10)), Color(0.2, 0.9, 0.4))
	for d in dots:
		var q := to_map(Vector2(d[0].x, d[0].z))
		if q.length() < 82:
			draw_circle(c + q, 5, d[1])
	draw_circle(c + to_map(Vector2(target.x, target.z)).limit_length(80), 8, Color.GOLD)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -11), c + Vector2(8, 9), c + Vector2(-8, 9)]), Color.WHITE)

func to_map(world: Vector2) -> Vector2:
	return (world - Vector2(pos.x, pos.z)).rotated(yaw) * 1.3
