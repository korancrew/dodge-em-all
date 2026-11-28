extends Node
# Perekam video demo (~85 detik). Menjalankan main.tscn dengan "autopilot" yang terutama
# menghindar dan hanya sesekali menembak, lalu menampilkan subtitle. Kode game tidak diubah.
#
# Alur: Wave 1 (sepi, lambat) -> Wave 4 (slime, tertabrak, item hati) -> Wave 10 (cepat, padat,
# semua jenis musuh) -> nyawa habis -> kuis hidup-lagi dijawab benar -> mati lagi -> game over.
#
# Rekam dengan Movie Maker bawaan Godot, contoh:
#   Godot_v4.7.2-stable_win64_console.exe --path . --fixed-fps 30 \
#       --write-movie release/demo.avi res://tools/demo/demo.tscn
# Subtitle ditanam di video dan juga ditulis ke release/demo.srt (atur dengan `++ --srt=<path>`).
# Ubah ke MP4 dengan tools/demo/avi_to_mp4.ps1 (tanpa ffmpeg).
# File simpanan (user://save.cfg) di-backup di awal dan dipulihkan di akhir.

const MAIN_SCENE = preload("res://main.tscn")
const FONT = preload("res://fonts/Xolonium-Regular.ttf")
const SAVE_PATH = "user://save.cfg"

# Autopilot
const DANGER_RADIUS = 150.0          # musuh lebih dekat dari ini dihindari
const LOOKAHEAD = 0.35               # prediksi posisi musuh (detik ke depan)
const SHOOT_RANGE = 230.0
const SHOT_GAP_MIN = 3.0             # jeda antar tembakan otomatis (detik), sengaja jarang
const SHOT_GAP_MAX = 5.0
const BOTTOM_MARGIN = 130.0          # area bawah dipakai subtitle, pemain dijauhkan dari sana
const BULLET_SPEED = 700.0

var main: Node
var hud: Node
var player: Node2D
var waves: Node
var quiz: Node

var autopilot = false
var allow_death = false   # false = saat nyawa tinggal 1 tabrakan dimatikan (pengaman demo)
var seek_lives = -1       # >= 0: sengaja menabrak musuh sampai nyawa turun ke angka ini
var auto_shoot = true
var _shot_timer = 2.0
var _hold_still = 0.0     # > 0: autopilot diam dulu (kecuali ada musuh dekat)
var _save_backup = null   # isi save.cfg sebelum demo (null = file belum ada)

var _sub_panel: PanelContainer
var _sub_label: Label
var _taps: Array = []     # efek ketukan [{pos, age}] yang digambar di overlay
var _tap_layer: Node2D

var _clock = 0.0
var _srt: Array = []      # [mulai, selesai, teks]
var _sub_start = -1.0
var _sub_text = ""


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	_backup_save()
	# Layar judul demo memakai tombol Start biasa, bukan "Lanjutkan" dari simpanan.
	SaveManager.clear_progress()

	main = MAIN_SCENE.instantiate()
	add_child(main)
	hud = main.get_node("HUD")
	player = main.get_node("Player")
	waves = main.get_node("WaveManager")
	quiz = hud.quiz_panel

	_build_overlay()
	_run_script()


func _process(delta):
	_clock += delta
	_update_taps(delta)

	# Kalau jendela kehilangan fokus, HUD otomatis mem-pause game; untuk demo dilanjutkan lagi.
	if hud.get_node("PausePanel").visible:
		hud.resume_game()

	# Pengaman demo: jangan sampai game over sebelum waktunya.
	player.monitoring = allow_death or player.lives > 1

	if not autopilot or get_tree().paused or not player.visible:
		_release_moves()
		return
	_drive(delta)


# ---------------- Naskah demo ----------------

func _run_script():
	await _wait(0.4)
	_say("Dodge 'em All\nHindari musuh, bertahan sampai Wave 10", true)
	await _wait(3.6)
	_say("Tekan Start untuk mulai", true)
	await _wait(1.2)
	hud._on_StartButton_pressed()
	_say("")
	autopilot = true
	await _wait(3.6)

	# --- Wave 1: sepi dan lambat ---
	_say("Wave 1: musuh masih sedikit dan lambat")
	await _wait(4.0)
	_say("Geser jari untuk menghindar.\nKarakter ikut sejauh jari digeser")
	await _wait(4.5)
	_say("Sesekali tembak: saat diam,\ndouble tap ke arah musuh")
	_shoot_now()
	await _wait(4.0)
	_say("Skor +1 per detik bertahan\ndan +1 per musuh tertembak")
	await _wait(3.5)

	await _skip_wave(4, "Wave selesai: bonus skor 10 × nomor wave", 2.4,
			"Akhir wave: lanjut, simpan & keluar,\natau keluar", 3.0)

	# --- Wave 4: slime, tertabrak, item hati ---
	_say("(Demo dilompati ke Wave 4)")
	await _wait(2.6)
	_say("Tiap wave punya musuh baru.\nWave 4: Slime hijau")
	await _wait(2.0)
	var slime = _spawn_splitter()
	await _wait(0.9)
	if is_instance_valid(slime) and not slime.is_dead and slime.can_split:
		_shoot_at(slime)
	_say("Slime yang tertembak\nlangsung pecah jadi 2 slime kecil")
	await _wait(3.6)
	_say("3 nyawa di kiri atas. Tertabrak =\nnyawa berkurang, lalu kebal sebentar")
	get_tree().call_group(&"life_pickup", &"queue_free")
	seek_lives = player.max_lives - 1
	await _until(func(): return player.lives < player.max_lives, 6.0)
	seek_lives = -1
	await _wait(2.5)
	# Item hati biasanya muncul acak tiap 10-20 detik saat nyawa belum penuh; di demo dipercepat.
	auto_shoot = false
	main.life_timer.start(0.05)
	await _until(func(): return not get_tree().get_nodes_in_group(&"life_pickup").is_empty(), 1.0)
	_say("Ambil item hati untuk\nmenambah nyawa (maks. 3)")
	_hold_still = 1.0  # beri waktu penonton melihat itemnya dulu
	await _until(func(): return player.lives >= player.max_lives, 6.0)
	auto_shoot = true
	await _wait(2.0)

	await _skip_wave(10, "", 2.2, "", 1.4)

	# --- Wave 10: cepat, padat, semua jenis musuh ---
	_say("(Demo dilompati ke Wave 10)")
	await _wait(2.6)
	_say("Makin tinggi wave: musuh makin cepat\ndan makin banyak di layar")
	await _wait(5.0)
	_say("5 jenis musuh: Lalat, Ikan, Kelelawar\n(mengejar), Lebah (melesat), Slime")
	await _wait(5.5)
	_say("Lengah sedikit, nyawa cepat habis...")
	allow_death = true
	auto_shoot = false
	seek_lives = 0
	await _until(func(): return quiz.visible, 12.0)
	seek_lives = -1
	_say("Nyawa habis? Jawab kuis untuk hidup lagi\n(1x per wave, batas waktu 30 detik)")
	await _wait(4.0)
	await _answer_quiz()
	_say("")  # subtitle disembunyikan supaya hasil dan tombol "Lanjut Main!" terlihat
	await _wait(2.6)
	var action_button = quiz._action_button
	_tap_on(action_button, 0.0)
	await _wait(0.25)
	_press_key(KEY_ENTER)  # "Lanjut Main!"
	await _until(func(): return not get_tree().paused, 2.0)
	_say("Jawaban benar: hidup lagi dengan\n1 nyawa dan kebal 3 detik")
	auto_shoot = true
	await _wait(5.0)

	# --- Mati lagi di wave yang sama: game over ---
	_say("Kesempatan kuis sudah dipakai di wave ini.\nTertabrak lagi = game over")
	auto_shoot = false
	await _wait(2.5)
	seek_lives = 0
	await _until(func(): return not player.visible, 8.0)
	seek_lives = -1
	autopilot = false
	await _until(func(): return not hud.playing, 4.0)
	_say("")
	await _wait(2.4)

	_say("Dodge 'em All\nSelesaikan 10 wave untuk menang!", true)
	await _wait(3.5)
	_say("")
	_finish()


# Menyelesaikan wave sekarang (seperti tombol debug F2), menampilkan layar akhir wave,
# lalu lanjut ke `next_wave` (bukan wave berikutnya, supaya demo tidak terlalu panjang).
func _skip_wave(next_wave, clear_text, clear_time, panel_text, panel_time):
	_press_key(KEY_F2)
	_say(clear_text)
	await _wait(clear_time)
	await _until(func(): return hud.get_node("WaveEndPanel").visible, 3.0)
	_say(panel_text)
	_tap_on(hud.get_node("WaveEndPanel/Menu/NextWaveButton"), panel_time - 0.5)
	await _wait(panel_time)
	waves.wave = next_wave - 1
	hud._on_NextWaveButton_pressed()


# Memilih jawaban benar lewat pintasan keyboard 1-4 (sama seperti mengetuk tombolnya).
func _answer_quiz():
	var idx = 0
	for i in quiz._option_buttons.size():
		if quiz._option_buttons[i].get_meta("is_correct", false):
			idx = i
	_tap_on(quiz._option_buttons[idx], 0.0)
	await _wait(0.25)
	_press_key(KEY_1 + idx)


func _wait(seconds):
	return get_tree().create_timer(seconds, true, false, true).timeout


# Menunggu sampai `cond` benar atau `timeout` detik lewat.
func _until(cond: Callable, timeout: float):
	var t = 0.0
	while not cond.call() and t < timeout:
		await get_tree().process_frame
		t += get_process_delta_time()


func _press_key(keycode):
	var ev = InputEventKey.new()
	ev.keycode = keycode
	ev.pressed = true
	Input.parse_input_event(ev)
	var up = ev.duplicate()
	up.pressed = false
	Input.parse_input_event(up)


func _finish():
	_write_srt()
	_restore_save()
	get_tree().quit()


# ---------------- Autopilot ----------------

func _drive(delta):
	var area = get_viewport().get_visible_rect()
	var pos = player.position

	# Sengaja menabrak musuh terdekat (di luar masa kebal) untuk memperlihatkan nyawa berkurang.
	if seek_lives >= 0 and player.lives > seek_lives and not player.is_invulnerable():
		var target = _nearest_mob(INF)
		_set_moves(target.position - pos if target else area.get_center() - pos)
		return

	var push = Vector2.ZERO
	var threat = false
	for mob in get_tree().get_nodes_in_group(&"mobs"):
		if mob.is_dead:
			continue
		var future = mob.position + mob.linear_velocity * LOOKAHEAD
		for p in [mob.position, future]:
			var away = pos - p
			var d = away.length()
			if d < DANGER_RADIUS:
				threat = true
				push += away.normalized() * pow((DANGER_RADIUS - d) / DANGER_RADIUS, 2) * 3.0

	_hold_still -= delta
	var pickups = get_tree().get_nodes_in_group(&"life_pickup")
	if not pickups.is_empty() and player.lives < player.max_lives and _hold_still <= 0:
		push += (pickups[0].position - pos).normalized() * 1.2

	# Jauhi tepi layar dan area subtitle; kembali ke tengah bila tidak ada ancaman.
	var margin = 70.0
	if pos.x < area.position.x + margin: push.x += 1.5
	if pos.x > area.end.x - margin: push.x -= 1.5
	if pos.y < area.position.y + 120: push.y += 1.5
	if pos.y > area.end.y - BOTTOM_MARGIN: push.y -= 1.5
	var home = Vector2(area.get_center().x, area.position.y + area.size.y * 0.55)
	if not threat and pos.distance_to(home) > 60:
		push += (home - pos).normalized() * 0.35

	var moving = push.length() > 0.3
	_set_moves(push if moving else Vector2.ZERO)

	# Menembak hanya sesekali, saat diam dan ada musuh cukup dekat.
	_shot_timer -= delta
	if auto_shoot and not moving and _shot_timer <= 0:
		var mob = _nearest_mob(SHOOT_RANGE)
		if mob:
			_shoot_at(mob)


func _shoot_now():
	var mob = _nearest_mob(INF)
	if mob:
		_shoot_at(mob)


func _nearest_mob(max_dist: float):
	var best = null
	var best_d = max_dist
	var area = get_viewport().get_visible_rect()
	for mob in get_tree().get_nodes_in_group(&"mobs"):
		if mob.is_dead or not area.has_point(mob.position):
			continue
		var d = mob.position.distance_to(player.position)
		if d < best_d:
			best_d = d
			best = mob
	return best


# Tembakan lewat fungsi Player yang sama dengan double tap, plus efek ketukan di titik bidik.
func _shoot_at(mob):
	var d = mob.position.distance_to(player.position)
	var target = mob.position + mob.linear_velocity * (d / BULLET_SPEED)
	_shot_timer = randf_range(SHOT_GAP_MIN, SHOT_GAP_MAX)
	_release_moves()
	player._is_moving = false
	player._fire_cooldown = 0.0
	player._try_shoot(target - player.position)
	_add_tap(target, 2)


# Slime besar masuk dari atas menuju pemain, untuk memperlihatkan efek pecah saat ditembak.
func _spawn_splitter():
	var area = get_viewport().get_visible_rect()
	var slime = waves.ENEMY_SCENES["splitter"].instantiate()
	slime.position = Vector2(clampf(player.position.x + 60, area.position.x + 60, area.end.x - 60), area.position.y + 90)
	slime.linear_velocity = (player.position - slime.position).normalized() * 260.0
	main.add_child(slime)
	return slime


func _set_moves(dir: Vector2):
	var t = 0.35 * dir.length()
	_set_action(&"move_right", dir.x > t)
	_set_action(&"move_left", dir.x < -t)
	_set_action(&"move_down", dir.y > t)
	_set_action(&"move_up", dir.y < -t)


func _set_action(action, on):
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _release_moves():
	for a in [&"move_right", &"move_left", &"move_down", &"move_up"]:
		Input.action_release(a)


# ---------------- Overlay: subtitle + efek ketukan ----------------

func _build_overlay():
	var layer = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)

	_tap_layer = Node2D.new()
	_tap_layer.draw.connect(_draw_taps)
	layer.add_child(_tap_layer)

	_sub_panel = PanelContainer.new()
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.62)
	style.set_corner_radius_all(10)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	_sub_panel.add_theme_stylebox_override(&"panel", style)
	layer.add_child(_sub_panel)

	_sub_label = Label.new()
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_label.add_theme_font_override(&"font", FONT)
	_sub_label.add_theme_font_size_override(&"font_size", 18)
	_sub_label.add_theme_color_override(&"font_color", Color.WHITE)
	_sub_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_sub_label.add_theme_constant_override(&"outline_size", 4)
	_sub_panel.add_child(_sub_label)
	_sub_panel.hide()


# `top` = subtitle di bagian atas layar (layar judul, supaya tidak menutupi tombol).
func _say(text: String, top = false):
	if _sub_start >= 0 and _sub_text != "":
		_srt.append([_sub_start, _clock, _sub_text])
	_sub_text = text
	_sub_start = _clock
	_sub_label.text = text
	_sub_panel.visible = text != ""
	_sub_panel.reset_size()
	if top:
		_sub_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 110)
	else:
		_sub_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 22)


# Efek ketukan di tengah tombol, `delay` detik dari sekarang.
func _tap_on(control: Control, delay: float):
	if delay > 0:
		await _wait(delay)
	_add_tap(control.get_global_rect().get_center(), 1)


func _add_tap(pos: Vector2, count: int):
	_taps.append({"pos": pos, "age": 0.0, "count": count})


func _update_taps(delta):
	for t in _taps:
		t.age += delta
	_taps = _taps.filter(func(t): return t.age < 0.5)
	_tap_layer.queue_redraw()


# Lingkaran yang membesar di titik ketukan (dua lingkaran = double tap).
func _draw_taps():
	for t in _taps:
		for i in t.count:
			var k = (t.age - i * 0.12) / 0.38
			if k < 0 or k > 1:
				continue
			_tap_layer.draw_arc(t.pos, 10 + 26 * k, 0, TAU, 32, Color(1, 1, 1, 0.85 * (1 - k)), 2.5)


# ---------------- File pendukung ----------------

func _write_srt():
	var path = ProjectSettings.globalize_path("res://release/demo.srt")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--srt="):
			path = arg.trim_prefix("--srt=")
	var f = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Tidak bisa menulis subtitle ke " + path)
		return
	for i in _srt.size():
		var s = _srt[i]
		f.store_line(str(i + 1))
		f.store_line("%s --> %s" % [_srt_time(s[0]), _srt_time(s[1])])
		f.store_line(s[2])
		f.store_line("")
	print("Subtitle: ", path)


func _srt_time(t: float) -> String:
	var ms = int(round(t * 1000.0))
	return "%02d:%02d:%02d,%03d" % [ms / 3600000, (ms / 60000) % 60, (ms / 1000) % 60, ms % 1000]


func _backup_save():
	if FileAccess.file_exists(SAVE_PATH):
		_save_backup = FileAccess.get_file_as_bytes(SAVE_PATH)


func _restore_save():
	if _save_backup == null:
		if FileAccess.file_exists(SAVE_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	else:
		var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		f.store_buffer(_save_backup)
