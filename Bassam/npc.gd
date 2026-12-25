extends Node3D

var dir := Vector3.FORWARD
var down := false
var flee_from: Node3D
var anim: AnimationPlayer

func _ready() -> void:
	anim = Util.person(self)
	anim.play("Walk")
	add_to_group("npc")
	dir = [Vector3.FORWARD, Vector3.BACK].pick_random() if randf() < 0.5 else [Vector3.LEFT, Vector3.RIGHT].pick_random()

func _process(delta: float) -> void:
	if down:
		return
	if flee_from and is_instance_valid(flee_from):
		var away := position - flee_from.position
		away.y = 0.0
		dir = away.normalized()
		position += dir * 5.4 * delta
		position = position.clamp(Vector3(-1900, 0, -1900), Vector3(1900, 0, 1900))
		rotation.y = atan2(-dir.x, -dir.z)
		anim.play("Run", 0.2)
		anim.speed_scale = 1.3
		return
	position += dir * 1.4 * delta
	if absf(position.x) > 1900 or absf(position.z) > 1900:
		dir = -dir
		position = position.clamp(Vector3(-1900, 0, -1900), Vector3(1900, 0, 1900))
	rotation.y = atan2(-dir.x, -dir.z)

func hit(push: Vector3) -> void:
	down = true
	anim.pause()
	var t := create_tween()
	t.tween_property(self, "position", position + push * 6.0, 0.4)
	t.parallel().tween_property(self, "rotation:x", -PI / 2, 0.4)
	t.tween_interval(4.0)
	t.tween_callback(func():
		rotation.x = 0.0
		down = false
		anim.play("Walk"))
