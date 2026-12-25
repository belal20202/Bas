extends CharacterBody3D

var active := true
var anim: AnimationPlayer
var yaw := 0.0
var step_time := 0.0
var sfx: Node

func _ready() -> void:
	anim = Util.person(self, "Male_Adult_07")
	Util.collider(self, Vector3(0.7, 2, 0.7), Vector3(0, 1, 0))

func _physics_process(delta: float) -> void:
	if not active:
		return
	var i = Input.get_vector("left", "right", "up", "down")
	var move = Vector3(i.x, 0, i.y).rotated(Vector3.UP, yaw)
	var run = Input.is_action_pressed("run") or i.length() > 0.95
	var v = move * (5.5 if run else 2.2)
	velocity.x = v.x
	velocity.z = v.z
	velocity.y -= 25.0 * delta
	if is_on_floor() and Input.is_action_just_pressed("jump"):
		velocity.y = 8.0
	if i != Vector2.ZERO:
		rotation.y = lerp_angle(rotation.y, atan2(-move.x, -move.z), 10.0 * delta)
	var ground := Vector2(velocity.x, velocity.z).length()
	var clip := "Idle" if ground < 0.2 else ("Run" if run else "Walk")
	anim.play(clip, 0.2)
	anim.speed_scale = 1.0 if clip == "Idle" else clampf(ground / maxf(get_meta(clip, 1.5), 0.5), 0.6, 1.8)
	step_time -= delta
	if clip != "Idle" and is_on_floor() and step_time <= 0:
		step_time = 0.3 if run else 0.5
		sfx.step.pitch_scale = randf_range(0.85, 1.15)
		sfx.step.play()
	move_and_slide()
