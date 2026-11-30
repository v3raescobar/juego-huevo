extends CharacterBody2D

const VELOCIDAD := 250.0
const SALTO := -550.0
const GRAVEDAD := 980.0
const CAIDA_MAX := 700.0

const VELOCIDAD_DASH := 850.0
const DURACION_DASH := 0.35
const RECARGA_DASH := 0.6
const MUERTE_Y := 350.0

@onready var animacion: AnimatedSprite2D = $Sprite2D/AnimatedSprite2D

var direccion := 1
var atacando := false
var puede_atacar := true
var tiempo_dash := 0.0

func _ready() -> void:
	if animacion.sprite_frames.has_animation("ataque"):
		animacion.sprite_frames.set_animation_loop("ataque", false)
	mostrar_idle()

func _physics_process(delta: float) -> void:
	if global_position.y > MUERTE_Y:
		morir()
		return

	if not is_on_floor():
		velocity.y = min(velocity.y + GRAVEDAD * delta, CAIDA_MAX)

	if Input.is_key_pressed(KEY_SPACE) and puede_atacar and not atacando:
		iniciar_dash()

	if atacando:
		tiempo_dash -= delta
		velocity.x = direccion * VELOCIDAD_DASH
		if tiempo_dash <= 0.0:
			terminar_dash()
		move_and_slide()
		return

	var movimiento := 0.0
	if Input.is_key_pressed(KEY_A):
		movimiento -= 1.0
	if Input.is_key_pressed(KEY_D):
		movimiento += 1.0

	velocity.x = movimiento * VELOCIDAD

	if movimiento != 0.0:
		direccion = int(sign(movimiento))
		animacion.flip_h = direccion < 0

	if Input.is_key_pressed(KEY_W) and is_on_floor():
		velocity.y = SALTO

	if not is_on_floor():
		reproducir("saltar")
	elif movimiento != 0.0:
		reproducir("correr")
	else:
		mostrar_idle()

	move_and_slide()

func iniciar_dash() -> void:
	atacando = true
	puede_atacar = false
	tiempo_dash = DURACION_DASH
	velocity.y = 0.0
	velocity.x = direccion * VELOCIDAD_DASH
	reproducir("ataque")

func terminar_dash() -> void:
	atacando = false
	velocity.x = 0.0
	await get_tree().create_timer(RECARGA_DASH).timeout
	puede_atacar = true

func reproducir(nombre: String) -> void:
	if not animacion.sprite_frames.has_animation(nombre):
		return
	if animacion.animation != nombre or not animacion.is_playing():
		animacion.play(nombre)

func mostrar_idle() -> void:
	if animacion.sprite_frames.has_animation("correr"):
		animacion.play("correr")
		animacion.stop()
		animacion.frame = 0

func morir() -> void:
	get_tree().reload_current_scene()
