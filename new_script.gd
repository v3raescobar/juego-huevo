extends CharacterBody2D

signal hatching_finished

const SPEED := 250.0
const JUMP_VELOCITY := -550.0
const GRAVITY := 980.0
const MAX_FALL_SPEED := 700.0
const DAMAGE_INVULN := 0.7
const HIT_STUN := 0.2
const MAX_HEALTH := 3
const FALL_DEATH_Y := 1400.0
const DASH_SPEED := 850.0
const DASH_DURATION := 0.35
const DASH_COOLDOWN := 0.6

@onready var animacion: AnimatedSprite2D = $Sprite2D/AnimatedSprite2D
@onready var slash_sprite: AnimatedSprite2D = $SlashSprite
@onready var hitbox: Area2D = $Ataque

var facing := 1
var health := MAX_HEALTH
var crack_stage := 0
var invuln_timer := 0.0
var stun_timer := 0.0
var hatching := false
var attacking := false
var dash_time := 0.0
var cooldown_time := 0.0
var damaged_targets: Array[Node2D] = []

func _ready() -> void:
	configurar_slash()
	slash_sprite.hide()
	hitbox.monitoring = false
	if animacion.sprite_frames and animacion.sprite_frames.has_animation("eclosion"):
		animacion.sprite_frames.set_animation_loop("eclosion", false)
	mostrar_idle()

func _physics_process(delta: float) -> void:
	if invuln_timer > 0.0:
		invuln_timer -= delta

	if stun_timer > 0.0:
		stun_timer -= delta

	if global_position.y > FALL_DEATH_Y:
		reiniciar_nivel()
		return

	if hatching:
		velocity = Vector2.ZERO
		return

	cooldown_time = maxf(0.0, cooldown_time - delta)
	if Input.is_key_pressed(KEY_SPACE) and not attacking and cooldown_time <= 0.0 and stun_timer <= 0.0:
		iniciar_slash()

	if attacking:
		dash_time -= delta
		velocity.x = facing * DASH_SPEED
		velocity.y = 0.0
		hitbox.position.x = facing * 90.0
		# Comprobar los contactos durante todo el dash, no solamente al entrar.
		for target in hitbox.get_overlapping_bodies():
			if target != self and target.has_method("take_damage") and not damaged_targets.has(target):
				damaged_targets.append(target)
				target.take_damage(1)
		move_and_slide()
		if dash_time <= 0.0:
			terminar_slash()
		return

	if not is_on_floor():
		velocity.y = min(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)

	if stun_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, SPEED * delta * 6.0)
		move_and_slide()
		return

	var direction := 0.0
	if Input.is_key_pressed(KEY_A):
		direction -= 1.0
	if Input.is_key_pressed(KEY_D):
		direction += 1.0

	if direction != 0.0:
		facing = int(sign(direction))
		animacion.flip_h = facing < 0

	velocity.x = direction * SPEED

	if Input.is_key_pressed(KEY_W) and is_on_floor():
		velocity.y = JUMP_VELOCITY

	if not is_on_floor():
		reproducir_si_existe("saltar")
	elif direction != 0.0:
		reproducir_si_existe("correr")
	else:
		mostrar_idle()

	move_and_slide()

func take_damage(amount: int = 1) -> void:
	if hatching:
		return
	if attacking:
		terminar_slash()
	if invuln_timer > 0.0:
		return

	health -= amount
	invuln_timer = DAMAGE_INVULN
	stun_timer = HIT_STUN
	velocity.x = -120.0 * facing

	crack_stage = clamp(MAX_HEALTH - health, 0, 2)
	mostrar_idle()

	if health <= 0:
		reiniciar_nivel()

func mostrar_idle() -> void:
	if hatching:
		return

	if crack_stage >= 2 and animacion.sprite_frames.has_animation("agrietado_2"):
		animacion.play("agrietado_2")
		animacion.stop()
		animacion.frame = 0
	elif crack_stage == 1 and animacion.sprite_frames.has_animation("agrietado_1"):
		animacion.play("agrietado_1")
		animacion.stop()
		animacion.frame = 0
	else:
		animacion.play("correr")
		animacion.stop()
		animacion.frame = 0

func reproducir_si_existe(nombre: String) -> void:
	if not animacion.sprite_frames.has_animation(nombre):
		return
	if animacion.animation != nombre or not animacion.is_playing():
		animacion.play(nombre)

func play_hatching_sequence() -> void:
	if hatching:
		return

	hatching = true
	if attacking:
		terminar_slash()
	velocity = Vector2.ZERO

	if animacion.sprite_frames.has_animation("eclosion"):
		animacion.play("eclosion")
		await animacion.animation_finished
	else:
		await get_tree().create_timer(1.2).timeout

	hatching_finished.emit()

func reiniciar_nivel() -> void:
	get_tree().reload_current_scene()

# Slash de 18 cuadros (6 columnas y 3 filas). La imagen ya existe en el proyecto.
func configurar_slash() -> void:
	var texture: Texture2D = load("res://huevo_slash.png")
	if texture == null:
		push_error("No se pudo cargar huevo_slash.png")
		return
	var frames := SpriteFrames.new()
	frames.add_animation("slash")
	frames.set_animation_loop("slash", false)
	frames.set_animation_speed("slash", 18.0 / DASH_DURATION)
	var ancho := float(texture.get_width()) / 6.0
	var alto := float(texture.get_height()) / 3.0
	for i in range(18):
		var cuadro := AtlasTexture.new()
		cuadro.atlas = texture
		cuadro.region = Rect2(float(i % 6) * ancho, float(int(i / 6)) * alto, ancho, alto)
		frames.add_frame("slash", cuadro)
	slash_sprite.sprite_frames = frames
	slash_sprite.animation = "slash"

func iniciar_slash() -> void:
	if slash_sprite.sprite_frames == null:
		return
	attacking = true
	dash_time = DASH_DURATION
	cooldown_time = DASH_DURATION + DASH_COOLDOWN
	damaged_targets.clear()
	velocity.y = 0.0
	velocity.x = facing * DASH_SPEED
	animacion.hide()
	slash_sprite.flip_h = facing < 0
	slash_sprite.show()
	slash_sprite.play("slash")
	hitbox.position.x = facing * 90.0
	hitbox.monitoring = true

func terminar_slash() -> void:
	attacking = false
	velocity.x = 0.0
	hitbox.monitoring = false
	slash_sprite.stop()
	slash_sprite.hide()
	animacion.show()
	mostrar_idle()
