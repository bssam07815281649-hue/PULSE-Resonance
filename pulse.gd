extends Node2D

var state = "intro"
var clock = 0.0
var fall = -1.0
var fall_y = 0.0
var impact = -1.0
var angle = 0.0
var target = 2.0
var hits = 0
var lives = 3
var score = 0
var world = 0
var shape = 0
var direction = 1.0
var flash = 0.0
var pulse_age = 2.0
var pulse_pos = Vector2.ZERO
var colors = [Color("#9ce6ff"), Color("#a4e9b2"), Color("#ffb68b"), Color("#e9a6dc"), Color("#b4a4ff")]
var names = ["ENERGY", "GRAVITY", "CHAOS", "TIME", "VOID"]
var rng = RandomNumberGenerator.new()
var player = AudioStreamPlayer.new()
var bell: AudioStreamWAV

func _ready():
	rng.randomize()
	add_child(player)
	bell = AudioStreamWAV.new()
	bell.format = AudioStreamWAV.FORMAT_16_BITS
	bell.mix_rate = 22050
	var data = PackedByteArray()
	data.resize(22050 * 2 * 2)
	for i in range(44100):
		var t = float(i) / 22050.0
		var v = (sin(TAU * 185.0 * t) + 0.4 * sin(TAU * 371.85 * t) + 0.18 * sin(TAU * 736.3 * t)) * exp(-t * 3.5) * minf(t * 150.0, 1.0) * 0.35
		data.encode_s16(i * 2, int(v * 32767.0))
	bell.data = data
	player.stream = bell

func sound(pitch: float):
	player.pitch_scale = pitch
	player.play()

func screen_size() -> Vector2:
	return get_viewport_rect().size

func bounce() -> float:
	return screen_size().y * 0.73 - 150.0 - absf(sin(clock * 2.4)) * 180.0

func _process(delta):
	clock += delta
	flash = maxf(0.0, flash - delta)
	pulse_age += delta
	if state == "intro" and fall >= 0.0 and impact < 0.0 and clock - fall >= 0.52:
		impact = clock
		sound(1.0)
	if state == "intro" and impact >= 0.0 and clock - impact > 0.8:
		state = "menu"
	if state == "game":
		angle = fposmod(angle + direction * delta * minf(3.5, 0.95 + hits * 0.045 + world * 0.13), TAU)
	queue_redraw()

func start_game(w: int):
	world = w
	state = "game"
	hits = 0
	lives = 3
	score = 0
	shape = 0
	direction = 1.0
	angle = 0.0
	target = 2.0
	flash = 0.0

func path_point(a: float) -> Vector2:
	var s = screen_size()
	var r = minf(s.x * 0.42, s.y * 0.31)
	var p = Vector2(cos(a), sin(a))
	if shape == 1:
		p /= maxf(absf(p.x), absf(p.y))
		p *= 0.88
	elif shape == 2:
		var sector = fposmod(a + PI / 2.0, TAU / 3.0) / (TAU / 3.0)
		var k = floorf(fposmod(a + PI / 2.0, TAU) / (TAU / 3.0))
		p = Vector2.from_angle(k * TAU / 3.0 - PI / 2.0).lerp(Vector2.from_angle((k + 1.0) * TAU / 3.0 - PI / 2.0), sector)
	elif shape == 3:
		p.y *= 0.72
	return s * 0.5 + p * r

func label_at(value: String, y: float, font_size: int, color: Color):
	var font = ThemeDB.fallback_font
	var w = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, Vector2((screen_size().x - w) * 0.5, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func menu_rect(i: int) -> Rect2:
	var s = screen_size()
	return Rect2(s.x * 0.12, s.y * 0.43 + i * s.y * 0.12, s.x * 0.76, s.y * 0.09)

func panel(rect: Rect2, title: String, color: Color):
	var p = rect.position
	var z = rect.size
	var points = PackedVector2Array([p + Vector2(20, 0), p + Vector2(z.x - 20, 0), p + Vector2(z.x, 20), p + z - Vector2(20, 0), p + Vector2(0, z.y - 20), p + Vector2(0, 20)])
	draw_colored_polygon(points, Color("#101c29"))
	points.append(points[0])
	draw_polyline(points, color.darkened(0.45), 1.5, true)
	label_at(title, p.y + z.y * 0.64, 30, color)

func _draw():
	var s = screen_size()
	var c = colors[world]
	draw_rect(Rect2(Vector2.ZERO, s), Color("#020407"))
	if state == "intro" or state == "menu":
		var ground = Vector2(s.x * 0.5, s.y * 0.73)
		if impact < 0.0:
			var y = bounce()
			if fall >= 0.0:
				var u = clampf((clock - fall) / 0.52, 0.0, 1.0)
				y = lerpf(fall_y, ground.y, u * u)
			draw_circle(Vector2(ground.x, y), 9, Color.WHITE)
		else:
			var e = clock - impact
			for i in range(8):
				var a = e - i * 0.15
				if a >= 0.0 and a < 3.0:
					var radius = 8.0 + a * s.x * 0.38
					var pts = PackedVector2Array()
					for j in range(97):
						var t = float(j) / 96.0 * TAU
						pts.append(ground + Vector2(cos(t) * radius, sin(t) * radius * 0.28))
					draw_polyline(pts, Color(0.65, 0.9, 1.0, (1.0 - a / 3.0) * 0.8), 1.5, true)
		if state == "menu":
			label_at("P U L S E", s.y * 0.29, 62, Color.WHITE)
			label_at("R E S O N A N C E", s.y * 0.33, 20, c)
			panel(menu_rect(0), "WORLDS", c)
			panel(menu_rect(1), "ENDLESS", c)
	elif state == "worlds":
		label_at("WORLDS", s.y * 0.12, 42, Color.WHITE)
		for i in range(5):
			panel(Rect2(s.x * 0.12, s.y * (0.19 + i * 0.125), s.x * 0.76, s.y * 0.09), names[i], colors[i])
		label_at("BACK", s.y * 0.93, 24, Color.WHITE)
	elif state == "game":
		label_at(str(score), s.y * 0.1, 52, Color.WHITE)
		label_at("LIVES " + str(lives) + "   HITS " + str(hits), s.y * 0.15, 24, c)
		var pts = PackedVector2Array()
		for i in range(361):
			pts.append(path_point(float(i) / 360.0 * TAU))
		draw_polyline(pts, Color("#7891a6"), 2.0, true)
		pts.clear()
		var width = maxf(0.12, 0.32 - hits * 0.003)
		for i in range(41):
			pts.append(path_point(target - width + float(i) / 40.0 * width * 2.0))
		draw_polyline(pts, c, 5.0, true)
		var p = path_point(angle)
		for i in range(5, 0, -1):
			draw_circle(p, 9.0 + i * 3.0, Color(c, 0.025))
		draw_circle(p, 9, c)
		draw_circle(p, 5, Color.WHITE)
		if pulse_age < 0.7:
			draw_arc(pulse_pos, 8.0 + pulse_age * 120.0, 0, TAU, 64, Color(c, 1.0 - pulse_age / 0.7), 1.5, true)
		if flash > 0.0:
			draw_rect(Rect2(Vector2(2, 2), s - Vector2(4, 4)), Color(1, 0.2, 0.3, flash), false, 3)
		label_at("TAP ON THE TARGET", s.y * 0.89, 23, c)
		label_at("BACK", s.y * 0.97, 20, Color.WHITE)
	elif state == "result":
		label_at("ROUND OVER", s.y * 0.3, 42, c)
		label_at(str(score), s.y * 0.39, 60, Color.WHITE)
		panel(menu_rect(0), "RETRY", c)
		panel(menu_rect(1), "HOME", c)

func _input(event):
	var pressed = false
	var pos = Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		pressed = true
		pos = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not OS.has_feature("android"):
		pressed = true
		pos = event.position
	if not pressed:
		return
	var s = screen_size()
	match state:
		"intro":
			if fall < 0.0:
				fall_y = bounce()
				fall = clock
		"menu":
			if menu_rect(0).has_point(pos):
				state = "worlds"
			elif menu_rect(1).has_point(pos):
				start_game(0)
		"worlds":
			for i in range(5):
				if Rect2(s.x * 0.12, s.y * (0.19 + i * 0.125), s.x * 0.76, s.y * 0.09).has_point(pos):
					start_game(i)
					return
			if pos.y > s.y * 0.88:
				state = "menu"
		"game":
			if pos.y > s.y * 0.94:
				state = "menu"
				return
			if pos.y < s.y * 0.2 or pos.y > s.y * 0.85:
				return
			var d = absf(wrapf(angle - target, -PI, PI))
			if d <= maxf(0.12, 0.32 - hits * 0.003):
				hits += 1
				score += 15 if d < 0.08 else 10
				pulse_pos = path_point(angle)
				pulse_age = 0.0
				sound(1.5 + float(hits % 8) * 0.1)
				if hits % 10 == 0:
					shape = (shape + 1) % 4
				target = fposmod(angle + direction * rng.randf_range(1.5, 3.6), TAU)
			else:
				lives -= 1
				flash = 0.35
				sound(0.5)
				if lives <= 0:
					state = "result"
		"result":
			if menu_rect(0).has_point(pos):
				start_game(world)
			elif menu_rect(1).has_point(pos):
				state = "menu"
