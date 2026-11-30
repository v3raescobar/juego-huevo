extends Area2D

# La bandera inicia el salto al vacío antes de entrar al nivel 3.
const NEXT_LEVEL := "res://nivel_3_flappy.tscn"
var activated := false

func _ready() -> void:
    monitoring = true
    if not body_entered.is_connected(_on_body_entered):
        body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
    if activated or not body is CharacterBody2D:
        return
    activated = true
    monitoring = false
    body.velocity = Vector2.ZERO
    body.set_physics_process(false)

    var sprite := body.get_node_or_null("Sprite2D/AnimatedSprite2D") as AnimatedSprite2D
    if sprite != null:
        # La cámara queda fija mientras el pollito salta y cae fuera de la pantalla.
        sprite.visible = true
        if sprite.sprite_frames != null and sprite.sprite_frames.has_animation("saltar"):
            sprite.play("saltar")
        var beginning := sprite.position
        # Primero se impulsa fuera de la plataforma, luego cae al vacío.
        var leap := create_tween()
        leap.tween_property(sprite, "position", beginning + Vector2(60, -155), 0.23).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
        await leap.finished
        var fall := create_tween().set_parallel(true)
        fall.tween_property(sprite, "position", beginning + Vector2(140, 1250), 1.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
        fall.tween_property(sprite, "rotation", 1.25, 1.45).set_trans(Tween.TRANS_SINE)
        await fall.finished
    else:
        # Seguridad para personajes sin SpriteFrames.
        await get_tree().create_timer(1.45).timeout

    if is_inside_tree() and ResourceLoader.exists(NEXT_LEVEL):
        get_tree().call_deferred("change_scene_to_file", NEXT_LEVEL)
