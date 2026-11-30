extends Node2D

# Nivel 4: recorrer una enorme distancia lanzando al pollito.
# Sin enemigos. Arrastra hacia atras y suelta, o presiona ESPACIO.
const WORLD_GOAL := 5000.0
const WORLD_GROUND := 468.0
const SCREEN_W := 960.0
const SCREEN_H := 540.0
const GRAVITY := 920.0
const MAX_DRAG := 145.0
const LAUNCH_MULTIPLIER := 9.6
const BIRD_RADIUS := 31.0
# Puertas de dos pilares: hay que cruzar por el hueco libre.
# Cada obstaculo tiene un tramo superior y otro inferior.
const OBSTACLE_W := 92.0
const OBSTACLES := [
	{"x": 820.0, "top": 133.0, "bottom": 308.0},
	{"x": 1500.0, "top": 175.0, "bottom": 355.0},
	{"x": 2220.0, "top": 126.0, "bottom": 293.0},
	{"x": 2940.0, "top": 178.0, "bottom": 351.0},
	{"x": 3670.0, "top": 140.0, "bottom": 310.0},
	{"x": 4380.0, "top": 163.0, "bottom": 338.0},
]
const SAFE_GROUND_GAP := 52.0

@onready var bird: AnimatedSprite2D = $PollitoAngry
@onready var camera: Camera2D = $Camera2D

var bird_pos := Vector2(150.0, WORLD_GROUND - BIRD_RADIUS)
var bird_velocity := Vector2.ZERO
var anchor := Vector2(150.0, WORLD_GROUND - BIRD_RADIUS)
var dragging := false
var drag_pos := Vector2.ZERO
var flying := false
var finished := false
var camera_x := 0.0
var launches := 0
var failed_launches := 0
var warning_time := 0.0
var warning_message := ""
var cleared_obstacles := 0
var elapsed := 0.0
var best_distance := 0.0
var save_path := "user://record_nivel_4.txt"

func _ready() -> void:
	var viewport_size := get_viewport_rect().size
	camera.position = Vector2(SCREEN_W / 2.0, SCREEN_H / 2.0)
	camera.zoom = Vector2(viewport_size.x / SCREEN_W, viewport_size.y / SCREEN_H)
	camera.make_current()
	if bird.sprite_frames and bird.sprite_frames.has_animation("volar"):
		bird.play("volar")
	if FileAccess.file_exists(save_path):
		var f := FileAccess.open(save_path, FileAccess.READ)
		if f:
			best_distance = float(f.get_as_text())
	_reset()

func _reset() -> void:
	bird_pos = Vector2(150.0, WORLD_GROUND - BIRD_RADIUS)
	anchor = bird_pos
	bird_velocity = Vector2.ZERO
	camera_x = 0.0
	launches = 0
	failed_launches = 0
	cleared_obstacles = 0
	warning_time = 0.0
	warning_message = ""
	elapsed = 0.0
	finished = false
	flying = false
	dragging = false
	bird.rotation = 0.0
	_update_bird()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://menu_principal_tscn.tscn")
		elif event.keycode == KEY_R:
			_reset()
		elif event.keycode == KEY_SPACE:
			if finished:
				_reset()
			elif not flying:
				_launch(Vector2(860.0, -710.0))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if finished:
				_reset()
			elif not flying:
				var world_mouse := _screen_to_world(event.position)
				if world_mouse.distance_to(bird_pos) < 100.0:
					dragging = true
					drag_pos = world_mouse
		else:
			if dragging:
				dragging = false
				var pull := anchor - drag_pos
				if pull.length() >= 12.0:
					_launch(pull * LAUNCH_MULTIPLIER)
				else:
					bird_pos = anchor
				_update_bird()
	elif event is InputEventMouseMotion and dragging:
		drag_pos = _screen_to_world(event.position)
		var pull := (drag_pos - anchor).limit_length(MAX_DRAG)
		bird_pos = anchor + pull
		_update_bird()
		queue_redraw()

func _screen_to_world(screen_pos: Vector2) -> Vector2:
	var viewport_size := get_viewport_rect().size
	return Vector2(screen_pos.x * SCREEN_W / viewport_size.x + camera_x, screen_pos.y * SCREEN_H / viewport_size.y)

func _launch(impulse: Vector2) -> void:
	bird_pos = anchor
	bird_velocity = impulse.limit_length(1450.0)
	flying = true
	launches += 1
	queue_redraw()

func _physics_process(delta: float) -> void:
	delta = minf(delta, 0.04)
	elapsed += delta
	warning_time = maxf(0.0, warning_time - delta)
	if flying and not finished:
		# Subpasos: impiden atravesar columnas al volar muy rapido.
		var steps := maxi(1, ceili(bird_velocity.length() * delta / 9.0))
		var step_delta := delta / float(steps)
		for _step in range(steps):
			bird_velocity.y += GRAVITY * step_delta
			bird_pos += bird_velocity * step_delta
			bird.rotation = clampf(bird_velocity.angle() * 0.45, -0.5, 0.8)
			if _hit_obstacle(bird_pos):
				_fail_launch()
				break
			if bird_pos.x >= WORLD_GOAL:
				_win()
				break
			if bird_pos.y >= WORLD_GROUND - BIRD_RADIUS and bird_velocity.y > 0.0:
				bird_pos.y = WORLD_GROUND - BIRD_RADIUS
				bird_velocity = Vector2.ZERO
				flying = false
				anchor = bird_pos
				bird.rotation = 0.0
				break
			if bird_pos.y < BIRD_RADIUS + 8.0:
				bird_pos.y = BIRD_RADIUS + 8.0
				bird_velocity.y = maxf(0.0, bird_velocity.y)
		_update_cleared_obstacles()
	_update_bird()
	var target_camera := clampf(bird_pos.x - 275.0, 0.0, WORLD_GOAL - 340.0)
	camera_x = lerpf(camera_x, target_camera, minf(delta * 5.0, 1.0))
	queue_redraw()

func _hit_obstacle(point: Vector2) -> bool:
	# Colision circular aproximada con los rectangulos visibles.
	for obstacle in OBSTACLES:
		var x := float(obstacle["x"])
		if point.x + BIRD_RADIUS < x or point.x - BIRD_RADIUS > x + OBSTACLE_W:
			continue
		var top_end := float(obstacle["top"])
		var bottom_start := float(obstacle["bottom"])
		if _circle_touches_rect(point, Rect2(x, 0.0, OBSTACLE_W, top_end)):
			return true
		if _circle_touches_rect(point, Rect2(x, bottom_start, OBSTACLE_W, WORLD_GROUND - bottom_start)):
			return true
	return false

func _circle_touches_rect(point: Vector2, rect: Rect2) -> bool:
	var closest := Vector2(
		clampf(point.x, rect.position.x, rect.end.x),
		clampf(point.y, rect.position.y, rect.end.y)
	)
	return point.distance_squared_to(closest) < BIRD_RADIUS * BIRD_RADIUS

func _update_cleared_obstacles() -> void:
	var count := 0
	for obstacle in OBSTACLES:
		if bird_pos.x > float(obstacle["x"]) + OBSTACLE_W + BIRD_RADIUS:
			count += 1
	cleared_obstacles = maxi(cleared_obstacles, count)

func _fail_launch() -> void:
	# Si el tiro es incorrecto, vuelve al ultimo punto seguro
	# para poder apuntar otra vez, sin atravesar la barrera.
	failed_launches += 1
	warning_message = "¡CHOCASTE! APUNTA POR EL HUECO"
	warning_time = 2.2
	flying = false
	dragging = false
	bird_velocity = Vector2.ZERO
	bird_pos = anchor
	bird.rotation = 0.0

func _win() -> void:
	finished = true
	flying = false
	dragging = false
	bird_pos = Vector2(WORLD_GOAL, WORLD_GROUND - BIRD_RADIUS)
	bird_velocity = Vector2.ZERO
	bird.rotation = 0.0
	_save_record()
	# La bandera del nivel 4 conecta con el enfrentamiento final.
	await get_tree().create_timer(2.0).timeout
	if is_inside_tree():
		get_tree().change_scene_to_file("res://nivel_5_final.tscn")

func _save_record() -> void:
	best_distance = maxf(best_distance, bird_pos.x - 150.0)
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(str(best_distance))

func _update_bird() -> void:
	if bird:
		bird.position = Vector2(bird_pos.x - camera_x, bird_pos.y)

func _draw() -> void:
	# El escenario se desplaza con el pollito: valles, praderas y montanas.
	for k in range(20):
		var t := float(k) / 19.0
		draw_rect(Rect2(0, t * SCREEN_H, SCREEN_W, SCREEN_H / 19.0 + 2.0), Color(0.49 + 0.35 * t, 0.71 + 0.24 * t, 0.99, 1.0))
	var sun_x := 770.0 - fmod(camera_x * 0.06, 240.0)
	draw_circle(Vector2(sun_x, 95), 70, Color(1.0, 0.97, 0.75, 0.19))
	draw_circle(Vector2(sun_x, 95), 37, Color(1.0, 0.98, 0.80))
	for k in range(18):
		var cx := float(k) * 110.0 - fmod(camera_x * 0.14, 110.0)
		var mountain_y := 360.0 + sin(k * 2.0) * 55.0
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 110, 460), Vector2(cx, mountain_y - 115), Vector2(cx + 145, 460)]), Color("97a5d8"))
		draw_colored_polygon(PackedVector2Array([Vector2(cx - 30, mountain_y - 83), Vector2(cx, mountain_y - 115), Vector2(cx + 33, mountain_y - 83), Vector2(cx + 10, mountain_y - 91)]), Color("e9f0fc"))
	for k in range(14):
		var cx := float(k) * 115.0 - fmod(camera_x * 0.30, 115.0)
		draw_circle(Vector2(cx, 470), 130, Color("71c8a8"))
		draw_circle(Vector2(cx + 76, 470), 107, Color("55b897"))
	for k in range(13):
		var cx := float(k) * 170.0 - fmod(camera_x * 0.22, 170.0)
		_draw_cloud(Vector2(cx + 40, 100 + sin(k * 1.3) * 35))

	draw_rect(Rect2(0, WORLD_GROUND, SCREEN_W, SCREEN_H - WORLD_GROUND), Color("946044"))
	draw_rect(Rect2(0, WORLD_GROUND, SCREEN_W, 12), Color("67c569"))
	for k in range(70):
		var grass_x := float(k) * 17.0 - fmod(camera_x, 17.0)
		draw_line(Vector2(grass_x, WORLD_GROUND + 2), Vector2(grass_x + 4, WORLD_GROUND - 6 - (k % 3) * 2), Color("459b57"), 2)

	# Barreras flotantes de roca y cristal: dos pilares dejan un hueco.
	for obstacle in OBSTACLES:
		_draw_obstacle(obstacle)

	# Marcadores del camino cada 500 metros.
	for marker in range(500, 5500, 500):
		var mx := float(marker) - camera_x
		if mx > -50 and mx < SCREEN_W + 50:
			draw_line(Vector2(mx, WORLD_GROUND), Vector2(mx, WORLD_GROUND - 49), Color("5e478b"), 4)
			draw_circle(Vector2(mx, WORLD_GROUND - 51), 8, Color("fff0ad"))
			draw_string(ThemeDB.fallback_font, Vector2(mx - 30, WORLD_GROUND - 65), str(marker) + " m", HORIZONTAL_ALIGNMENT_CENTER, 70, 16, Color("4b3977"))

	# Resortera donde el pollito espera antes de cada lanzamiento.
	if not flying and not finished:
		var a := anchor - Vector2(camera_x, 0.0)
		draw_line(a + Vector2(-15, 35), a + Vector2(-14, -25), Color("6b3e33"), 10)
		draw_line(a + Vector2(16, 35), a + Vector2(13, -25), Color("835442"), 10)
		if dragging:
			var b := bird_pos - Vector2(camera_x, 0.0)
			draw_line(a + Vector2(-13, -23), b, Color("462b69"), 5)
			draw_line(a + Vector2(13, -23), b, Color("462b69"), 5)
			var arrow_end := b + (anchor - bird_pos).limit_length(145.0)
			draw_line(b, arrow_end, Color("fce376"), 4)

	var goal_x := WORLD_GOAL - camera_x
	if goal_x > -100 and goal_x < SCREEN_W + 150:
		draw_rect(Rect2(goal_x - 25, WORLD_GROUND - 145, 18, 145), Color("7453a1"))
		draw_colored_polygon(PackedVector2Array([Vector2(goal_x - 10, WORLD_GROUND - 143), Vector2(goal_x + 116, WORLD_GROUND - 123), Vector2(goal_x - 10, WORLD_GROUND - 94)]), Color("ffc94c"))
		draw_string(ThemeDB.fallback_font, Vector2(goal_x + 5, WORLD_GROUND - 113), "META", HORIZONTAL_ALIGNMENT_LEFT, -1, 23, Color("5c3b16"))

	# HUD
	draw_rect(Rect2(13, 12, 405, 80), Color(1, 1, 1, 0.76))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(24, 42), "NIVEL 4  /  GRAN LANZAMIENTO", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("4f2c78"))
	draw_string(font, Vector2(24, 74), "DISTANCIA: " + str(int(maxf(0.0, bird_pos.x - 150.0))) + " / 4850 m", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("4f2c78"))
	draw_string(font, Vector2(670, 39), "TIROS: " + str(launches), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("4f2c78"))
	draw_string(font, Vector2(670, 67), "PUERTAS: " + str(cleared_obstacles) + "/" + str(OBSTACLES.size()), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("4f2c78"))
	if warning_time > 0.0:
		draw_rect(Rect2(260, 96, 440, 47), Color(0.34, 0.11, 0.30, 0.85))
		draw_string(font, Vector2(283, 126), warning_message, HORIZONTAL_ALIGNMENT_CENTER, 390, 19, Color.WHITE)
	if finished:
		_draw_message("¡RECORRIDO COMPLETADO!", "¡EL POLLITO ALCANZÓ LA META!", "R = REINICIAR  /  ESC = MENÚ")
	elif not flying:
		_draw_message("¡SUPERA LAS PUERTAS!", "APUNTA AL HUECO ENTRE LOS PILARES", "ARRASTRA Y SUELTA / ESPACIO = TIRO RÁPIDO")

func _draw_obstacle(obstacle: Dictionary) -> void:
	var x := float(obstacle["x"]) - camera_x
	if x + OBSTACLE_W < -12.0 or x > SCREEN_W + 12.0:
		return
	var top_end := float(obstacle["top"])
	var bottom_start := float(obstacle["bottom"])
	_draw_pillar(Rect2(x, 0.0, OBSTACLE_W, top_end), true)
	_draw_pillar(Rect2(x, bottom_start, OBSTACLE_W, WORLD_GROUND - bottom_start), false)
	# Indicador suave del hueco: por aqui debe pasar el pollito.
	draw_line(Vector2(x + 5, top_end + 5), Vector2(x + OBSTACLE_W - 5, top_end + 5), Color("fff2af", 0.75), 3.0)
	draw_line(Vector2(x + 5, bottom_start - 5), Vector2(x + OBSTACLE_W - 5, bottom_start - 5), Color("fff2af", 0.75), 3.0)

func _draw_pillar(rect: Rect2, upside_down: bool) -> void:
	# Roca morada con bordes de cristal, acorde con los paisajes del juego.
	draw_rect(Rect2(rect.position - Vector2(3, 0), rect.size + Vector2(6, 0)), Color("33204f"))
	draw_rect(rect, Color("7750ad"))
	draw_rect(Rect2(rect.position.x + 10, rect.position.y, 14, rect.size.y), Color("b789e4"))
	draw_rect(Rect2(rect.end.x - 16, rect.position.y, 9, rect.size.y), Color("4e347d"))
	var edge_y := rect.end.y - 19.0 if upside_down else rect.position.y
	draw_rect(Rect2(rect.position.x - 10, edge_y, rect.size.x + 20, 19), Color("3c235e"))
	draw_rect(Rect2(rect.position.x - 5, edge_y + 4, rect.size.x + 10, 11), Color("d4a1f4"))

func _draw_cloud(center: Vector2) -> void:
	draw_circle(center + Vector2(-23, 7), 23, Color(1, 1, 1, 0.66))
	draw_circle(center, 33, Color(1, 1, 1, 0.87))
	draw_circle(center + Vector2(28, 8), 25, Color(1, 1, 1, 0.70))

func _draw_message(a: String, b: String, c: String) -> void:
	draw_rect(Rect2(175, 125, 610, 158), Color(0.98, 0.97, 1.0, 0.86))
	draw_rect(Rect2(175, 125, 610, 5), Color("a577df"))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(212, 175), a, HORIZONTAL_ALIGNMENT_CENTER, 535, 27, Color("553074"))
	draw_string(font, Vector2(212, 222), b, HORIZONTAL_ALIGNMENT_CENTER, 535, 18, Color("553074"))
	draw_string(font, Vector2(212, 256), c, HORIZONTAL_ALIGNMENT_CENTER, 535, 16, Color("755a8c"))
