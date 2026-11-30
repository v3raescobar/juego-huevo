extends Node2D

# Nivel final: plataformas, jefe Huevo Dorado y transformacion del pollito.
# Godot 4.2. Sin plugins ni recursos externos adicionales.
const WIDTH := 960.0
const HEIGHT := 540.0
const WORLD_END := 4600.0
const CAMERA_LEAD_X := 75.0
const CAMERA_SMOOTH_SPEED := 5.5
const MAP_ART := preload("res://mapa_masmorra.png")
const BITE_SHEET := preload("res://serpiente_animaciones/ataque_mordida_12f.png")
const DEFENSE_SHEET := preload("res://gallo_animaciones/defensa_escudo_12f.png")
const GUARDIAN_SHEET := preload("res://minienemigos/huevo_guardian_12f.png")
const GUARDIAN_ATTACK_SHEET := preload("res://minienemigos/huevo_ataque_melee_12f.png")
const BAT_SHEET := preload("res://minienemigos/murcielago_12f.png")
const BITE_FRAME_COUNT := 12
const BITE_FRAME_SIZE := 362.0
const DEFENSE_FRAME_COUNT := 12
const DEFENSE_FRAME_SIZE := 362.0
const MINION_FRAME_COUNT := 12
const GUARDIAN_ATTACK_DURATION := 1.0
const GUARDIAN_ATTACK_IMPACT := 0.5833
const GUARDIAN_ATTACK_COOLDOWN := 2.7
const GUARDIAN_MELEE_RANGE := 350.0
const GUARDIAN_LUNGE_DISTANCE := 145.0
const GROUND_Y := 650.0
const GRAVITY := 1100.0
const JUMP := -565.0
const WALK := 245.0
const GROUND_ACCELERATION := 1900.0
const AIR_ACCELERATION := 1150.0
const GROUND_FRICTION := 2200.0
const COYOTE_TIME := 0.13
const JUMP_BUFFER_TIME := 0.14
const DASH_SPEED := 680.0
const DIVE_SPEED := 790.0
const DIVE_LANDING_TIME := 0.22
const BIRD_RADIUS := 26.0
const BIRD_SCALE := Vector2(1.40, 1.40)
const DEFENSE_SCALE := Vector2(0.82, 0.82)
const DEFENSE_FEET_FROM_PIVOT := 115.0
const BOSS_X := 4020.0
const BOSS_Y := 550.0
const BOSS_START := Vector2(BOSS_X, BOSS_Y)
const BOSS_PATROL_RANGE := Vector2(190.0, 24.0)
const BOSS_PATROL_SPEED := 1.85
const BOSS_TELEPORT_POINTS := [Vector2(BOSS_X - 250.0, BOSS_Y), Vector2(BOSS_X + 250.0, BOSS_Y), Vector2(BOSS_X, BOSS_Y - 40.0)]
const BOSS_FIGHT_START_X := BOSS_X - 700.0
const MINION_ACTIVE_RANGE := 620.0
const GUARDIAN_RENDER_SIZE := 250.0
const BAT_RENDER_SIZE := 250.0
const GUARDIAN_POSITIONS := [Vector2(720.0, GROUND_Y - 120.0), Vector2(1570.0, GROUND_Y - 120.0), Vector2(2480.0, GROUND_Y - 120.0), Vector2(3390.0, GROUND_Y - 120.0), Vector2(3950.0, GROUND_Y - 120.0)]
const BAT_BASE_POSITIONS := [Vector2(1120.0, GROUND_Y - 245.0), Vector2(2030.0, GROUND_Y - 225.0), Vector2(2910.0, GROUND_Y - 250.0), Vector2(3650.0, GROUND_Y - 235.0), Vector2(4260.0, GROUND_Y - 255.0)]
const BOSS_MOUTH_OFFSET := Vector2(-67.0, -65.0)
const TAIL_NEAR := 75.0
const TAIL_REACH := 255.0
const TAIL_HEIGHT := 105.0
const SERPENT_SCALE := Vector2(1.35, 1.35)
const ENERGY_CHARGE := 0.36
const ENERGY_RECOVERY := 0.30
const TAIL_CHARGE := 0.50
const TAIL_RECOVERY := 0.32
const DEFEAT_DURATION := 0.85
const BITE_WINDUP := 0.667
const BITE_RECOVERY := 0.333
const BITE_LUNGE := 86.0
const GUARD_TIME := 0.85
const NEST := Vector2(4470.0, GROUND_Y)
const NEST_ARRIVAL := 2.65
const PLATFORM_DATA := [
	Rect2(-300.0, GROUND_Y, WORLD_END + 300.0, 90.0)
]

@onready var bird: AnimatedSprite2D = $Pollito
@onready var serpent: AnimatedSprite2D = $SerpienteJefe
@onready var camera: Camera2D = $Camera2D

var player_pos := Vector2(90.0, GROUND_Y - BIRD_RADIUS)
var player_vel := Vector2.ZERO
var cam_x := 0.0
var grounded := false
var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var air_jumps_remaining := 1
var double_jump_timer := 0.0
var facing := 1
var dash_timer := 0.0
var dash_cooldown := 0.0
var diving := false
var dive_elapsed := 0.0
var dive_landing := 0.0
var dive_impact := Vector2.ZERO
var invuln := 0.0
var hit_flash := 0.0
var camera_shake_time := 0.0
var camera_shake_duration := 0.0
var camera_shake_strength := 0.0
var impact_particles: Array[Dictionary] = []
var health := 3
var guard_timer := 0.0
var guard_cooldown := 0.0
var guard_flash := 0.0
var boss_health := 4
var boss_position := BOSS_START
var boss_patrol_origin := BOSS_START
var boss_patrol_phase := 0.0
var boss_invuln := 0.0
var boss_attack_timer := 1.4
var boss_teleport_timer := 2.6
var boss_teleport_windup := 0.0
var boss_teleport_arrival := 0.0
var boss_teleport_index := 0
var tail_timer := 2.0
var tail_windup := -1.0
var energy_release := 0.0
var bite_timer := 0.0
var bite_cooldown := 0.0
var bite_origin := Vector2.ZERO
var bite_direction := -1.0
var shots: Array[Dictionary] = []
var guardians_alive := [true, true]
var guardian_contact_cooldowns := [0.0, 0.0]
var guardian_attack_cooldowns := []
var guardian_attack_elapsed := []
var guardian_attack_directions := []
var bats_alive := [true, true]
var bat_fire_timers := [0.8, 1.8]
var mode := "playing"
var win_elapsed := 0.0
var win_start := Vector2.ZERO
var elapsed := 0.0
var checkpoint := Vector2(90.0, GROUND_Y - BIRD_RADIUS)

func _ready() -> void:
	var size := get_viewport_rect().size
	camera.position = Vector2(WIDTH * 0.57, HEIGHT * 0.73)
	camera.zoom = Vector2(size.x / WIDTH, size.y / HEIGHT) * 0.68
	camera.make_current()
	_setup_bite_animation()
	_setup_defense_animation()
	if bird.sprite_frames and bird.sprite_frames.has_animation("quieto"):
		bird.play("quieto")
	_reset()

func _setup_bite_animation() -> void:
	var frames := serpent.sprite_frames
	if frames.has_animation("mordida"):
		frames.remove_animation("mordida")
	frames.add_animation("mordida")
	frames.set_animation_speed("mordida", 12.0)
	frames.set_animation_loop("mordida", false)
	for frame_index in range(BITE_FRAME_COUNT):
		var atlas := AtlasTexture.new()
		atlas.atlas = BITE_SHEET
		atlas.region = Rect2(
			float(frame_index % 4) * BITE_FRAME_SIZE,
			float(frame_index / 4) * BITE_FRAME_SIZE,
			BITE_FRAME_SIZE,
			BITE_FRAME_SIZE
		)
		atlas.filter_clip = true
		frames.add_frame("mordida", atlas)

func _setup_defense_animation() -> void:
	var frames := bird.sprite_frames
	if frames.has_animation("defensa"):
		frames.remove_animation("defensa")
	frames.add_animation("defensa")
	frames.set_animation_speed("defensa", 12.0)
	frames.set_animation_loop("defensa", false)
	for frame_index in range(DEFENSE_FRAME_COUNT):
		var atlas := AtlasTexture.new()
		atlas.atlas = DEFENSE_SHEET
		atlas.region = Rect2(
			float(frame_index % 4) * DEFENSE_FRAME_SIZE,
			float(frame_index / 4) * DEFENSE_FRAME_SIZE,
			DEFENSE_FRAME_SIZE,
			DEFENSE_FRAME_SIZE
		)
		atlas.filter_clip = true
		frames.add_frame("defensa", atlas)

func _reset() -> void:
	player_pos = Vector2(90.0, GROUND_Y - BIRD_RADIUS)
	checkpoint = player_pos
	player_vel = Vector2.ZERO
	cam_x = 0.0
	grounded = true
	coyote_timer = COYOTE_TIME
	jump_buffer_timer = 0.0
	air_jumps_remaining = 1
	double_jump_timer = 0.0
	facing = 1
	bird.flip_h = false
	dash_timer = 0.0
	dash_cooldown = 0.0
	diving = false
	dive_elapsed = 0.0
	dive_landing = 0.0
	invuln = 0.0
	hit_flash = 0.0
	camera_shake_time = 0.0
	camera_shake_duration = 0.0
	camera_shake_strength = 0.0
	camera.offset = Vector2.ZERO
	impact_particles.clear()
	health = 3
	guard_timer = 0.0
	guard_cooldown = 0.0
	guard_flash = 0.0
	boss_health = 4
	boss_position = BOSS_START
	boss_patrol_origin = BOSS_START
	boss_patrol_phase = 0.0
	boss_invuln = 0.0
	boss_attack_timer = 1.1
	boss_teleport_timer = 2.6
	boss_teleport_windup = 0.0
	boss_teleport_arrival = 0.0
	boss_teleport_index = 0
	tail_timer = 1.65
	tail_windup = -1.0
	energy_release = 0.0
	bite_timer = 0.0
	bite_cooldown = 0.0
	guardians_alive.clear()
	guardian_contact_cooldowns.clear()
	guardian_attack_cooldowns.clear()
	guardian_attack_elapsed.clear()
	guardian_attack_directions.clear()
	for i in range(GUARDIAN_POSITIONS.size()):
		guardians_alive.append(true)
		guardian_contact_cooldowns.append(0.0)
		guardian_attack_cooldowns.append(0.7 + float(i % 2) * 0.9)
		guardian_attack_elapsed.append(0.0)
		guardian_attack_directions.append(1.0)
	bats_alive.clear()
	bat_fire_timers.clear()
	for i in range(BAT_BASE_POSITIONS.size()):
		bats_alive.append(true)
		bat_fire_timers.append(0.8 + float(i % 2) * 1.0)
	serpent.visible = true
	serpent.flip_h = true
	serpent.stop()
	shots.clear()
	mode = "playing"
	win_elapsed = 0.0
	bird.modulate = Color.WHITE
	bird.rotation = 0.0
	bird.scale = BIRD_SCALE
	_update_serpent()
	_play_animation("quieto")
	_update_bird()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://menu_principal_tscn.tscn")
	elif event.keycode == KEY_R:
		_reset()
	elif (event.keycode == KEY_W or event.keycode == KEY_UP) and mode == "playing":
		jump_buffer_timer = JUMP_BUFFER_TIME
	elif event.keycode == KEY_Q and mode == "playing":
		if guard_cooldown <= 0.0 and dash_timer <= 0.0 and not diving:
			guard_timer = GUARD_TIME
			guard_cooldown = 0.95
	elif event.keycode == KEY_S or event.keycode == KEY_DOWN:
		if mode == "playing" and not grounded and not diving and dash_timer <= 0.0 and guard_timer <= 0.0:
			diving = true
			dive_elapsed = 0.0
			dive_landing = 0.0
			double_jump_timer = 0.0

func _physics_process(delta: float) -> void:
	delta = minf(delta, 0.04)
	elapsed += delta
	_update_camera_shake(delta)
	_update_impact_particles(delta)
	if mode == "winning":
		win_elapsed += delta
		_update_victory(delta)
		_update_bird()
		_update_serpent()
		queue_redraw()
		return

	invuln = maxf(0.0, invuln - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)
	if grounded:
		coyote_timer = COYOTE_TIME
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	dive_landing = maxf(0.0, dive_landing - delta)
	double_jump_timer = maxf(0.0, double_jump_timer - delta)
	guard_timer = maxf(0.0, guard_timer - delta)
	guard_cooldown = maxf(0.0, guard_cooldown - delta)
	guard_flash = maxf(0.0, guard_flash - delta)
	bite_cooldown = maxf(0.0, bite_cooldown - delta)
	boss_invuln = maxf(0.0, boss_invuln - delta)
	boss_teleport_arrival = maxf(0.0, boss_teleport_arrival - delta)
	energy_release = maxf(0.0, energy_release - delta)

	var horizontal := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		horizontal -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		horizontal += 1.0
	if horizontal != 0.0:
		facing = int(sign(horizontal))
		bird.flip_h = facing < 0
	if jump_buffer_timer > 0.0 and not diving and dash_timer <= 0.0 and guard_timer <= 0.0:
		if grounded or coyote_timer > 0.0:
			player_vel.y = JUMP
			grounded = false
			coyote_timer = 0.0
			jump_buffer_timer = 0.0
		elif air_jumps_remaining > 0:
			player_vel.y = JUMP * 0.90
			air_jumps_remaining -= 1
			double_jump_timer = 0.30
			jump_buffer_timer = 0.0
	if Input.is_key_pressed(KEY_SPACE) and not diving and dash_cooldown <= 0.0 and dash_timer <= 0.0 and guard_timer <= 0.0:
		dash_timer = 0.32
		dash_cooldown = 0.83
		player_vel.y = minf(player_vel.y, 0.0)

	dash_timer = maxf(0.0, dash_timer - delta)
	if dash_timer > 0.0:
		player_vel.x = DASH_SPEED * facing
	else:
		var desired_speed := horizontal * WALK
		if guard_timer > 0.0:
			desired_speed *= 0.40
		var acceleration := GROUND_ACCELERATION if grounded else AIR_ACCELERATION
		if horizontal == 0.0:
			acceleration = GROUND_FRICTION if grounded else AIR_ACCELERATION * 0.62
		player_vel.x = move_toward(player_vel.x, desired_speed, acceleration * delta)
	player_vel.y = minf(player_vel.y + GRAVITY * delta, 680.0)
	if diving:
		dive_elapsed += delta
		player_vel = Vector2(horizontal * WALK * 0.42, DIVE_SPEED)

	# Ground/platform collision with world-space rectangle tops.
	var old_bottom := player_pos.y + BIRD_RADIUS
	var was_airborne := not grounded
	var was_diving := diving
	var landing_speed := player_vel.y
	player_pos.x += player_vel.x * delta
	player_pos.x = clampf(player_pos.x, BIRD_RADIUS, WORLD_END - BIRD_RADIUS)
	player_pos.y += player_vel.y * delta
	grounded = false
	if player_vel.y >= 0.0:
		for platform in PLATFORM_DATA:
			var r: Rect2 = platform
			var top: float = r.position.y
			if player_pos.x + 19.0 > r.position.x and player_pos.x - 19.0 < r.end.x:
				if old_bottom <= top + 7.0 and player_pos.y + BIRD_RADIUS >= top:
					player_pos.y = top - BIRD_RADIUS
					player_vel.y = 0.0
					grounded = true
					coyote_timer = COYOTE_TIME
					air_jumps_remaining = 1
					break
	if grounded and was_airborne and landing_speed > 100.0:
		var hard_landing := was_diving or landing_speed > 440.0
		_spawn_impact_particles(Vector2(player_pos.x, GROUND_Y - 4.0), Color("e8d1ff"), 12 if hard_landing else 6, 1.0 if hard_landing else 0.55)
		if hard_landing:
			_trigger_camera_shake(5.0, 0.13)

	if player_pos.x > 1020.0 and checkpoint.x < 1020.0:
		checkpoint = Vector2(1050.0, GROUND_Y - BIRD_RADIUS)
	if player_pos.x > 1850.0 and checkpoint.x < 1850.0:
		checkpoint = Vector2(1870.0, GROUND_Y - BIRD_RADIUS)
	if player_pos.x > 2350.0 and checkpoint.x < 2350.0:
		checkpoint = Vector2(2370.0, GROUND_Y - BIRD_RADIUS)
	if player_pos.x > 3000.0 and checkpoint.x < 3000.0:
		checkpoint = Vector2(3020.0, GROUND_Y - BIRD_RADIUS)
	if player_pos.x > 3800.0 and checkpoint.x < 3800.0:
		checkpoint = Vector2(3820.0, GROUND_Y - BIRD_RADIUS)
	if player_pos.y > HEIGHT + 100.0:
		_hurt(1, true)
		return

	if player_pos.x >= BOSS_FIGHT_START_X and bite_timer <= 0.0:
		var teleporting := _update_boss_teleport(delta)
		if not teleporting:
			# The serpent patrols a much wider area around its current arena position.
			var preparing_attack := tail_windup > 0.0 or boss_attack_timer <= ENERGY_CHARGE
			var patrol_speed := BOSS_PATROL_SPEED * (0.30 if preparing_attack else 1.0)
			boss_patrol_phase += delta * patrol_speed
			var patrol_offset := Vector2(sin(boss_patrol_phase), sin(boss_patrol_phase * 2.0))
			boss_position = boss_patrol_origin + BOSS_PATROL_RANGE * patrol_offset
	_update_bite(delta)

	# Boss fires projectiles toward the player when they are nearby.
	if bite_timer <= 0.0 and boss_teleport_windup <= 0.0 and player_pos.x >= BOSS_FIGHT_START_X:
		boss_attack_timer -= delta
		if boss_attack_timer <= 0.0:
			boss_attack_timer = 1.9
			var start := boss_position + BOSS_MOUTH_OFFSET
			var direction := (player_pos - start).normalized()
			for spread in [-0.32, -0.16, 0.0, 0.16, 0.32]:
				shots.append({"pos": start, "vel": direction.rotated(spread) * 260.0})
			energy_release = ENERGY_RECOVERY

	# Tail whip telegraphs its attack for 0.5s; damage only at the impact moment.
	if bite_timer <= 0.0 and boss_teleport_windup <= 0.0 and player_pos.x >= BOSS_FIGHT_START_X:
		tail_timer -= delta
		if tail_timer <= 0.0 and tail_windup == -1.0:
			tail_windup = TAIL_CHARGE
			tail_timer = 2.60
	if tail_windup != -1.0:
		var previous_windup := tail_windup
		tail_windup -= delta
		if previous_windup > 0.0 and tail_windup <= 0.0:
			var relative_player := player_pos - boss_position
			if relative_player.x > -TAIL_REACH and relative_player.x < -TAIL_NEAR and absf(relative_player.y) < TAIL_HEIGHT:
				if _hurt():
					return
		if tail_windup <= -TAIL_RECOVERY:
			tail_windup = -1.0
	if _update_minions(delta):
		return

	for i in range(shots.size() - 1, -1, -1):
		var shot: Dictionary = shots[i]
		shot["pos"] = Vector2(shot["pos"]) + Vector2(shot["vel"]) * delta
		shots[i] = shot
		var center: Vector2 = shot["pos"]
		if center.distance_to(player_pos) < 32.0:
			shots.remove_at(i)
			if _hurt():
				return
		elif center.x < -60.0 or center.x > WORLD_END + 60.0 or center.y < -80.0 or center.y > GROUND_Y + 100.0:
			shots.remove_at(i)

	# Successful beak Slash: damage boss, grant invulnerability and bounce safely away.
	if boss_health > 0 and player_pos.distance_to(boss_position) < 115.0:
		if (dash_timer > 0.0 or diving) and boss_invuln <= 0.0:
			boss_health -= 1
			boss_invuln = 1.15
			invuln = maxf(invuln, 1.25)
			_spawn_impact_particles(boss_position + Vector2(0.0, -38.0), Color("ffe17a"), 18, 1.25)
			_trigger_camera_shake(8.0, 0.22)
			if diving:
				var bounce_side := -1.0 if player_pos.x < boss_position.x else 1.0
				player_pos.x = boss_position.x + bounce_side * 120.0
				player_vel = Vector2(bounce_side * 180.0, -300.0)
				grounded = false
			else:
				player_pos.x = boss_position.x - facing * 150.0
				player_vel = Vector2(-facing * 180.0, -180.0)
			diving = false
			dash_timer = 0.0
			if boss_health <= 0:
				_win()

	if diving and grounded:
		diving = false
		dive_landing = DIVE_LANDING_TIME
		dive_impact = player_pos + Vector2(0.0, BIRD_RADIUS)

	var velocity_lead := clampf(player_vel.x * 0.11, -34.0, 34.0)
	var target_x := clampf(player_pos.x - CAMERA_LEAD_X + velocity_lead, 0.0, WORLD_END - WIDTH)
	var camera_blend := 1.0 - exp(-delta * CAMERA_SMOOTH_SPEED)
	cam_x = lerpf(cam_x, target_x, camera_blend)
	_update_serpent()
	bird.scale = BIRD_SCALE
	bird.rotation = clampf(player_vel.y / 1100.0, -0.25, 0.4) if not grounded else 0.0
	if guard_timer > 0.0:
		if bird.animation != "defensa":
			bird.play("defensa")
		# The defense PNG includes the shield, so scale its rooster silhouette
		# independently to match the regular 0.82 character sprite.
		bird.scale = DEFENSE_SCALE
		bird.rotation = sin(elapsed * 16.0) * 0.035
	elif double_jump_timer > 0.0:
		_play_animation("saltar")
		var jump_strength := double_jump_timer / 0.30
		bird.rotation = facing * sin((1.0 - jump_strength) * PI) * 0.22
		bird.scale *= Vector2(lerpf(1.12, 1.0, 1.0 - jump_strength), lerpf(0.88, 1.04, 1.0 - jump_strength))
	elif diving:
		_play_animation("dash")
		var dive_pose := smoothstep(0.0, 0.12, dive_elapsed)
		bird.rotation = facing * lerpf(0.28, PI * 0.44, dive_pose)
		bird.scale *= Vector2(1.08, 0.92)
	elif dash_timer > 0.0:
		_play_animation("ataque")
	elif not grounded:
		_play_animation("saltar")
	elif dive_landing > 0.0:
		_play_animation("aterrizar")
		bird.scale *= Vector2(1.0, 1.0 - 0.18 * dive_landing / DIVE_LANDING_TIME)
	elif absf(player_vel.x) > 10.0:
		_play_animation("correr")
	else:
		_play_animation("quieto")

	bird.modulate = Color(1, 1, 1, 0.5) if invuln > 0.0 and fmod(elapsed * 10.0, 1.0) < 0.5 else Color.WHITE
	_update_bird()
	queue_redraw()

func _hurt(damage := 1, from_fall := false) -> bool:
	if mode != "playing":
		return false
	if not from_fall:
		if guard_timer > 0.0:
			guard_flash = 0.20
			_spawn_impact_particles(player_pos + Vector2(float(facing) * 48.0, -4.0), Color("b9f4ff"), 7, 0.65)
			_trigger_camera_shake(2.5, 0.09)
			return false
		if invuln > 0.0 or dash_timer > 0.0:
			return false
	if invuln <= 0.0:
		health -= damage
	hit_flash = 0.19
	_trigger_camera_shake(7.0, 0.20)
	invuln = 1.5
	player_pos = checkpoint
	_spawn_impact_particles(player_pos + Vector2(0.0, -20.0), Color("ff9a9d"), 13, 1.0)
	player_vel = Vector2.ZERO
	dash_timer = 0.0
	diving = false
	air_jumps_remaining = 1
	coyote_timer = COYOTE_TIME
	jump_buffer_timer = 0.0
	double_jump_timer = 0.0
	dive_landing = 0.0
	guard_timer = 0.0
	if health <= 0:
		_reset()
		return true
	return false

func _trigger_camera_shake(strength: float, duration: float) -> void:
	camera_shake_strength = maxf(camera_shake_strength, strength)
	camera_shake_duration = maxf(camera_shake_duration, duration)
	camera_shake_time = maxf(camera_shake_time, duration)

func _update_camera_shake(delta: float) -> void:
	if camera_shake_time <= 0.0:
		camera.offset = Vector2.ZERO
		return
	camera_shake_time = maxf(0.0, camera_shake_time - delta)
	var fade := camera_shake_time / maxf(camera_shake_duration, 0.001)
	var phase := elapsed * 82.0
	camera.offset = Vector2(sin(phase) * camera_shake_strength * fade, sin(phase * 1.31 + 0.8) * camera_shake_strength * 0.62 * fade)
	if camera_shake_time <= 0.0:
		camera_shake_strength = 0.0
		camera_shake_duration = 0.0
		camera.offset = Vector2.ZERO

func _spawn_impact_particles(origin: Vector2, tint: Color, count: int, speed_scale: float = 1.0) -> void:
	for i in range(count):
		var angle := PI * float(i) / float(maxi(count - 1, 1))
		var speed := randf_range(65.0, 165.0) * speed_scale
		var velocity := Vector2(cos(angle) * speed, -sin(angle) * speed - randf_range(15.0, 55.0))
		var lifetime := randf_range(0.22, 0.48)
		impact_particles.append({
			"position": origin + Vector2(randf_range(-7.0, 7.0), randf_range(-5.0, 5.0)),
			"velocity": velocity,
			"life": lifetime,
			"max_life": lifetime,
			"size": randf_range(2.0, 5.0),
			"color": tint
		})

func _update_impact_particles(delta: float) -> void:
	for i in range(impact_particles.size() - 1, -1, -1):
		var particle: Dictionary = impact_particles[i]
		var life := float(particle["life"]) - delta
		if life <= 0.0:
			impact_particles.remove_at(i)
			continue
		var velocity: Vector2 = particle["velocity"]
		velocity.y += 250.0 * delta
		particle["velocity"] = velocity
		particle["position"] = Vector2(particle["position"]) + velocity * delta
		particle["life"] = life
		impact_particles[i] = particle

func _update_boss_teleport(delta: float) -> bool:
	if boss_teleport_windup > 0.0:
		boss_teleport_windup = maxf(0.0, boss_teleport_windup - delta)
		if boss_teleport_windup <= 0.0:
			boss_teleport_index = (boss_teleport_index + 1) % BOSS_TELEPORT_POINTS.size()
			boss_patrol_origin = BOSS_TELEPORT_POINTS[boss_teleport_index]
			boss_position = boss_patrol_origin
			boss_patrol_phase = 0.0
			boss_teleport_arrival = 0.42
			boss_teleport_timer = 4.2
		return true
	if tail_windup != -1.0 or energy_release > 0.0:
		return false
	boss_teleport_timer -= delta
	if boss_teleport_timer <= 0.0:
		boss_teleport_windup = 0.45
		boss_teleport_timer = 4.2
		return true
	return false

func _update_bite(delta: float) -> void:
	if bite_timer <= 0.0:
		var gap := player_pos - boss_position
		if bite_cooldown > 0.0 or tail_windup != -1.0 or energy_release > 0.0 or boss_teleport_windup > 0.0 or boss_attack_timer <= ENERGY_CHARGE:
			return
		if absf(gap.x) > 176.0 or absf(gap.y) > 115.0:
			return
		bite_origin = boss_position
		bite_direction = -1.0 if gap.x < 0.0 else 1.0
		bite_timer = BITE_WINDUP + BITE_RECOVERY
		bite_cooldown = 1.7
		return

	var previous := bite_timer
	bite_timer = maxf(0.0, bite_timer - delta)
	var reach := 1.0 - smoothstep(0.0, BITE_RECOVERY, BITE_RECOVERY - bite_timer)
	if bite_timer > BITE_RECOVERY:
		reach = -0.18 * smoothstep(0.0, BITE_WINDUP, BITE_WINDUP + BITE_RECOVERY - bite_timer)
	boss_position = bite_origin + Vector2(bite_direction * BITE_LUNGE * reach, 0.0)
	if previous > BITE_RECOVERY and bite_timer <= BITE_RECOVERY:
		var gap := player_pos - bite_origin
		if gap.x * bite_direction > -22.0 and gap.x * bite_direction < BITE_LUNGE + 112.0 and absf(gap.y) < 110.0:
			_hurt(2)

func _update_minions(delta: float) -> bool:
	if mode != "playing" or boss_health <= 0:
		return false
	var player_attacking := dash_timer > 0.0 or diving
	for i in range(GUARDIAN_POSITIONS.size()):
		if not guardians_alive[i]:
			continue
		var guardian_position := _guardian_world_position(i)
		if absf(player_pos.x - guardian_position.x) > MINION_ACTIVE_RANGE:
			continue
		guardian_attack_cooldowns[i] = maxf(0.0, guardian_attack_cooldowns[i] - delta)
		var attack_elapsed: float = guardian_attack_elapsed[i]
		var attack_direction: float = guardian_attack_directions[i]
		var lunge := _guardian_lunge_amount(attack_elapsed)
		var attacker_position := guardian_position + Vector2(attack_direction * lunge, 0.0)
		guardian_contact_cooldowns[i] = maxf(0.0, guardian_contact_cooldowns[i] - delta)
		var guardian_hit_position := attacker_position + Vector2(0.0, 68.0)
		var distance := guardian_hit_position.distance_to(player_pos)
		if player_attacking and distance < 112.0:
			guardians_alive[i] = false
			continue
		if attack_elapsed > 0.0:
			var next_attack_elapsed := minf(GUARDIAN_ATTACK_DURATION, attack_elapsed + delta)
			if attack_elapsed < GUARDIAN_ATTACK_IMPACT and next_attack_elapsed >= GUARDIAN_ATTACK_IMPACT:
				if absf(player_pos.x - (attacker_position.x + attack_direction * 42.0)) < 150.0 and absf(player_pos.y - guardian_hit_position.y) < 125.0:
					if _hurt():
						return true
			guardian_attack_elapsed[i] = 0.0 if next_attack_elapsed >= GUARDIAN_ATTACK_DURATION else next_attack_elapsed
			continue
		if guardian_attack_cooldowns[i] <= 0.0 and absf(player_pos.x - guardian_position.x) < GUARDIAN_MELEE_RANGE and absf(player_pos.y - guardian_position.y) < 260.0:
			guardian_attack_directions[i] = 1.0 if player_pos.x >= guardian_position.x else -1.0
			guardian_attack_elapsed[i] = 0.0001
			guardian_attack_cooldowns[i] = GUARDIAN_ATTACK_COOLDOWN
			continue
		if distance < 82.0 and guardian_contact_cooldowns[i] <= 0.0:
			guardian_contact_cooldowns[i] = 0.9
			if _hurt():
				return true

	for i in range(BAT_BASE_POSITIONS.size()):
		if not bats_alive[i]:
			continue
		var bat_position := _bat_world_position(i)
		if absf(player_pos.x - bat_position.x) > MINION_ACTIVE_RANGE:
			continue
		if player_attacking and bat_position.distance_to(player_pos) < 135.0:
			bats_alive[i] = false
			continue
		bat_fire_timers[i] = maxf(0.0, bat_fire_timers[i] - delta)
		if bat_fire_timers[i] <= 0.0 and bat_position.distance_to(player_pos) < 900.0:
			bat_fire_timers[i] = 2.6
			var direction := (player_pos - bat_position).normalized()
			shots.append({"pos": bat_position, "vel": direction * 235.0, "kind": "bat"})
	return false

func _bat_world_position(index: int) -> Vector2:
	var phase := elapsed * 2.3 + float(index) * PI
	var base: Vector2 = BAT_BASE_POSITIONS[index]
	return base + Vector2(sin(phase) * 82.0, sin(phase * 1.45) * 37.0)

func _guardian_world_position(index: int) -> Vector2:
	var phase := elapsed * 1.45 + float(index) * 1.7
	var base: Vector2 = GUARDIAN_POSITIONS[index]
	return base + Vector2(sin(phase) * 18.0, sin(phase * 2.0) * 4.5)

func _guardian_lunge_amount(attack_elapsed: float) -> float:
	if attack_elapsed < 0.33:
		return 0.0
	if attack_elapsed < GUARDIAN_ATTACK_IMPACT:
		return GUARDIAN_LUNGE_DISTANCE * smoothstep(0.33, GUARDIAN_ATTACK_IMPACT, attack_elapsed)
	return GUARDIAN_LUNGE_DISTANCE * (1.0 - smoothstep(GUARDIAN_ATTACK_IMPACT, 0.92, attack_elapsed))

func _win() -> void:
	mode = "winning"
	win_start = player_pos
	shots.clear()
	player_vel = Vector2.ZERO

func _update_victory(delta: float) -> void:
	var approach := smoothstep(0.60, NEST_ARRIVAL, win_elapsed)
	var target := NEST + Vector2(-43.0, -BIRD_RADIUS)
	player_pos = win_start.lerp(target, approach)
	player_pos.y -= absf(sin(approach * TAU * 2.0)) * 16.0
	var camera_blend := 1.0 - exp(-delta * CAMERA_SMOOTH_SPEED)
	cam_x = lerpf(cam_x, WORLD_END - WIDTH, camera_blend)
	bird.flip_h = win_start.x > target.x if approach < 1.0 else false
	_play_animation("correr" if approach > 0.0 and approach < 1.0 else "quieto")
	bird.modulate = Color.WHITE
	bird.rotation = 0.0
	bird.scale = BIRD_SCALE

func _update_serpent() -> void:
	var bob := sin(elapsed * 3.4)
	var pose := &"reposo"
	var frame_index := int(elapsed * 10.0) % 8
	var offset := Vector2(sin(elapsed * 1.7) * 4.0, bob * 8.0)
	var tilt := sin(elapsed * 2.2) * 0.035
	var stretch := Vector2(1.0 - bob * 0.018, 1.0 + bob * 0.025)
	var tint := Color.WHITE
	var teleport_alpha := 1.0
	var teleport_scale := 1.0
	if boss_teleport_windup > 0.0:
		var vanish_progress := 1.0 - boss_teleport_windup / 0.45
		var vanish_ease := smoothstep(0.0, 1.0, vanish_progress)
		teleport_alpha = 1.0 - vanish_ease
		teleport_scale = lerpf(1.0, 0.14, vanish_ease)
	elif boss_teleport_arrival > 0.0:
		var appear_progress := 1.0 - boss_teleport_arrival / 0.42
		var appear_ease := smoothstep(0.0, 1.0, appear_progress)
		teleport_alpha = appear_ease
		teleport_scale = lerpf(0.14, 1.0, appear_ease)
	stretch *= teleport_scale
	if boss_health == 0:
		var fall := clampf(win_elapsed / DEFEAT_DURATION, 0.0, 1.0)
		offset += Vector2(55.0 * fall, 170.0 * fall * fall)
		tilt -= 0.85 * fall
		stretch *= lerpf(1.0, 0.64, fall)
		tint = Color(1.0, 0.84, 0.96, 1.0 - smoothstep(0.15, 1.0, fall))
		serpent.visible = fall < 1.0
	else:
		if bite_timer > 0.0:
			pose = &"mordida"
			var bite_progress := 1.0 - bite_timer / (BITE_WINDUP + BITE_RECOVERY)
			frame_index = mini(BITE_FRAME_COUNT - 1, int(bite_progress * BITE_FRAME_COUNT))
			tilt += bite_direction * 0.10
			stretch *= Vector2(1.14, 0.94)
		elif tail_windup != -1.0:
			pose = &"cola"
			if tail_windup > 0.0:
				var windup := 1.0 - tail_windup / TAIL_CHARGE
				frame_index = int(windup * 4.0)
				offset += Vector2(13.0, -11.0) * windup
				tilt += 0.10 * windup
			else:
				var recovery := clampf(-tail_windup / TAIL_RECOVERY, 0.0, 1.0)
				frame_index = mini(7, 4 + int(recovery * 4.0))
				offset += Vector2(-17.0, 7.0) * (1.0 - recovery)
				tilt -= 0.09 * (1.0 - recovery)
		elif energy_release > 0.0:
			pose = &"energia"
			frame_index = 4 + mini(3, int((1.0 - energy_release / ENERGY_RECOVERY) * 4.0))
			offset += Vector2(11.0, -4.0) * energy_release / ENERGY_RECOVERY
		elif player_pos.x >= BOSS_FIGHT_START_X and boss_attack_timer <= ENERGY_CHARGE:
			pose = &"energia"
			var charge := 1.0 - boss_attack_timer / ENERGY_CHARGE
			frame_index = mini(3, int(charge * 4.0))
			offset += Vector2(7.0, -5.0) * charge

		var recoil := smoothstep(0.88, 1.15, boss_invuln)
		offset += Vector2(23.0, -12.0) * recoil
		tilt += 0.15 * recoil
		tint = Color.WHITE.lerp(Color(1.0, 0.48, 0.76), recoil)

	serpent.animation = pose
	serpent.flip_h = bite_direction < 0.0 if bite_timer > 0.0 else true
	serpent.frame = frame_index
	serpent.position = boss_position - Vector2(cam_x, 42.0) + offset
	serpent.rotation = tilt
	serpent.scale = SERPENT_SCALE * stretch
	tint.a *= teleport_alpha
	serpent.modulate = tint

func _play_animation(name: String) -> void:
	if bird.sprite_frames == null or not bird.sprite_frames.has_animation(name):
		return
	if bird.animation != name:
		bird.play(name)
	elif name in ["quieto", "correr"] and not bird.is_playing():
		bird.play(name)

func _update_bird() -> void:
	var feet_from_pivot := DEFENSE_FEET_FROM_PIVOT if bird.animation == "defensa" else 64.0
	var feet_offset := BIRD_RADIUS - feet_from_pivot * bird.scale.y
	bird.position = Vector2(player_pos.x - cam_x, player_pos.y + feet_offset)

func _draw() -> void:
	draw_texture_rect(MAP_ART, Rect2(-300.0 - cam_x, -35.0, WORLD_END + 300.0, 860.0), false)
	_draw_atmosphere()
	for platform in PLATFORM_DATA:
		var r: Rect2 = platform
		var x := r.position.x - cam_x
		var outer := Rect2(x - 2.0, r.position.y - 2.0, r.size.x + 4.0, r.size.y + 4.0)
		draw_rect(outer, Color("21162d"))
		draw_rect(Rect2(x, r.position.y, r.size.x, r.size.y), Color("493858"))
		draw_rect(Rect2(x, r.position.y, r.size.x, 9.0), Color("b779cb"))
		draw_line(Vector2(x, r.position.y + 1.0), Vector2(x + r.size.x, r.position.y + 1.0), Color("eed28e"), 3.0, true)
		if r.size.y > 30.0:
			var first_brick := int(floor(r.position.x / 72.0)) - 1
			var last_brick := int(ceil(r.end.x / 72.0)) + 1
			for row in range(3):
				var row_y := r.position.y + 10.0 + row * 24.0
				var row_offset := 36.0 if row % 2 == 1 else 0.0
				for brick_column in range(first_brick, last_brick):
					var brick_x := float(brick_column) * 72.0 + row_offset - cam_x
					var brick_color := Color("5b426f") if (brick_column + row) % 2 == 0 else Color("513c67")
					draw_rect(Rect2(brick_x + 1.0, row_y + 1.0, 70.0, 22.0), brick_color)
					draw_rect(Rect2(brick_x + 1.0, row_y + 1.0, 70.0, 22.0), Color("352541"), false, 2.0)
	_draw_nest()
	if mode == "playing" and boss_health > 0:
		_draw_minions()
	if boss_health > 0:
		_draw_boss_effects()
	if diving:
		var center := player_pos - Vector2(cam_x, 0.0)
		for i in range(3):
			var offset := Vector2(float(i - 1) * 12.0, -20.0 - float(i) * 6.0)
			draw_line(center + offset, center + offset - Vector2(0.0, 28.0), Color(1.0, 0.84, 0.44, 0.48), 2.0, true)
	if double_jump_timer > 0.0:
		var center := player_pos - Vector2(cam_x, 0.0)
		var strength := double_jump_timer / 0.30
		var radius := lerpf(34.0, 12.0, strength)
		draw_arc(center, radius, PI * 0.08, PI * 0.92, 24, Color(0.61, 0.94, 1.0, strength * 0.85), 3.0, true)
		draw_arc(center, radius, PI * 1.08, PI * 1.92, 24, Color(1.0, 0.86, 0.49, strength * 0.85), 3.0, true)
		for i in range(3):
			var spark_angle := elapsed * 7.0 + TAU * float(i) / 3.0
			var spark := center + Vector2(cos(spark_angle), sin(spark_angle)) * (radius + 7.0)
			draw_circle(spark, 2.0 + strength, Color("fff1a6"))
	if dive_landing > 0.0:
		var fade := dive_landing / DIVE_LANDING_TIME
		var center := dive_impact - Vector2(cam_x, 0.0)
		draw_ellipse(center, Vector2(lerpf(54.0, 12.0, fade), 5.0), Color(1.0, 0.78, 0.36, fade * 0.65))
	if hit_flash > 0.0:
		var center := player_pos - Vector2(cam_x, 0.0)
		var flash_strength := hit_flash / 0.19
		draw_circle(center, lerpf(48.0, 70.0, 1.0 - flash_strength), Color(1.0, 0.20, 0.26, flash_strength * 0.18))
		draw_arc(center, lerpf(46.0, 68.0, 1.0 - flash_strength), 0.0, TAU, 32, Color(1.0, 0.72, 0.70, flash_strength * 0.9), 4.0, true)
	for particle in impact_particles:
		var particle_pos: Vector2 = Vector2(particle["position"]) - Vector2(cam_x, 0.0)
		var particle_life := float(particle["life"]) / float(particle["max_life"])
		var particle_color: Color = particle["color"]
		particle_color.a *= particle_life
		draw_circle(particle_pos, float(particle["size"]) * lerpf(0.45, 1.0, particle_life), particle_color)
	for shot in shots:
		var pos: Vector2 = Vector2(shot["pos"]) - Vector2(cam_x, 0)
		if shot.get("kind", "boss") == "bat":
			draw_circle(pos, 10, Color("f34de7"))
			draw_circle(pos, 4, Color("ffe6ff"))
		else:
			draw_circle(pos, 12, Color("d64cff"))
			draw_circle(pos, 5, Color("fff1a6"))
	if guard_timer > 0.0:
		var center := player_pos - Vector2(cam_x, 0.0)
		var flash := guard_flash / 0.20
		if flash > 0.0:
			var impact := center + Vector2(float(facing) * 47.0, -4.0)
			for i in range(6):
				var angle := -PI * 0.5 + TAU * float(i) / 6.0
				var ray := Vector2(cos(angle), sin(angle))
				draw_line(impact, impact + ray * (9.0 + flash * 14.0), Color(0.84, 0.97, 1.0, flash), 2.5, true)
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(12, 12, 425, 86), Color(0.12, 0.07, 0.27, 0.82))
	draw_string(font, Vector2(24, 43), "NIVEL 5 / SERPIENTE ALADA", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("ffdc7d"))
	draw_string(font, Vector2(24, 78), "VIDAS: " + str(health) + "    JEFE: " + str(boss_health) + "/4", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color.WHITE)
	if guard_timer > 0.0:
		draw_rect(Rect2(685, 18, 250, 38), Color(0.04, 0.34, 0.58, 0.82))
		draw_string(font, Vector2(685, 44), "ESCUDO ACTIVO", HORIZONTAL_ALIGNMENT_CENTER, 250, 19, Color("d7f8ff"))
	if mode == "winning" and win_elapsed >= NEST_ARRIVAL:
		draw_rect(Rect2(205, 114, 550, 108), Color(0.11, 0.07, 0.25, 0.89))
		draw_string(font, Vector2(205, 157), "DE VUELTA AL NIDO", HORIZONTAL_ALIGNMENT_CENTER, 550, 32, Color("ffe48e"))
		draw_string(font, Vector2(205, 195), "R = VOLVER A JUGAR   ·   ESC = MENÚ", HORIZONTAL_ALIGNMENT_CENTER, 550, 18, Color("ffda8c"))
	elif mode == "playing":
		draw_rect(Rect2(12, 566, 470, 68), Color(0.1, 0.08, 0.22, 0.82))
		draw_string(font, Vector2(24, 592), "A/D: MOVER    W: SALTAR + DOBLE SALTO", HORIZONTAL_ALIGNMENT_LEFT, 446, 16, Color.WHITE)
		draw_string(font, Vector2(24, 619), "ESPACIO: DASH    S: PICADO    Q: DEFENSA", HORIZONTAL_ALIGNMENT_LEFT, 446, 16, Color.WHITE)

func _draw_atmosphere() -> void:
	var torch_positions := [180.0, 1540.0, 2950.0, 4310.0]
	for i in range(torch_positions.size()):
		var screen_x: float = torch_positions[i] - cam_x
		if screen_x < -100.0 or screen_x > WIDTH + 100.0:
			continue
		var pulse := 0.5 + 0.5 * sin(elapsed * 6.0 + float(i) * 1.7)
		var torch := Vector2(screen_x, 307.0)
		draw_circle(torch, 38.0 + pulse * 10.0, Color(1.0, 0.45, 0.12, 0.055 + pulse * 0.035))
		draw_circle(torch, 21.0 + pulse * 4.0, Color(1.0, 0.68, 0.22, 0.07 + pulse * 0.035))
	for i in range(30):
		var world_x := fposmod(float(i) * 173.0 + elapsed * (8.0 + float(i % 4) * 1.7), WORLD_END)
		var drift := sin(elapsed * 1.5 + float(i) * 2.1) * 15.0
		var world_y := 105.0 + float((i * 79) % 405) + drift
		var screen_x := world_x - cam_x
		if screen_x < -12.0 or screen_x > WIDTH + 12.0:
			continue
		var ember_pulse := 0.5 + 0.5 * sin(elapsed * 4.0 + float(i) * 1.3)
		var ember_color := Color("ffb45c") if i % 3 != 0 else Color("ee8de8")
		ember_color.a = 0.24 + ember_pulse * 0.36
		draw_circle(Vector2(screen_x, world_y), 1.2 + ember_pulse * 1.2, ember_color)

func _draw_minions() -> void:
	var frame_index := int(elapsed * 12.0) % MINION_FRAME_COUNT
	for i in range(GUARDIAN_POSITIONS.size()):
		if guardians_alive[i] and absf(player_pos.x - GUARDIAN_POSITIONS[i].x) < 900.0:
			var guardian_position := _guardian_world_position(i)
			var attack_elapsed: float = guardian_attack_elapsed[i]
			var attack_direction: float = guardian_attack_directions[i]
			var draw_position := guardian_position + Vector2(attack_direction * _guardian_lunge_amount(attack_elapsed), 0.0) - Vector2(cam_x, 0.0)
			if attack_elapsed > 0.0:
				var attack_frame := mini(MINION_FRAME_COUNT - 1, int(attack_elapsed * 12.0))
				var attack_tilt := -attack_direction * 0.15 * smoothstep(0.20, 0.58, attack_elapsed)
				_draw_sheet_frame(GUARDIAN_ATTACK_SHEET, draw_position, GUARDIAN_RENDER_SIZE, attack_frame, attack_direction < 0.0, attack_tilt)
				if attack_elapsed < 0.33:
					var warning := 1.0 - attack_elapsed / 0.33
					draw_circle(draw_position, 54.0 + (1.0 - warning) * 15.0, Color(0.75, 0.29, 1.0, warning * 0.20))
					draw_arc(draw_position + Vector2(0.0, 76.0), 56.0 + attack_elapsed * 45.0, PI, TAU, 28, Color(0.95, 0.72, 1.0, warning * 0.9), 4.0, true)
			else:
				var looking_left := player_pos.x < guardian_position.x
				var idle_phase := elapsed * 2.8 + float(i) * 1.4
				var idle_tilt := sin(idle_phase) * 0.055 + (-0.035 if looking_left else 0.035)
				draw_position.y += sin(elapsed * 3.6 + float(i) * 2.3) * 5.0
				_draw_sheet_frame(GUARDIAN_SHEET, draw_position, GUARDIAN_RENDER_SIZE, frame_index, looking_left, idle_tilt)
	for i in range(BAT_BASE_POSITIONS.size()):
		if bats_alive[i] and absf(player_pos.x - BAT_BASE_POSITIONS[i].x) < 900.0:
			var bat_world_pos := _bat_world_position(i)
			var screen_pos := bat_world_pos - Vector2(cam_x, 0.0)
			var bat_facing_left := player_pos.x < bat_world_pos.x
			var bank := sin(elapsed * 2.3 + float(i) * PI) * 0.10
			_draw_sheet_frame(BAT_SHEET, screen_pos, BAT_RENDER_SIZE, frame_index, bat_facing_left, bank)
			if bat_fire_timers[i] < 0.4:
				draw_circle(screen_pos, 39.0, Color(1.0, 0.38, 0.94, 0.24))

func _draw_sheet_frame(sheet: Texture2D, center: Vector2, display_size: float, frame_index: int, flip_h: bool = false, rotation: float = 0.0) -> void:
	var sheet_size := sheet.get_size()
	var cell_size := Vector2(float(sheet_size.x) / 4.0, float(sheet_size.y) / 3.0)
	var column := frame_index % 4
	var row := floori(float(frame_index) / 4.0)
	var source := Rect2(Vector2(float(column) * cell_size.x, float(row) * cell_size.y), cell_size)
	var destination := Rect2(-Vector2.ONE * display_size * 0.5, Vector2.ONE * display_size)
	draw_set_transform(center, rotation, Vector2(-1.0 if flip_h else 1.0, 1.0))
	draw_texture_rect_region(sheet, destination, source)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_nest() -> void:
	if mode != "winning" or win_elapsed < 0.58:
		return
	var nest := NEST - Vector2(cam_x, 0.0)
	draw_circle(nest + Vector2(0, -48), 73.0, Color(1.0, 0.80, 0.43, 0.16))
	draw_ellipse(nest - Vector2(0, 9), Vector2(64, 15), Color("624035"))
	draw_ellipse(nest - Vector2(0, 17), Vector2(61, 12), Color("ac7243"))
	var hen := nest + Vector2(21, -39 + sin(elapsed * 4.0) * 2.5)
	draw_ellipse(hen, Vector2(29, 22), Color("ffefd6"))
	draw_ellipse(hen + Vector2(8, 3), Vector2(16, 11), Color("ddb591"))
	var head := hen + Vector2(-17, -19)
	draw_circle(head, 13.0, Color("ffefd6"))
	for i in range(3):
		draw_circle(head + Vector2(i * 5 - 5, -13 - (i % 2) * 3), 4.5, Color("d85461"))
	draw_colored_polygon(PackedVector2Array([head + Vector2(-11, -1), head + Vector2(-23, 4), head + Vector2(-11, 7)]), Color("e7a54c"))
	draw_circle(head + Vector2(-5, -2), 2.0, Color("36263a"))
	for i in range(7):
		var straw := nest + Vector2(-49 + i * 14, -7)
		draw_line(straw, straw + Vector2(16, -6 + (i % 3) * 3), Color("e8b96a"), 2.0, true)
	if win_elapsed >= NEST_ARRIVAL:
		var heart := hen + Vector2(-31.0, -41.0 + sin(elapsed * 3.0) * 5.0)
		draw_circle(heart + Vector2(-5, 0), 6.0, Color("f7899e"))
		draw_circle(heart + Vector2(5, 0), 6.0, Color("f7899e"))
		draw_colored_polygon(PackedVector2Array([heart + Vector2(-10, 2), heart + Vector2(10, 2), heart + Vector2(0, 13)]), Color("f7899e"))

func _draw_boss_effects() -> void:
	if boss_teleport_windup > 0.0:
		var teleport_progress := 1.0 - boss_teleport_windup / 0.45
		var origin := boss_position - Vector2(cam_x, 42.0)
		var radius := lerpf(118.0, 188.0, teleport_progress)
		draw_circle(origin, radius * 0.72, Color(0.68, 0.22, 1.0, 0.20))
		draw_arc(origin, radius, 0.0, TAU, 48, Color(0.91, 0.63, 1.0, 0.95), 7.0, true)
		var destination: Vector2 = BOSS_TELEPORT_POINTS[(boss_teleport_index + 1) % BOSS_TELEPORT_POINTS.size()] - Vector2(cam_x, 42.0)
		draw_circle(destination, 54.0, Color(0.68, 0.22, 1.0, 0.16))
		draw_arc(destination, 62.0, 0.0, TAU, 32, Color(0.91, 0.63, 1.0, 0.78), 4.0, true)
	if bite_timer > 0.0:
		var origin := boss_position + Vector2(-cam_x + bite_direction * 55.0, -36.0)
		var angle := 0.0 if bite_direction > 0.0 else PI
		if bite_timer > BITE_RECOVERY:
			var charge := 1.0 - (bite_timer - BITE_RECOVERY) / BITE_WINDUP
			draw_arc(origin, 24.0 + 16.0 * charge, angle - 0.9, angle + 0.9, 22, Color(1.0, 0.52, 0.36, 0.45 + charge * 0.55), 4.0, true)
		else:
			draw_arc(origin, 47.0, angle - 0.85, angle + 0.85, 22, Color(1.0, 0.86, 0.63, bite_timer / BITE_RECOVERY), 8.0, true)
	if tail_windup != -1.0:
		var ground_mark := Rect2(boss_position.x - TAIL_REACH - cam_x, GROUND_Y - 8.0, TAIL_REACH - TAIL_NEAR, 6.0)
		if tail_windup > 0.0:
			var charge := 1.0 - tail_windup / TAIL_CHARGE
			draw_rect(ground_mark, Color(0.47, 0.13, 0.64, 0.60))
			ground_mark.size.x *= charge
			draw_rect(ground_mark, Color("edafff"))
		else:
			var impact := clampf(-tail_windup / TAIL_RECOVERY, 0.0, 1.0)
			var origin := boss_position + Vector2(-72.0 - cam_x, 38.0)
			draw_arc(origin, lerpf(125.0, 183.0, impact), PI * 0.88, PI * 1.20, 32, Color(0.96, 0.72, 1.0, 1.0 - impact), 8.0 * (1.0 - impact) + 1.0, true)
	var mouth := boss_position + BOSS_MOUTH_OFFSET - Vector2(cam_x, 0.0)
	if energy_release > 0.0:
		var burst := 1.0 - energy_release / ENERGY_RECOVERY
		draw_arc(mouth, lerpf(10.0, 40.0, burst), 0, TAU, 32, Color(0.93, 0.64, 1.0, 1.0 - burst), 3.0, true)
	elif player_pos.x >= BOSS_FIGHT_START_X and boss_attack_timer <= ENERGY_CHARGE:
		var charge := 1.0 - boss_attack_timer / ENERGY_CHARGE
		draw_circle(mouth, lerpf(6.0, 22.0, charge), Color(0.66, 0.24, 0.99, 0.55))
		draw_circle(mouth, lerpf(2.0, 10.0, charge), Color("f4cbff"))

func draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(49):
		var angle := TAU * float(i) / 48.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
