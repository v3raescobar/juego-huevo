extends CharacterBody2D

# Slimes stay on the platform assigned in the level editor.
# Each patrol has a fixed height and a safe horizontal distance.
const SPEED := 44.0

@export_range(0.0, 150.0, 1.0) var patrol_distance: float = 50.0
@export var start_direction: int = 1

@onready var animacion: AnimatedSprite2D = $AnimatedSprite2D
@onready var damage_area: Area2D = $DamageArea

var start_position := Vector2.ZERO
var direction := 1
var defeated := false

func _ready() -> void:
	start_position = position
	direction = 1 if start_direction >= 0 else -1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	if animacion.sprite_frames != null and animacion.sprite_frames.has_animation("mover"):
		animacion.play("mover")
	damage_area.body_entered.connect(_on_damage_body_entered)

func _physics_process(delta: float) -> void:
	if defeated:
		return

	# Clamping the X coordinate avoids leaving the assigned platform.
	# The Y coordinate remains fixed, so the slime cannot fall through it.
	var left_edge := start_position.x - patrol_distance
	var right_edge := start_position.x + patrol_distance
	var next_x := position.x + direction * SPEED * delta
	if next_x >= right_edge:
		next_x = right_edge
		direction = -1
	elif next_x <= left_edge:
		next_x = left_edge
		direction = 1

	position = Vector2(next_x, start_position.y)
	animacion.flip_h = direction < 0

	# Recheck contact after the enemy moves into an already occupied space.
	for body in damage_area.get_overlapping_bodies():
		if body != self and body.has_method("take_damage"):
			body.take_damage(1)

func _on_damage_body_entered(body: Node2D) -> void:
	if not defeated and body != self and body.has_method("take_damage"):
		body.take_damage(1)

func take_damage(_amount: int = 1) -> void:
	if defeated:
		return
	defeated = true
	damage_area.set_deferred("monitoring", false)
	queue_free()
