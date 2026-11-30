extends Area2D

@export_file("*.tscn") var siguiente_nivel: String = "res://nivel_2.tscn"

var meta_activada := false

func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if not body is CharacterBody2D:
		return
	if meta_activada:
		return

	meta_activada = true
	print("¡Llegaste a la meta!")

	body.velocity = Vector2.ZERO

	if body.has_method("play_hatching_sequence"):
		await body.play_hatching_sequence()
	else:
		body.set_physics_process(false)
		await get_tree().create_timer(1.2).timeout

	if ResourceLoader.exists(siguiente_nivel):
		get_tree().call_deferred("change_scene_to_file", siguiente_nivel)
	else:
		push_error("No existe el nivel: " + siguiente_nivel)
