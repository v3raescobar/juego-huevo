extends Node2D

# Nivel 3: vuelo tipo Flappy Bird con el pollito morado descendiendo
# desde el espacio hacia el cielo alto, antes de llegar a la Tierra.
const W := 960.0
const H := 540.0
const BIRD_X := 252.0
const GRAVITY := 1000.0
const FLAP_POWER := -350.0
const FALL_LIMIT := 580.0
const PIPE_SPEED := 215.0
const PIPE_WIDTH := 105.0
const PIPE_GAP := 190.0
const SPAWN_SECONDS := 1.63
const BIRD_RADIUS := 24.0
const FLOOR_Y := 502.0
const GOAL_SCORE := 15
const INTRO_SECONDS := 1.65

@onready var bird: AnimatedSprite2D = $Pollito
@onready var camera: Camera2D = $Camera2D
var state := "ready"
var bird_y := H * 0.48
var bird_vy := 0.0
var elapsed := 0.0
var spawn_time := 0.0
var score := 0
var best := 0
var pipes: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var particles: Array[Dictionary] = []
var clouds: Array[Dictionary] = []
var save_path := "user://flappy_mejor_puntaje.txt"
var intro_elapsed := 0.0
var victory_elapsed := 0.0
var spawned_count := 0
var golden_pipe: Dictionary = {}
var landing_start_y := 0.0
var landing_y := 0.0
const NEXT_LEVEL := "res://nivel_4_lanzamiento.tscn"

func _ready() -> void:
	rng.randomize()
	var viewport_size := get_viewport_rect().size
	camera.position = Vector2(W * 0.5, H * 0.5)
	camera.zoom = Vector2(viewport_size.x / W, viewport_size.y / H)
	camera.make_current()
	if bird.sprite_frames and bird.sprite_frames.has_animation("volar"):
		bird.play("volar")
	for i in range(36):
		particles.append({"x": rng.randf_range(0, W), "y": rng.randf_range(0, FLOOR_Y - 20), "r": rng.randf_range(1.0, 2.8), "phase": rng.randf_range(0, 6.28)})
	for i in range(9):
		clouds.append({"x": i * 130.0 + rng.randf_range(-30, 30), "y": rng.randf_range(60, 270), "s": rng.randf_range(0.8, 1.35)})
	if FileAccess.file_exists(save_path):
		var f := FileAccess.open(save_path, FileAccess.READ)
		if f:
			best = int(f.get_as_text())
	_reset()

func _reset() -> void:
	state = "intro"
	intro_elapsed = 0.0
	victory_elapsed = 0.0
	spawned_count = 0
	golden_pipe.clear()
	bird_y = -65.0
	bird_vy = 0.0
	spawn_time = 0.0
	elapsed = 0.0
	score = 0
	pipes.clear()
	bird.position = Vector2(BIRD_X, bird_y)
	bird.rotation = 0.0
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	var pressed := false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://menu_principal_tscn.tscn")
			return
		pressed = event.keycode == KEY_SPACE or event.keycode == KEY_W or event.keycode == KEY_UP
	elif event is InputEventMouseButton:
		pressed = event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if not pressed:
		return
	if state == "intro" or state == "victory" or state == "landing":
		return
	if state == "dead":
		_reset()
		return
	if state == "ready":
		state = "playing"
		_spawn_pipe()
	bird_vy = FLAP_POWER

func _physics_process(delta: float) -> void:
	delta = minf(delta, 0.04)
	elapsed += delta
	if state == "intro":
		# Aparece cayendo desde el cielo, reduce el descenso y abre las alas.
		intro_elapsed += delta
		var t := minf(intro_elapsed / INTRO_SECONDS, 1.0)
		var ease_out := 1.0 - pow(1.0 - t, 3.0)
		bird_y = lerpf(-65.0, H * 0.48, ease_out)
		bird.position.y = bird_y
		bird.rotation = lerpf(0.9, 0.0, ease_out)
		if t >= 1.0:
			state = "ready"
			bird_vy = 0.0
		queue_redraw()
		return
	if state == "landing":
		victory_elapsed += delta
		var t := clampf(victory_elapsed / 0.85, 0.0, 1.0)
		var ease := 1.0 - pow(1.0 - t, 3.0)
		bird_y = lerpf(landing_start_y, landing_y, ease)
		bird.position = Vector2(BIRD_X, bird_y)
		bird.rotation = lerpf(bird.rotation, 0.0, minf(delta * 9.0, 1.0))
		if t >= 1.0:
			state = "victory"
			victory_elapsed = 0.0
			bird.stop()
			bird.frame = 0
		queue_redraw()
		return
	if state == "victory":
		victory_elapsed += delta
		if victory_elapsed >= 2.6 and ResourceLoader.exists(NEXT_LEVEL):
			set_physics_process(false)
			get_tree().call_deferred("change_scene_to_file", NEXT_LEVEL)
		queue_redraw()
		return
	if state == "ready":
		bird_y = H * 0.48 + sin(elapsed * 3.1) * 9.0
		bird.position.y = bird_y
		bird.rotation = sin(elapsed * 2.0) * 0.05
		queue_redraw()
		return
	if state != "playing":
		return

	bird_vy = minf(bird_vy + GRAVITY * delta, FALL_LIMIT)
	bird_y += bird_vy * delta
	bird.position.y = bird_y
	bird.rotation = clampf(bird_vy / 800.0, -0.48, 1.02)

	spawn_time += delta
	if spawn_time >= SPAWN_SECONDS and spawned_count < GOAL_SCORE:
		spawn_time -= SPAWN_SECONDS
		_spawn_pipe()

	for i in range(pipes.size() - 1, -1, -1):
		var pipe: Dictionary = pipes[i]
		pipe["x"] = float(pipe["x"]) - PIPE_SPEED * delta
		if bool(pipe.get("golden", false)):
			if float(pipe["x"]) <= BIRD_X - PIPE_WIDTH * 0.5:
				_start_golden_landing(pipe)
				break
			pipes[i] = pipe
			continue
		if not bool(pipe["passed"]) and float(pipe["x"]) + PIPE_WIDTH < BIRD_X:
			pipe["passed"] = true
			score += 1
			_save_best()
		pipes[i] = pipe
		if float(pipe["x"]) < -PIPE_WIDTH - 30.0:
			pipes.remove_at(i)
			continue
		if _hits_pipe(pipe):
			_die()
			break

	if state == "playing" and (bird_y < BIRD_RADIUS + 7.0 or bird_y > FLOOR_Y - BIRD_RADIUS):
		_die()
	queue_redraw()

func _spawn_pipe() -> void:
	spawned_count += 1
	if spawned_count == GOAL_SCORE:
		# La columna 15 es dorada, su parte inferior se convierte en tarima.
		pipes.append({"x": W + 35.0, "gap_y": 330.0, "passed": false, "golden": true})
	else:
		var gap_y := rng.randf_range(156.0, FLOOR_Y - 145.0)
		pipes.append({"x": W + 35.0, "gap_y": gap_y, "passed": false, "golden": false})

func _start_golden_landing(pipe: Dictionary) -> void:
	if state != "playing":
		return
	state = "landing"
	golden_pipe = pipe.duplicate()
	golden_pipe["x"] = BIRD_X - PIPE_WIDTH * 0.5
	pipes.clear()
	score = GOAL_SCORE
	_save_best()
	landing_start_y = bird_y
	# La base del pollito acaba sobre el borde superior dorado.
	landing_y = float(golden_pipe["gap_y"]) + PIPE_GAP * 0.5 - 26.0
	victory_elapsed = 0.0
	bird_vy = 0.0

func _save_best() -> void:
	if score > best:
		best = score
		var f := FileAccess.open(save_path, FileAccess.WRITE)
		if f:
			f.store_string(str(best))

func _hits_pipe(pipe: Dictionary) -> bool:
	var x := float(pipe["x"])
	var gap_y := float(pipe["gap_y"])
	if BIRD_X + BIRD_RADIUS < x or BIRD_X - BIRD_RADIUS > x + PIPE_WIDTH:
		return false
	return bird_y - BIRD_RADIUS < gap_y - PIPE_GAP * 0.5 or bird_y + BIRD_RADIUS > gap_y + PIPE_GAP * 0.5

func _die() -> void:
	if state != "playing":
		return
	state = "dead"
	bird_vy = 0.0
	bird.rotation = 0.65

func _draw() -> void:
	# Sky in-between Earth and space: still very high, but already descending.
	_draw_gradient_sky()
	_draw_sun_glow()
	_draw_distant_horizon()
	_draw_clouds()
	_draw_particles()

	for pipe in pipes:
		_draw_pipe(float(pipe["x"]), float(pipe["gap_y"]), bool(pipe.get("golden", false)))
	if state == "landing" or state == "victory":
		_draw_pipe(float(golden_pipe["x"]), float(golden_pipe["gap_y"]), true)

	# Lower haze / not yet ground.
	draw_rect(Rect2(0, FLOOR_Y, W, H - FLOOR_Y), Color("9dc5f8"))
	draw_rect(Rect2(0, FLOOR_Y, W, 7), Color("fff2b0"))
	for k in range(28):
		var px := float(k) * 38.0 - fmod(elapsed * PIPE_SPEED * 0.22, 38.0)
		draw_circle(Vector2(px, FLOOR_Y + 18 + sin(k * 0.8) * 2.0), 12.0, Color(1, 1, 1, 0.35))
		draw_circle(Vector2(px + 14, FLOOR_Y + 14), 10.0, Color(1, 1, 1, 0.25))

	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(24, 40), "NIVEL 3  /  DESCENSO FLAPPY", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("3e2468"))
	draw_string(font, Vector2(W - 198, 39), "RÉCORD: " + str(best), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("4c2f7c"))
	draw_string(font, Vector2(W * 0.5 - 36, 92), str(score) + " / " + str(GOAL_SCORE), HORIZONTAL_ALIGNMENT_CENTER, 200, 48, Color("5b2a7c"))

	if state == "intro":
		_draw_message("¡DESCENDIENDO DEL ESPACIO!", "EL POLLITO CAE HACIA LAS NUBES", "PREPÁRATE PARA ALETEAR")
	elif state == "ready":
		_draw_message("¡A VOLAR, POLLITO!", "ESPACIO / W / CLIC = ALETEAR", "SUPERA 15 OBSTÁCULOS PARA LLEGAR A LA META")
	elif state == "dead":
		_draw_message("¡OH, NO!", "PUNTOS: " + str(score) + "     RÉCORD: " + str(best), "ESPACIO / W / CLIC = REINTENTAR")
	elif state == "landing":
		_draw_message("¡COLUMNA DORADA!", "¡EL POLLITO ESTÁ ATERRIZANDO!", "META: 15 / 15")
	elif state == "victory":
		_draw_message("¡META ALCANZADA!", "15 / 15  •  ¡CONSEGUIDO!", "SIGUIENTE: NIVEL 4  /  LANZAMIENTO")
	draw_string(font, Vector2(20, H - 10), "ESC = MENÚ", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("4f2d74"))

func _draw_gradient_sky() -> void:
	for i in range(0, 18):
		var t := float(i) / 17.0
		var c := Color(0.53 + t * 0.20, 0.76 + t * 0.10, 0.98, 1.0)
		draw_rect(Rect2(0, t * FLOOR_Y, W, FLOOR_Y / 17.0 + 2.0), c)
	# upper lavender haze
	draw_circle(Vector2(180, 60), 170, Color(0.82, 0.72, 1.0, 0.22))
	draw_circle(Vector2(790, 70), 190, Color(0.75, 0.70, 1.0, 0.18))

func _draw_sun_glow() -> void:
	draw_circle(Vector2(768, 118), 90, Color(1.0, 0.95, 0.69, 0.25))
	draw_circle(Vector2(768, 118), 52, Color(1.0, 0.95, 0.80, 0.55))
	draw_circle(Vector2(768, 118), 30, Color(1.0, 0.98, 0.90, 0.86))

func _draw_distant_horizon() -> void:
	# distant cloud sea / horizon under the bird, to show descent from space.
	for k in range(9):
		var cx := float(k) * 120.0 - fmod(elapsed * 11.0, 120.0)
		draw_circle(Vector2(cx, 420), 95.0, Color(0.88, 0.94, 1.0, 0.45))
		draw_circle(Vector2(cx + 36, 434), 80.0, Color(0.84, 0.91, 1.0, 0.32))

func _draw_clouds() -> void:
	for i in range(clouds.size()):
		var cl: Dictionary = clouds[i]
		var base_x := fmod(float(cl["x"]) - elapsed * (12.0 + i * 1.3), W + 220.0) - 110.0
		var y := float(cl["y"]) + sin(elapsed * 0.4 + i) * 3.0
		var s := float(cl["s"])
		_draw_cloud(Vector2(base_x, y), s)

func _draw_cloud(center: Vector2, scale: float) -> void:
	var c1 := Color(1.0, 1.0, 1.0, 0.72)
	var c2 := Color(0.93, 0.96, 1.0, 0.55)
	draw_circle(center + Vector2(-26, 6) * scale, 26 * scale, c2)
	draw_circle(center + Vector2(0, 0) * scale, 34 * scale, c1)
	draw_circle(center + Vector2(28, 7) * scale, 24 * scale, c2)
	draw_circle(center + Vector2(6, 12) * scale, 29 * scale, c1)

func _draw_particles() -> void:
	for p in particles:
		var brightness := 0.45 + 0.25 * sin(elapsed * 1.7 + float(p["phase"]))
		draw_circle(Vector2(float(p["x"]), float(p["y"])), float(p["r"]), Color(1.0, 0.94, 0.72, brightness))

func _draw_message(heading: String, subheading: String, prompt: String) -> void:
	draw_rect(Rect2(170, 157, 620, 214), Color(0.95, 0.97, 1.0, 0.80))
	draw_rect(Rect2(170, 157, 620, 4), Color("b56eff"))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(200, 218), heading, HORIZONTAL_ALIGNMENT_CENTER, 560, 31, Color("4a2b73"))
	draw_string(font, Vector2(200, 268), subheading, HORIZONTAL_ALIGNMENT_CENTER, 560, 20, Color("6c4c94"))
	draw_string(font, Vector2(200, 322), prompt, HORIZONTAL_ALIGNMENT_CENTER, 560, 19, Color("77577f"))

func _draw_pipe(x: float, gap_y: float, golden: bool = false) -> void:
	var gap_top := gap_y - PIPE_GAP * 0.5
	var gap_bottom := gap_y + PIPE_GAP * 0.5
	_draw_pipe_body(Rect2(x, -20.0, PIPE_WIDTH, gap_top + 20.0), true, golden)
	_draw_pipe_body(Rect2(x, gap_bottom, PIPE_WIDTH, FLOOR_Y - gap_bottom), false, golden)

func _draw_pipe_body(rect: Rect2, upper: bool, golden: bool = false) -> void:
	var border := Color("8b5708") if golden else Color("6a3c86")
	draw_rect(Rect2(rect.position - Vector2(4, 0), rect.size + Vector2(8, 0)), border)
	draw_rect(rect, Color("ffc83e") if golden else Color("b678e8"))
	draw_rect(Rect2(rect.position.x + 12, rect.position.y, 16, rect.size.y), Color("fff3a1") if golden else Color("f3d8ff"))
	draw_rect(Rect2(rect.position.x + 80, rect.position.y, 12, rect.size.y), Color("c98519") if golden else Color("8e61b8"))
	var lip_y := rect.end.y - 22.0 if upper else rect.position.y
	draw_rect(Rect2(rect.position.x - 12.0, lip_y, PIPE_WIDTH + 24.0, 24.0), border)
	draw_rect(Rect2(rect.position.x - 7.0, lip_y + 4.0, PIPE_WIDTH + 14.0, 16.0), Color("ffe36a") if golden else Color("d7a8ff"))
	draw_rect(Rect2(rect.position.x + 8.0, lip_y + 5.0, 21.0, 13.0), Color("fffbd5"))
