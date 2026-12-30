extends Control
## CALL-IT! Booth Edition
## Splash -> Title/attract (1P or 2P VERSUS, big QR) -> 3-2-1 -> 60s of calls -> results + Hall of Records.
## The Call-It Crew: The Caller hosts, The Hype Man reacts, The Archivist stamps CALLED IT / ALL TALK.

const ROUND_SECONDS := 60.0
const CALL_SECONDS := 5.0
const VS_CALL_SECONDS := 6.0
const REVEAL_SECONDS := 1.6
const STEAL_BONUS := 50
const SAVE_PATH := "user://leaderboard.json"
const SETTINGS_PATH := "user://settings.json"
const INITIALS_TIMEOUT := 12.0
const INITIALS_ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const SITE := "callitgames.com"
const IP_BLOCK := "Trademark and Copyright 2026. Hoopla Hoorah. All Rights Reserved. CALL-IT, The Call-It Crew, The Caller, The Hype Man and The Archivist are trademarks of Hoopla Hoorah, LLC.\nHoopla Hoorah is an AIPEX Industries company."
const CYAN := Color("4fc3f7")
const GOLD := Color("ffd54f")
const ORACLE_SCORE := 500   # solo score that earns THE ORACLE card (a new record always does)
const GREEN := Color("43e07a")
const RED := Color("ff4d5e")
const BLUE := Color("2f8cff")

# [prompt, option A, option B, chance A happens]. Long shots pay more (100 * 0.5 / chance).
const CALLS := [
	["Who takes first blood?", "BLUE", "RED", 0.5],
	["Does the clutch player win the 1v2?", "CLUTCH", "CHOKE", 0.3],
	["Next objective goes to...", "BLUE", "RED", 0.55],
	["Will the round go to overtime?", "YES", "NO", 0.2],
	["Sniper hits the opening shot?", "HIT", "MISS", 0.6],
	["Who wins the next team fight?", "BLUE", "RED", 0.5],
	["Does the push break through?", "BREAK", "HOLD", 0.4],
	["Ace this round?", "ACE", "NO ACE", 0.1],
	["Comeback from 3 rounds down?", "COMEBACK", "CLOSE OUT", 0.25],
	["Pistol round goes to...", "BLUE", "RED", 0.5],
]
# Placeholder Crew lines (text now; voiced later).
const CALLER_LINES := ["Sign it before it happens.", "Call it. Lock it.", "No credit after the fact.", "Here it comes..."]
const HYPE_LINES := ["CALLED IT!", "SOMEBODY SIGN THIS!", "ARE YOU SEEING THIS?!", "ORACLE ENERGY!"]
const HYPE_LONGSHOT := ["LONG SHOT! GET THIS ON CAMERA!", "NOBODY SAW THAT COMING! EXCEPT YOU!"]
const ARCHIVIST_RIGHT := ["Filed.", "Permanent record.", "Stamped and dated."]   # = arch_right_01..03
const ARCHIVIST_WRONG := ["Noted.", "Filed under 'nope.'", "The record does not lie."]   # = arch_wrong_01..03

enum State { SPLASH, TITLE, COUNTDOWN, CALLING, REVEAL, RESULTS, BUMPER }
var state := State.SPLASH
var players := 1
var time_left := ROUND_SECONDS
var call_left := CALL_SECONDS
var current: Array = []
var answer := 0
var shake := 0.0
var sfx := {}
var idle := 0.0
var round_no := 0
var demo := false
var _round_generation := 0
const DECK_PATH := "res://data_local/calls_deck.json"
const DECK_MODES := ["MIXED", "VALORANT", "LEAGUE"]
var deck: Array = []
var deck_mode := 0
var used := {}
var recent_prompts: Array = []
var results_ready := false
var card_data := {}
var btn_deck: Button

# Per-player state: index 0 = P1 (blue), 1 = P2 (red).
var score := [0, 0]
var shown := [0.0, 0.0]
var streak := [0, 0]
var best := [0, 0]
var pick := [-1, -1]

var bg_mat: ShaderMaterial
var splash_layer: Control
var title_layer: Control
var game_layer: Control
var results_layer: Control
var reveal_lbl: Label
var confetti: CPUParticles2D
var demo_banner: Label
var demo_banner_tween: Tween
var how_to_play_panel: Panel
var how_to_play_controls: Label
var how_to_play_tween: Tween
var how_to_play_active := false
var how_to_play_dismissing := false
var how_to_play_generation := -1
var sound_button: Button
var sound_muted := false

# Title
var title_logo: Control
var board_lbl: Label
var btn_1p: Button
var btn_2p: Button
# Game
var clock_lbl: Label
var card: PanelContainer
var prompt_lbl: Label
var sub_lbl: Label
var timer_bar: ProgressBar
var timer_fill: StyleBoxFlat
var solo_row: HBoxContainer
var btn_a: Button
var btn_b: Button
var panels := []        # per-player dictionaries of nodes
var caller_img: TextureRect
var caller_voice := "m" if randi() % 2 == 0 else "f"   # each round is hosted by one Caller; face and voice match
var caller_bubble: Label
var hype_img: TextureRect
var hype_bubble: Label
var arch_img: TextureRect
var arch_bubble: Label
var tex := {}
# Results
var res_title: Label
var res_sub: Label
var res_board: Label
var res_again: Button
var award_cards: Array = []
var initials_panel: Panel
var initials_prompt: Label
var initials_slots: Array = []
var initials_underlines: Array = []
var initials_ok: Button
var initials_pulse: Tween
var initials_queue: Array = []
var initials_current := {}
var initials_active := false
var initials_value := "AAA"
var initials_slot := 0
var initials_idle := 0.0

func _ready() -> void:
	randomize()
	# Random first host per session. Uses the wall clock: the first randi() after randomize() came out
	# with the same parity every launch (always the female Caller on itch.io).
	caller_voice = "m" if int(Time.get_unix_time_from_system() * 1000.0) % 2 == 0 else "f"
	auto = FileAccess.file_exists("res://data_local/autoplay.flag")
	_t0 = Time.get_ticks_msec()
	_setup_input()
	_load_sound_settings()
	for k in ["caller_m", "caller_f", "hype_m", "hype_f", "archivist_m", "archivist_f", "qr_site", "callit_wordmark", "hh_logo_square", "award_icon_oracle", "award_icon_alltalk"]:
		tex[k] = load("res://art/%s.png" % k)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_mat = ShaderMaterial.new()
	bg_mat.shader = load("res://shaders/arena_bg.gdshader")
	bg_mat.set_shader_parameter("pulse", 0.0)
	bg.material = bg_mat
	add_child(bg)
	_build_splash()
	_build_title()
	_build_game()
	_build_results()
	_build_overlay()
	_build_demo_banner()
	_build_sound_toggle()
	for pair in [["called", "res://audio/called_it.mp3"], ["missed", "res://audio/missed.mp3"], ["tick", "res://audio/tick.wav"]]:
		var pl := AudioStreamPlayer.new()
		pl.stream = load(pair[1])
		add_child(pl)
		sfx[pair[0]] = pl
	_load_deck()
	_run_splash()

const DEMO_DECK_PATH := "res://data_demo/demo_deck.json"   # small judge excerpt, ships only in the web build
func _load_deck() -> void:
	var path := DECK_PATH if FileAccess.file_exists(DECK_PATH) else DEMO_DECK_PATH
	if not FileAccess.file_exists(path): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if d is Dictionary and d.has("cards"): deck = d["cards"]

func _deck_pool() -> Array:
	var want: String = ["", "val", "lol"][deck_mode]
	var pool := []
	for i in deck.size():
		if (want == "" or deck[i]["game"] == want) and not used.has(i): pool.append(i)
	# Rotate question types: skip any question type used in the last 3 cards while others remain.
	var fresh := []
	for i in pool:
		if not recent_prompts.has(deck[i]["kind"]): fresh.append(i)
	return fresh if fresh.size() > 0 else pool

# ---------- input ----------
func _setup_input() -> void:
	var map := {"p1_a": [KEY_A], "p1_b": [KEY_D], "p2_a": [KEY_LEFT], "p2_b": [KEY_RIGHT], "start": [KEY_ENTER, KEY_SPACE], "start2": [KEY_2]}
	for act in map:
		if not InputMap.has_action(act): InputMap.add_action(act)
		for k in map[act]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(act, ev)
	for p in 2:
		var suffix := "p%d_" % (p + 1)
		for pair in [[suffix + "a", [JOY_BUTTON_A, JOY_BUTTON_DPAD_LEFT]], [suffix + "b", [JOY_BUTTON_B, JOY_BUTTON_DPAD_RIGHT]]]:
			for button_index in pair[1]:
				var ev := InputEventJoypadButton.new()
				ev.device = p
				ev.button_index = button_index
				InputMap.action_add_event(pair[0], ev)

func _load_sound_settings() -> void:
	sound_muted = false
	if FileAccess.file_exists(SETTINGS_PATH):
		var data = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
		if data is Dictionary and typeof(data.get("muted", null)) == TYPE_BOOL:
			sound_muted = data["muted"]
	_apply_sound_setting()

func _save_sound_settings() -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file: file.store_string(JSON.stringify({"muted": sound_muted}))

func _apply_sound_setting() -> void:
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus >= 0: AudioServer.set_bus_mute(master_bus, sound_muted)
	if sound_button: sound_button.text = "SOUND: OFF" if sound_muted else "SOUND: ON"

func _toggle_sound() -> void:
	sound_muted = not sound_muted
	_apply_sound_setting()
	_save_sound_settings()

func _handle_sound_input(e: InputEvent) -> bool:
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_M or e.physical_keycode == KEY_M):
		_toggle_sound()
		get_viewport().set_input_as_handled()
		return true
	var pointer := Vector2(-1, -1)
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		pointer = e.position
	elif e is InputEventScreenTouch and e.pressed:
		pointer = e.position
	if sound_button and pointer.x >= 0.0 and sound_button.get_global_rect().has_point(pointer):
		_toggle_sound()
		get_viewport().set_input_as_handled()
		return true
	return false

func _input(e: InputEvent) -> void:
	if _handle_sound_input(e): return
	if e is InputEventJoypadButton and e.pressed:
		var joy: InputEventJoypadButton = e
		if demo:
			_interrupt_demo()
			get_viewport().set_input_as_handled()
			return
		if how_to_play_active:
			_dismiss_how_to_play(how_to_play_generation)
			get_viewport().set_input_as_handled()
			return
		if initials_active:
			_handle_initials_joypad(joy)
			get_viewport().set_input_as_handled()
			return
		if state == State.CALLING and _handle_gamepad_answer(joy):
			get_viewport().set_input_as_handled()
		return
	if demo:
		var pressed := false
		if e is InputEventKey:
			pressed = e.pressed
		elif e is InputEventMouseButton:
			pressed = e.pressed
		elif e is InputEventScreenTouch:
			pressed = e.pressed
		if pressed:
			_interrupt_demo()
			get_viewport().set_input_as_handled()
		return
	if how_to_play_active:
		var pressed := false
		if e is InputEventKey:
			pressed = e.pressed
		elif e is InputEventMouseButton:
			pressed = e.pressed
		elif e is InputEventScreenTouch:
			pressed = e.pressed
		if pressed:
			_dismiss_how_to_play(how_to_play_generation)
			get_viewport().set_input_as_handled()
		return
	if not initials_active: return
	if e is InputEventKey and e.pressed:
		initials_idle = 0.0
		if not e.echo: _handle_initials_key(e)
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed:
		initials_idle = 0.0
	elif e is InputEventScreenTouch and e.pressed:
		initials_idle = 0.0

func _handle_initials_joypad(e: InputEventJoypadButton) -> void:
	if e.device != 0 and e.device != 1: return
	match e.button_index:
		JOY_BUTTON_DPAD_UP: _change_initial_letter(1)
		JOY_BUTTON_DPAD_DOWN: _change_initial_letter(-1)
		JOY_BUTTON_DPAD_LEFT: _focus_initial_slot(initials_slot - 1)
		JOY_BUTTON_DPAD_RIGHT: _focus_initial_slot(initials_slot + 1)
		JOY_BUTTON_A: _confirm_initials()

func _handle_gamepad_answer(e: InputEventJoypadButton) -> bool:
	if e.device != 0 and e.device != 1: return false
	var choice := -1
	if e.button_index == JOY_BUTTON_A or e.button_index == JOY_BUTTON_DPAD_LEFT: choice = 0
	elif e.button_index == JOY_BUTTON_B or e.button_index == JOY_BUTTON_DPAD_RIGHT: choice = 1
	if choice < 0: return false
	_lock(0 if players == 1 else e.device, choice)
	return true

func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo): return
	idle = 0.0
	if initials_active: return
	if state == State.SPLASH:
		_show_title(); return
	if state == State.BUMPER:
		_end_bumper(); return
	if state == State.RESULTS and not results_ready: return
	if state == State.TITLE or state == State.RESULTS:
		if e.is_action("start2"): _start_round(2)
		elif e.is_action("start"): _start_round(1)
		return
	if state != State.CALLING: return
	if players == 1:
		if e.is_action("p1_a") or e.is_action("p2_a"): _lock(0, 0)
		elif e.is_action("p1_b") or e.is_action("p2_b"): _lock(0, 1)
	else:
		if e.is_action("p1_a"): _lock(0, 0)
		elif e.is_action("p1_b"): _lock(0, 1)
		elif e.is_action("p2_a"): _lock(1, 0)
		elif e.is_action("p2_b"): _lock(1, 1)

# ---------- builders ----------
func _label(px: int, col: Color, outline := 8) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", outline)
	return l

func _btn_style(col: Color, glow: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = col.lightened(0.45)
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(26)
	sb.shadow_color = Color(col, glow)
	sb.shadow_size = 22
	return sb

func _button(col: Color, w: float, h: float, px: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", px)
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	b.add_theme_constant_override("outline_size", 8)
	b.add_theme_stylebox_override("normal", _btn_style(col, 0.35))
	b.add_theme_stylebox_override("hover", _btn_style(col.lightened(0.12), 0.7))
	b.add_theme_stylebox_override("pressed", _btn_style(col.darkened(0.15), 0.9))
	b.add_theme_stylebox_override("disabled", _btn_style(col.darkened(0.6), 0.0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

func _img(key: String, h: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex[key]
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var ts: Vector2 = tex[key].get_size()
	t.custom_minimum_size = Vector2(h * ts.x / ts.y, h)
	t.size = t.custom_minimum_size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _bubble(px: int) -> Label:
	var l := _label(px, Color("10203a"), 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.set_corner_radius_all(22)
	sb.content_margin_left = 22; sb.content_margin_right = 22
	sb.content_margin_top = 12; sb.content_margin_bottom = 12
	sb.shadow_color = Color(0, 0, 0, 0.4); sb.shadow_size = 10
	l.add_theme_stylebox_override("normal", sb)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.visible = false
	return l

func _layer() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.visible = false
	add_child(c)
	return c

func _place(n: Control, parent: Control, pos: Vector2) -> void:
	parent.add_child(n)
	n.position = pos

func _ip_label(parent: Control) -> void:
	var ip := _label(28, Color(1, 1, 1, 0.55), 2)
	ip.text = IP_BLOCK
	ip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ip.size = Vector2(1700, 124)
	_place(ip, parent, Vector2(110, 954))

func _build_splash() -> void:
	splash_layer = _layer()
	var pres := Control.new()
	pres.name = "presents"
	pres.set_anchors_preset(Control.PRESET_FULL_RECT)
	pres.mouse_filter = Control.MOUSE_FILTER_IGNORE
	splash_layer.add_child(pres)
	var hh := _img("hh_logo_square", 520)
	_place(hh, pres, Vector2(960 - hh.size.x / 2, 180))
	var pl := _label(48, Color(1, 1, 1, 0.9)); pl.text = "presents"; pl.size = Vector2(1920, 60)
	_place(pl, pres, Vector2(0, 780))
	var big := Control.new(); big.name = "big"; big.set_anchors_preset(Control.PRESET_FULL_RECT); big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	splash_layer.add_child(big)
	var logo := _img("callit_wordmark", 270)
	_place(logo, big, Vector2(960 - logo.size.x / 2, 20))
	var tag := _label(40, Color.WHITE); tag.text = "Sign it before it happens."; tag.size = Vector2(1920, 60)
	_place(tag, big, Vector2(0, 295))
	var hype := _img("hype_m", 500); _place(hype, big, Vector2(150, 400))
	var caller := _img("caller_m", 560); _place(caller, big, Vector2(960 - caller.size.x / 2, 350))
	var arch := _img("archivist_m", 500); _place(arch, big, Vector2(1770 - arch.size.x, 400))
	for pair in [[hype, "THE HYPE MAN"], [caller, "THE CALLER"], [arch, "THE ARCHIVIST"]]:
		var nm := _label(34, GOLD); nm.text = pair[1]; nm.size = Vector2(500, 40)
		var img: Control = pair[0]
		_place(nm, big, Vector2(img.position.x + img.size.x / 2 - 250, 912))
	_ip_label(big)
	big.visible = false

func _build_title() -> void:
	title_layer = _layer()
	title_logo = _img("callit_wordmark", 205)
	_place(title_logo, title_layer, Vector2(960 - title_logo.size.x / 2, 10))
	var tag := _label(40, Color.WHITE); tag.text = "Call it before the reveal.  60 seconds.  Prove it."; tag.size = Vector2(1100, 50)
	_place(tag, title_layer, Vector2(410, 235))
	var hype := _img("hype_f", 470); _place(hype, title_layer, Vector2(20, 440))
	var caller := _img("caller_f", 520); _place(caller, title_layer, Vector2(305, 330))   # title = female Crew, splash = male Crew
	btn_1p = _button(Color("1fa855"), 560, 130, 54); btn_1p.text = "1 PLAYER"
	btn_2p = _button(Color("d4532b"), 560, 130, 54); btn_2p.text = "2 PLAYER VERSUS"
	btn_1p.pressed.connect(func(): _start_round(1))
	btn_2p.pressed.connect(func(): _start_round(2))
	_place(btn_1p, title_layer, Vector2(680, 330))
	_place(btn_2p, title_layer, Vector2(680, 485))
	var keys := _label(28, Color(1, 1, 1, 0.65), 4)
	keys.text = "Enter = 1 Player   ·   2 = Versus\nP1: A / D     P2: LEFT / RIGHT"
	keys.size = Vector2(560, 80)
	_place(keys, title_layer, Vector2(680, 630))
	btn_deck = _button(Color("2a4d8f"), 560, 70, 32)
	btn_deck.pressed.connect(_cycle_deck)
	_place(btn_deck, title_layer, Vector2(680, 720))
	board_lbl = _label(28, GOLD, 4); board_lbl.size = Vector2(560, 160)
	_place(board_lbl, title_layer, Vector2(680, 792))
	# Big QR, scannable from across the booth.
	var arch := _img("archivist_f", 330); _place(arch, title_layer, Vector2(1256, 640))
	var qr_card := PanelContainer.new()
	var qs := StyleBoxFlat.new(); qs.bg_color = Color.WHITE; qs.set_corner_radius_all(24)
	qs.content_margin_left = 22; qs.content_margin_right = 22; qs.content_margin_top = 22; qs.content_margin_bottom = 16
	qs.shadow_color = Color(CYAN, 0.5); qs.shadow_size = 30
	qr_card.add_theme_stylebox_override("panel", qs)
	var qv := VBoxContainer.new(); qr_card.add_child(qv)
	var qr_x := arch.position.x + arch.size.x + 20.0
	# Leave room for the Archivist, card shadow, and right screen edge.
	var qr_size := minf(440.0, 1920.0 - qr_x - 94.0)
	var qr := TextureRect.new(); qr.texture = tex["qr_site"]; qr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	qr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; qr.custom_minimum_size = Vector2(qr_size, qr_size)
	qv.add_child(qr)
	var ql := _label(32, Color("10203a"), 0); ql.text = "Scan to call it at home\n" + SITE
	qv.add_child(ql)
	_place(qr_card, title_layer, Vector2(qr_x, 330))
	_ip_label(title_layer)

func _build_game() -> void:
	game_layer = _layer()
	clock_lbl = _label(72, CYAN, 10); clock_lbl.size = Vector2(300, 90)
	_place(clock_lbl, game_layer, Vector2(810, 15))
	card = PanelContainer.new()
	card.custom_minimum_size = Vector2(1000, 0)
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color(0.03, 0.08, 0.18, 0.85)
	cs.border_color = Color(CYAN, 0.7); cs.set_border_width_all(4); cs.set_corner_radius_all(28)
	cs.shadow_color = Color(CYAN, 0.35); cs.shadow_size = 30
	cs.content_margin_top = 28; cs.content_margin_bottom = 28; cs.content_margin_left = 36; cs.content_margin_right = 36
	card.add_theme_stylebox_override("panel", cs)
	var cv := VBoxContainer.new(); cv.add_theme_constant_override("separation", 16); card.add_child(cv)
	prompt_lbl = _label(60, Color.WHITE); prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl = _label(28, Color(1, 1, 1, 0.75), 4)
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # long match names wrap to a second line instead of being cut off
	sub_lbl.custom_minimum_size = Vector2(920, 0)
	timer_bar = ProgressBar.new(); timer_bar.custom_minimum_size = Vector2(0, 20); timer_bar.show_percentage = false
	var tb := StyleBoxFlat.new(); tb.bg_color = Color(1, 1, 1, 0.08); tb.set_corner_radius_all(10)
	timer_fill = StyleBoxFlat.new(); timer_fill.bg_color = GREEN; timer_fill.set_corner_radius_all(10)
	timer_bar.add_theme_stylebox_override("background", tb); timer_bar.add_theme_stylebox_override("fill", timer_fill)
	for n in [prompt_lbl, sub_lbl, timer_bar]: cv.add_child(n)
	_place(card, game_layer, Vector2(560, 120))
	# The Caller hosts from the left of the card.
	caller_img = _img("caller_m", 430); _place(caller_img, game_layer, Vector2(170, 90))
	caller_bubble = _bubble(28); caller_bubble.size = Vector2(380, 0); _place(caller_bubble, game_layer, Vector2(40, 60))
	# Solo answer buttons.
	solo_row = HBoxContainer.new(); solo_row.add_theme_constant_override("separation", 60)
	btn_a = _button(BLUE, 520, 210, 54); btn_b = _button(RED, 520, 210, 54)
	btn_a.pressed.connect(func(): _lock(0, 0)); btn_b.pressed.connect(func(): _lock(0, 1))
	solo_row.add_child(btn_a); solo_row.add_child(btn_b)
	_place(solo_row, game_layer, Vector2(390, 560))
	# Versus player panels.
	for p in 2:
		var col := BLUE if p == 0 else RED
		var root := PanelContainer.new()
		var ps := StyleBoxFlat.new(); ps.bg_color = Color(col.darkened(0.6), 0.85); ps.border_color = col
		ps.set_border_width_all(5); ps.set_corner_radius_all(26); ps.shadow_color = Color(col, 0.4); ps.shadow_size = 24
		ps.content_margin_left = 20; ps.content_margin_right = 20; ps.content_margin_top = 14; ps.content_margin_bottom = 14
		root.add_theme_stylebox_override("panel", ps)
		root.custom_minimum_size = Vector2(800, 0)
		var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); root.add_child(v)
		var head := _label(40, Color.WHITE); head.text = "PLAYER %d   ·   %s" % [p + 1, "A / D" if p == 0 else "LEFT / RIGHT"]
		var sc := _label(80, Color.WHITE, 10)
		var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 24)
		var ba := _button(col.lightened(0.1), 340, 120, 40); var bb := _button(col.darkened(0.25), 340, 120, 40)
		var pp: int = p
		ba.pressed.connect(func(): _lock(pp, 0)); bb.pressed.connect(func(): _lock(pp, 1))
		row.add_child(ba); row.add_child(bb)
		var status := _label(34, GOLD, 6)
		var pips_row := HBoxContainer.new(); pips_row.alignment = BoxContainer.ALIGNMENT_CENTER; pips_row.add_theme_constant_override("separation", 10)
		var pips := []
		for i in 10:
			var pn := Panel.new(); pn.custom_minimum_size = Vector2(52, 16)
			var st := StyleBoxFlat.new(); st.bg_color = Color(1, 1, 1, 0.1); st.set_corner_radius_all(8)
			pn.add_theme_stylebox_override("panel", st); pips_row.add_child(pn); pips.append(st)
		for n in [head, sc, row, status, pips_row]: v.add_child(n)
		var stamp := _label(96, GREEN, 18); stamp.visible = false; stamp.rotation = -0.18
		stamp.size = Vector2(800, 200); stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(root, game_layer, Vector2(100 + p * 920, 560))
		_place(stamp, game_layer, Vector2(100 + p * 920, 600))
		panels.append({"root": root, "score": sc, "a": ba, "b": bb, "status": status, "pips": pips, "stamp": stamp})
	# Solo HUD reuses panel 0's score/pips via a small top-left readout.
	# The Hype Man slides in on big moments; The Archivist stamps the verdict.
	hype_img = _img("hype_m", 420); _place(hype_img, game_layer, Vector2(1960, 120))
	hype_bubble = _bubble(30); hype_bubble.size = Vector2(420, 0); _place(hype_bubble, game_layer, Vector2(1460, 70))
	arch_img = _img("archivist_m", 330); _place(arch_img, game_layer, Vector2(1580, 1100))
	arch_bubble = _bubble(28); arch_bubble.size = Vector2(340, 0); _place(arch_bubble, game_layer, Vector2(1240, 860))
	_build_how_to_play()

func _build_how_to_play() -> void:
	how_to_play_panel = Panel.new()
	how_to_play_panel.size = Vector2(1500, 350)
	how_to_play_panel.position = Vector2(210, 365)
	how_to_play_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.02, 0.06, 0.13, 0.9)
	style.border_color = Color(CYAN, 0.65)
	style.set_border_width_all(4)
	style.set_corner_radius_all(26)
	how_to_play_panel.add_theme_stylebox_override("panel", style)
	var headline := _label(64, Color.WHITE, 10)
	headline.text = "CALL IT BEFORE THE REVEAL."
	headline.size = Vector2(1500, 100)
	headline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(headline, how_to_play_panel, Vector2(0, 20))
	var tips := _label(40, GOLD, 6)
	tips.text = "Long shots pay more · Streaks multiply · 60 seconds"
	tips.size = Vector2(1500, 80)
	tips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(tips, how_to_play_panel, Vector2(0, 122))
	how_to_play_controls = _label(36, CYAN, 6)
	how_to_play_controls.text = "P1: A / D    P2: LEFT / RIGHT"
	how_to_play_controls.size = Vector2(1500, 80)
	how_to_play_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(how_to_play_controls, how_to_play_panel, Vector2(0, 222))
	how_to_play_panel.visible = false
	game_layer.add_child(how_to_play_panel)

func _show_how_to_play(generation: int) -> void:
	how_to_play_generation = generation
	how_to_play_active = true
	how_to_play_dismissing = false
	how_to_play_controls.text = "Left / Right or click" if players == 1 else "P1: A / D    P2: LEFT / RIGHT"
	how_to_play_panel.visible = true
	how_to_play_panel.modulate.a = 0.0
	_log("screen", "First-round instructions", "solo" if players == 1 else "versus")
	how_to_play_tween = create_tween()
	how_to_play_tween.tween_property(how_to_play_panel, "modulate:a", 1.0, 0.2)
	var hold_timer := get_tree().create_timer(2.7)
	while hold_timer.time_left > 0.0 and not how_to_play_dismissing:
		await get_tree().process_frame
		if generation != _round_generation:
			_cancel_how_to_play(generation)
			return
	if not how_to_play_dismissing: _dismiss_how_to_play(generation)
	while how_to_play_active:
		await get_tree().process_frame
		if generation != _round_generation:
			_cancel_how_to_play(generation)
			return

func _dismiss_how_to_play(generation: int) -> void:
	if generation != how_to_play_generation or not how_to_play_active or how_to_play_dismissing: return
	how_to_play_dismissing = true
	if how_to_play_tween and how_to_play_tween.is_valid(): how_to_play_tween.kill()
	how_to_play_tween = create_tween()
	how_to_play_tween.tween_property(how_to_play_panel, "modulate:a", 0.0, 0.3)
	how_to_play_tween.finished.connect(_finish_how_to_play.bind(generation))

func _finish_how_to_play(generation: int) -> void:
	if generation != how_to_play_generation: return
	if generation != _round_generation:
		_cancel_how_to_play(generation)
		return
	how_to_play_panel.visible = false
	how_to_play_active = false
	how_to_play_dismissing = false

func _cancel_how_to_play(generation: int) -> void:
	if generation != how_to_play_generation: return
	if how_to_play_tween and how_to_play_tween.is_valid(): how_to_play_tween.kill()
	how_to_play_panel.visible = false
	how_to_play_active = false
	how_to_play_dismissing = false

func _build_sound_toggle() -> void:
	sound_button = _button(Color("17304a"), 250, 60, 28)
	sound_button.size = Vector2(250, 60)
	sound_button.focus_mode = Control.FOCUS_NONE
	sound_button.z_index = 100
	sound_button.pressed.connect(_toggle_sound)
	_place(sound_button, self, Vector2(1650, 18))
	_apply_sound_setting()

func _build_results() -> void:
	results_layer = _layer()
	res_title = _label(112, GOLD, 18); res_title.size = Vector2(1920, 180)   # long titles stay clear of the SOUND button
	_place(res_title, results_layer, Vector2(0, 0))
	res_sub = _label(52, Color.WHITE, 8); res_sub.size = Vector2(1920, 140)
	_place(res_sub, results_layer, Vector2(0, 180))
	var arch := _img("archivist_f", 430); _place(arch, results_layer, Vector2(45, 435))
	res_board = _label(42, GOLD, 6); res_board.size = Vector2(620, 380)
	_place(res_board, results_layer, Vector2(650, 400))
	var qr_card := PanelContainer.new()
	var qs := StyleBoxFlat.new(); qs.bg_color = Color.WHITE; qs.set_corner_radius_all(24)
	qs.content_margin_left = 18; qs.content_margin_right = 18; qs.content_margin_top = 18; qs.content_margin_bottom = 12
	qr_card.add_theme_stylebox_override("panel", qs)
	var qv := VBoxContainer.new(); qr_card.add_child(qv)
	var qr := TextureRect.new(); qr.texture = tex["qr_site"]; qr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	qr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; qr.custom_minimum_size = Vector2(340, 340); qv.add_child(qr)
	var ql := _label(28, Color("10203a"), 0); ql.text = "Get the card game\n" + SITE; qv.add_child(ql)
	_place(qr_card, results_layer, Vector2(1400, 400))
	# Reuse two print-ratio award cards for every results screen.
	for i in 2:
		var award_card := _build_award_card()
		results_layer.add_child(award_card["root"])
		award_cards.append(award_card)
	res_again = _button(Color("1fa855"), 560, 70, 38); res_again.text = "PLAY AGAIN"
	res_again.pressed.connect(func(): _start_round(players))
	_place(res_again, results_layer, Vector2(680, 870))
	_build_initials_entry()
	_ip_label(results_layer)

func _build_initials_entry() -> void:
	initials_panel = Panel.new()
	initials_panel.size = Vector2(920, 360)
	initials_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("10203a")
	panel_style.border_color = GOLD
	panel_style.set_border_width_all(4)
	panel_style.set_corner_radius_all(24)
	initials_panel.add_theme_stylebox_override("panel", panel_style)
	initials_prompt = _label(42, GOLD, 6)
	initials_prompt.size = Vector2(920, 60)
	_place(initials_prompt, initials_panel, Vector2.ZERO)
	for i in 3:
		var slot := _button(Color("17304a"), 160, 128, 96)
		slot.size = Vector2(160, 128)
		slot.add_theme_color_override("font_color", GOLD)
		slot.text = "A"
		var slot_index: int = i
		slot.pressed.connect(func(): _initials_slot_pressed(slot_index))
		_place(slot, initials_panel, Vector2(220 + i * 240, 72))
		initials_slots.append(slot)
		var underline := ColorRect.new()
		underline.color = GOLD
		underline.size = Vector2(110, 8)
		underline.visible = false
		_place(underline, initials_panel, Vector2(245 + i * 240, 208))
		initials_underlines.append(underline)
	var help := _label(24, Color.WHITE, 4)
	help.text = "UP / DOWN  CHANGE     LEFT / RIGHT  MOVE     ENTER / SPACE / PAD A  CONFIRM"
	help.size = Vector2(920, 42)
	_place(help, initials_panel, Vector2(0, 222))
	initials_ok = _button(Color("1fa855"), 280, 62, 32)
	initials_ok.size = Vector2(280, 62)
	initials_ok.text = "OK"
	initials_ok.pressed.connect(_confirm_initials)
	_place(initials_ok, initials_panel, Vector2(320, 282))
	initials_panel.visible = false
	_place(initials_panel, results_layer, Vector2(500, 500))

func _begin_initials_entry() -> void:
	if initials_queue.is_empty(): return
	var entry: Dictionary = initials_queue.pop_front()
	initials_current = entry
	initials_value = "AAA"
	initials_slot = 0
	initials_idle = 0.0
	initials_active = true
	var player: int = entry["player"]
	initials_prompt.text = "PLAYER %d - NEW RECORD!" % (player + 1)
	initials_prompt.add_theme_color_override("font_color", BLUE if player == 0 else RED)
	initials_panel.visible = true
	_update_initials_controls()

func _update_initials_controls() -> void:
	for i in initials_slots.size():
		initials_slots[i].text = initials_value.substr(i, 1)
		initials_underlines[i].visible = i == initials_slot and initials_active
	if initials_pulse and initials_pulse.is_valid(): initials_pulse.kill()
	for slot in initials_slots:
		slot.scale = Vector2.ONE
	if not initials_active: return
	var active_button: Button = initials_slots[initials_slot]
	active_button.pivot_offset = active_button.size / 2.0
	initials_pulse = create_tween().set_loops()
	initials_pulse.tween_property(active_button, "scale", Vector2(1.08, 1.08), 0.45).set_trans(Tween.TRANS_SINE)
	initials_pulse.tween_property(active_button, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)

func _handle_initials_key(e: InputEventKey) -> void:
	match e.keycode:
		KEY_UP, KEY_W: _change_initial_letter(1)
		KEY_DOWN, KEY_S: _change_initial_letter(-1)
		KEY_LEFT, KEY_A: _focus_initial_slot(initials_slot - 1)
		KEY_RIGHT, KEY_D: _focus_initial_slot(initials_slot + 1)
		KEY_ENTER, KEY_SPACE: _confirm_initials()

func _focus_initial_slot(slot_index: int) -> void:
	initials_slot = posmod(slot_index, 3)
	initials_idle = 0.0
	_update_initials_controls()

func _change_initial_letter(direction: int) -> void:
	var current_letter := initials_value.substr(initials_slot, 1)
	var letter_index := INITIALS_ALPHABET.find(current_letter)
	letter_index = posmod(letter_index + direction, INITIALS_ALPHABET.length())
	initials_value = initials_value.left(initials_slot) + INITIALS_ALPHABET.substr(letter_index, 1) + initials_value.substr(initials_slot + 1)
	initials_idle = 0.0
	_update_initials_controls()

func _initials_slot_pressed(slot_index: int) -> void:
	if not initials_active: return
	_focus_initial_slot(slot_index)
	_change_initial_letter(1)

func _confirm_initials() -> void:
	if not initials_active: return
	var board := _load_board()
	board.append({"name": initials_value, "score": initials_current["score"]})
	_save_board(board)
	res_board.text = "HALL OF RECORDS\n" + _leaderboard_text(false)
	initials_active = false
	if not initials_queue.is_empty():
		_begin_initials_entry()
		return
	if initials_pulse and initials_pulse.is_valid(): initials_pulse.kill()
	initials_pulse = null
	for slot in initials_slots: slot.scale = Vector2.ONE
	initials_panel.visible = false
	idle = 0.0

func _build_award_card() -> Dictionary:
	var card_root := Control.new()
	card_root.custom_minimum_size = Vector2(380, 518)
	card_root.size = card_root.custom_minimum_size
	card_root.pivot_offset = card_root.size / 2.0
	card_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var outer := Panel.new()
	outer.size = card_root.size
	var outer_style := StyleBoxFlat.new()
	outer_style.bg_color = Color("10203A")
	outer_style.set_corner_radius_all(22)
	outer.add_theme_stylebox_override("panel", outer_style)
	card_root.add_child(outer)
	var back := Panel.new()
	back.position = Vector2(6, 6); back.size = card_root.size - Vector2(12, 12)
	var back_style := StyleBoxFlat.new()
	back_style.bg_color = Color("10203A"); back_style.border_color = CYAN
	back_style.set_border_width_all(2); back_style.set_corner_radius_all(18)
	back.add_theme_stylebox_override("panel", back_style)
	card_root.add_child(back)
	var back_center := CenterContainer.new()
	back_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(back_center)
	var back_stack := VBoxContainer.new(); back_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	back_stack.add_theme_constant_override("separation", 8); back_center.add_child(back_stack)
	var wordmark := TextureRect.new(); wordmark.texture = tex["callit_wordmark"]
	wordmark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wordmark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	wordmark.custom_minimum_size = Vector2(220, 100); back_stack.add_child(wordmark)
	var back_label := _label(28, Color.WHITE, 0); back_label.text = "BOOTH EDITION"
	back_stack.add_child(back_label)
	var face := Panel.new()
	face.position = Vector2(6, 6); face.size = card_root.size - Vector2(12, 12)
	var face_style := StyleBoxFlat.new()
	face_style.bg_color = Color("F6ECD2"); face_style.border_color = CYAN
	face_style.set_border_width_all(2); face_style.set_corner_radius_all(18)
	face.add_theme_stylebox_override("panel", face_style)
	card_root.add_child(face)
	var content := VBoxContainer.new()
	content.position = Vector2(8, 5); content.size = face.size - Vector2(16, 10)
	content.add_theme_constant_override("separation", 0)
	face.add_child(content)
	var ink := Color("1B2B27")
	var tag := _label(28, Color.WHITE, 0); tag.text = "AWARD"
	tag.custom_minimum_size = Vector2(0, 34)
	var tag_style := StyleBoxFlat.new(); tag_style.bg_color = ink; tag_style.set_corner_radius_all(16)
	tag.add_theme_stylebox_override("normal", tag_style); content.add_child(tag)
	var icon := TextureRect.new(); icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(170, 170); content.add_child(icon)
	var title := _label(44, ink, 0); title.custom_minimum_size = Vector2(0, 54); content.add_child(title)
	var description := _label(28, ink, 0); description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.custom_minimum_size = Vector2(0, 68); content.add_child(description)
	var recipient := _label(28, ink, 0); recipient.custom_minimum_size = Vector2(0, 38); content.add_child(recipient)
	var date := _label(28, ink, 0); date.custom_minimum_size = Vector2(0, 38); content.add_child(date)
	var spacer := Control.new(); spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL; content.add_child(spacer)
	var footer := HBoxContainer.new(); footer.custom_minimum_size = Vector2(0, 32)
	var footer_left := _label(20, ink, 0); footer_left.text = "CALL-IT! BOOTH EDITION"
	footer_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; footer_left.custom_minimum_size = Vector2(250, 32)
	var footer_right := _label(22, ink, 0); footer_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer_right.custom_minimum_size = Vector2(98, 32)
	footer.add_child(footer_left); footer.add_child(footer_right); content.add_child(footer)
	var stamp := _label(48, GREEN, 0)
	stamp.size = Vector2(300, 84); stamp.position = Vector2((face.size.x - stamp.size.x) / 2.0, 92)   # across the icon, like a rubber stamp, leaving the text readable
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; stamp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp.pivot_offset = stamp.size / 2.0; stamp.rotation = deg_to_rad(-12.0); stamp.modulate.a = 0.85; stamp.visible = false
	var stamp_style := StyleBoxFlat.new(); stamp_style.bg_color = Color("F6ECD2", 0.82)   # paper behind the ink keeps the word readable over the icon
	stamp_style.border_color = GREEN; stamp_style.set_border_width_all(6); stamp_style.set_corner_radius_all(12)
	stamp.add_theme_stylebox_override("normal", stamp_style); face.add_child(stamp)
	back.visible = true; face.visible = false; card_root.visible = false
	return {"root": card_root, "back": back, "face": face, "icon": icon, "title": title, "description": description, "stamp": stamp, "stamp_style": stamp_style, "recipient": recipient, "date": date, "footer": footer_right}

func _configure_award_card(award_card: Dictionary, award: String, score_value: int, player: int, date_text: String, stamp_text: String, stamp_color: Color, base_position: Vector2) -> void:
	award_card["icon"].texture = tex["award_icon_oracle" if award == "THE ORACLE" else "award_icon_alltalk"]
	award_card["title"].text = award
	award_card["description"].text = "Most Calls right." if award == "THE ORACLE" else "The boldest Call\nthat missed."
	award_card["recipient"].text = "AWARDED: PLAYER %d" % (player + 1)
	award_card["recipient"].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	award_card["date"].text = "DATE: " + date_text
	award_card["date"].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	award_card["footer"].text = "%d PTS" % score_value
	award_card["stamp"].text = stamp_text
	award_card["stamp"].add_theme_color_override("font_color", stamp_color)
	award_card["stamp_style"].border_color = stamp_color
	award_card["stamp"].visible = stamp_text != ""
	award_card["stamp"].scale = Vector2.ONE
	award_card["back"].visible = true; award_card["face"].visible = false
	award_card["base_position"] = base_position
	award_card["root"].position = base_position + Vector2(0, 720)
	award_card["root"].scale = Vector2.ONE
	award_card["root"].modulate = Color(1, 1, 1, 0)
	award_card["root"].visible = true

func _animate_award_cards(cards: Array, generation: int) -> void:
	_log("visual", "Award cards deal", "%d card(s)" % cards.size(), "", 0.3)
	var deal := create_tween().set_parallel()
	for award_card in cards:
		var root: Control = award_card["root"]
		deal.tween_property(root, "position:y", award_card["base_position"].y, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		deal.tween_property(root, "modulate:a", 1.0, 0.3)
	await deal.finished
	if generation != _round_generation: return
	_log("visual", "Award cards flip", "%d card(s)" % cards.size(), "", 0.35)
	var flip_out := create_tween().set_parallel()
	for award_card in cards: flip_out.tween_property(award_card["root"], "scale:x", 0.0, 0.175)
	await flip_out.finished
	if generation != _round_generation: return
	for i in cards.size():
		var award_card: Dictionary = cards[i]
		award_card["back"].visible = false; award_card["face"].visible = true
		_log("visual", "Award card stamp", award_card["stamp"].text if award_card["stamp"].visible else "No stamp", "P%d" % (i + 1))
	var flip_in := create_tween().set_parallel()
	for award_card in cards: flip_in.tween_property(award_card["root"], "scale:x", 1.0, 0.175)
	await flip_in.finished
	if generation != _round_generation: return
	var stamped := []
	for award_card in cards:
		if award_card["stamp"].visible:
			award_card["stamp"].scale = Vector2(1.6, 1.6)
			stamped.append(award_card["stamp"])
	if not stamped.is_empty():
		_play(["sfx_stamp_slam"])
		var slam := create_tween().set_parallel()
		for stamp in stamped: slam.tween_property(stamp, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await slam.finished
		if generation != _round_generation: return

func _build_overlay() -> void:
	reveal_lbl = _label(190, Color.WHITE, 26)
	reveal_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	reveal_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reveal_lbl.visible = false
	add_child(reveal_lbl)
	confetti = CPUParticles2D.new()
	confetti.emitting = false; confetti.one_shot = true; confetti.amount = 160; confetti.lifetime = 1.6
	confetti.explosiveness = 0.95; confetti.direction = Vector2(0, -1); confetti.spread = 75.0
	confetti.initial_velocity_min = 600.0; confetti.initial_velocity_max = 1300.0; confetti.gravity = Vector2(0, 1400)
	confetti.scale_amount_min = 6.0; confetti.scale_amount_max = 14.0
	confetti.angular_velocity_min = -400.0; confetti.angular_velocity_max = 400.0
	var grad := Gradient.new(); grad.set_color(0, GOLD); grad.set_color(1, CYAN); grad.add_point(0.5, GREEN)
	confetti.color_initial_ramp = grad
	add_child(confetti)

func _build_demo_banner() -> void:
	demo_banner = _label(48, GOLD, 10)
	demo_banner.text = "DEMO  ·  PRESS ANY KEY TO PLAY"
	demo_banner.size = Vector2(1920, 80)
	demo_banner.position = Vector2(0, 985)   # bottom edge: clear of the round clock and the call card
	demo_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	demo_banner.visible = false
	add_child(demo_banner)

func _show_demo_banner() -> void:
	demo_banner.visible = true
	demo_banner.modulate = Color.WHITE
	demo_banner.pivot_offset = demo_banner.size / 2.0
	demo_banner_tween = create_tween().set_loops()
	demo_banner_tween.tween_property(demo_banner, "modulate:a", 0.55, 0.65)
	demo_banner_tween.parallel().tween_property(demo_banner, "scale", Vector2(1.04, 1.04), 0.65)
	demo_banner_tween.tween_property(demo_banner, "modulate:a", 1.0, 0.65)
	demo_banner_tween.parallel().tween_property(demo_banner, "scale", Vector2.ONE, 0.65)

func _stop_demo_banner() -> void:
	if demo_banner_tween and demo_banner_tween.is_valid(): demo_banner_tween.kill()
	demo_banner_tween = null
	if demo_banner:
		demo_banner.visible = false
		demo_banner.modulate = Color.WHITE
		demo_banner.scale = Vector2.ONE

func _interrupt_demo() -> void:
	if not demo: return
	_log("input", "Demo interrupted")
	_round_generation += 1
	demo = false
	_stop_demo_banner()
	for tween in get_tree().get_processed_tweens(): tween.kill()
	if _vo: _vo.stop()
	for pl in sfx.values(): pl.stop()
	for node in get_children():
		if node is AudioStreamPlayer and node != _music and node != _vo and not sfx.values().has(node):
			node.stop()
			node.queue_free()
	if _music: _music.stop(); _music.volume_db = -8.0
	if reveal_lbl: reveal_lbl.visible = false
	if confetti: confetti.emitting = false; confetti.visible = false
	if bg_mat: bg_mat.set_shader_parameter("pulse", 0.0)
	shake = 0.0
	position = Vector2.ZERO
	for bubble in [caller_bubble, hype_bubble, arch_bubble]:
		if bubble:
			bubble.visible = false
			bubble.modulate = Color.WHITE
	if hype_img: hype_img.position = Vector2(1960, 120)
	if arch_img: arch_img.position = Vector2(1580, 1100)
	for award_card in award_cards:
		award_card["root"].visible = false
		award_card["root"].scale = Vector2.ONE
		award_card["root"].modulate = Color.WHITE
	results_ready = false
	_show_title()
	_music_to("music_attract")

# ---------- flow ----------
func _show_only(layer: Control) -> void:
	for l in [splash_layer, title_layer, game_layer, results_layer]: l.visible = l == layer

func _run_splash(from_idle := false) -> void:
	state = State.SPLASH
	var splash_started := Time.get_ticks_msec()
	_log("screen", "Splash: HH logo + presents")
	_show_only(splash_layer)
	var pres: Control = splash_layer.get_node("presents")
	var big: Control = splash_layer.get_node("big")
	pres.visible = true; big.visible = false; pres.modulate.a = 0.0
	var t := create_tween(); t.tween_property(pres, "modulate:a", 1.0, 0.6)
	_play(["sfx_hh_sting"])   # Hoopla Hoorah logo stinger (Suno)
	await get_tree().create_timer(2.2).timeout
	if state != State.SPLASH: return
	pres.visible = false; big.visible = true; big.modulate.a = 0.0
	_log("screen", "Splash: CALL-IT wordmark + Crew")
	_music_to("music_attract")
	_play(["caller_attract_01", "caller_attract_02", "caller_attract_03"], "m")
	create_tween().tween_property(big, "modulate:a", 1.0, 0.5)
	shake = 10.0
	_sfx("called")
	await get_tree().create_timer(4.5).timeout
	if state != State.SPLASH: return
	if from_idle:
		var remaining := maxf(15.0 - float(Time.get_ticks_msec() - splash_started) / 1000.0, 0.0)
		await get_tree().create_timer(remaining).timeout
		if state != State.SPLASH: return
		_start_round(2, true)
		return
	_show_title()
	if auto and state == State.TITLE:
		await get_tree().create_timer(1.0).timeout
		_log("input", "Start 2-player round", "autoplay", "bots")
		_start_round(2)

func _show_title() -> void:
	state = State.TITLE
	_stop_demo_banner()
	_log("screen", "Title screen")
	idle = 0.0
	_show_only(title_layer)
	board_lbl.text = _leaderboard_text()
	_update_deck_btn()

func _cycle_deck() -> void:
	deck_mode = (deck_mode + 1) % DECK_MODES.size()
	_update_deck_btn()

func _update_deck_btn() -> void:
	if deck.is_empty():
		btn_deck.text = "CALLS: PRACTICE (no match data)"
	else:
		btn_deck.text = "REAL CLOUD9 CALLS: %s" % DECK_MODES[deck_mode]

func _start_round(n: int, is_demo := false) -> void:
	if state == State.COUNTDOWN: return
	var show_how_to_play := state == State.TITLE and not auto and not is_demo
	_round_generation += 1
	var generation := _round_generation
	demo = is_demo
	_stop_demo_banner()
	if demo: _show_demo_banner()
	players = n
	state = State.COUNTDOWN
	for award_card in award_cards:
		award_card["root"].visible = false
		award_card["root"].scale = Vector2.ONE
		award_card["root"].modulate = Color.WHITE
		award_card["back"].visible = true; award_card["face"].visible = false
		award_card["stamp"].visible = false
		award_card["stamp"].scale = Vector2.ONE
	round_no = 0
	if demo: _log("system", "Demo start")
	_log("screen", "Round start / countdown", "%d player(s)" % n)
	used = {}
	recent_prompts = []
	score = [0, 0]; shown = [0.0, 0.0]; streak = [0, 0]; best = [0, 0]
	time_left = ROUND_SECONDS
	_show_only(game_layer)
	solo_row.visible = players == 1
	for p in 2:
		panels[p]["root"].visible = players == 2
		panels[p]["stamp"].visible = false
	card.visible = false
	clock_lbl.text = ""
	caller_voice = "m" if caller_voice == "f" else "f"   # hosts take turns, so every player sees both Callers
	caller_img.texture = tex["caller_f"] if caller_voice == "f" else tex["caller_m"]
	_log("visual", "Round host", "female Caller" if caller_voice == "f" else "male Caller", "Caller")
	_say(caller_bubble, "Get ready to CALL IT!" if players == 1 else "Two callers. One truth. Lock in secret!")
	_music_to("music_round")
	_play(["caller_countdown"], caller_voice)
	for c in ["3", "2", "1"]:
		_sfx("tick")
		await _flash(c, GOLD, 1.0)
		if generation != _round_generation: return
	_sfx("tick", 1.5)
	await _flash("GO!", GREEN, 0.8)
	if generation != _round_generation: return
	card.visible = true
	_update_huds()
	if show_how_to_play:
		await _show_how_to_play(generation)
		if generation != _round_generation: return
	_next_call()

func _next_call() -> void:
	state = State.CALLING
	round_no += 1
	if round_no > 1:   # the two Callers trade off card by card; face and voice switch together
		caller_voice = "m" if caller_voice == "f" else "f"
		caller_img.texture = tex["caller_f"] if caller_voice == "f" else tex["caller_m"]
		_log("visual", "Card host", "female Caller" if caller_voice == "f" else "male Caller", "Caller")
	var pool := _deck_pool()
	card_data = {}
	if pool.size() > 0:
		var i: int = pool[randi() % pool.size()]
		used[i] = true
		card_data = deck[i]
		recent_prompts.append(card_data["kind"])
		if recent_prompts.size() > 3: recent_prompts.pop_front()
		current = [card_data["prompt"], card_data["a"], card_data["b"], float(card_data["chance_a"])]
		answer = int(card_data["answer"])
	else:
		current = CALLS[randi() % CALLS.size()]
		answer = 0 if randf() < current[3] else 1
	call_left = minf(CALL_SECONDS if players == 1 else VS_CALL_SECONDS, maxf(time_left, 0.5))   # never run past the buzzer
	pick = [-1, -1]
	prompt_lbl.text = current[0]
	var match_context := str(card_data.get("context", "")).strip_edges() if not card_data.is_empty() else ""
	if match_context.is_empty():
		sub_lbl.text = "Long shots pay more" if players == 1 else "Lock in secret. Only one right? They steal +%d." % STEAL_BONUS
	else:
		sub_lbl.text = "REAL MATCH: " + match_context
	var ta := "%s\n+%d" % [current[1], _payout(0)]
	var tb := "%s\n+%d" % [current[2], _payout(1)]
	btn_a.text = ta; btn_b.text = tb
	var fs := 54 if max(str(current[1]).length(), str(current[2]).length()) <= 10 else 38
	btn_a.add_theme_font_size_override("font_size", fs); btn_b.add_theme_font_size_override("font_size", fs)
	btn_a.disabled = false; btn_b.disabled = false
	for p in 2:
		panels[p]["a"].text = ta; panels[p]["b"].text = tb
		panels[p]["a"].disabled = false; panels[p]["b"].disabled = false
		panels[p]["status"].text = "Choosing..."
		panels[p]["stamp"].visible = false
	_call_t0 = Time.get_ticks_msec()
	_log("card", "Card shown", "%s | A: %s (%d%%, +%d) | B: %s (%d%%, +%d) | answer: %s | %s" % [current[0], current[1], int(round(_chance(0)*100)), _payout(0), current[2], int(round(_chance(1)*100)), _payout(1), current[1 + answer], sub_lbl.text])
	if auto or demo: _bot_play(round_no)
	if round_no % 3 == 1 and not (_vo and _vo.playing): _say(caller_bubble, CALLER_LINES[randi() % CALLER_LINES.size()])
	_play(["sfx_card_pop"])
	if round_no % 3 == 1 and not (_vo and _vo.playing): _play(["caller_pre_01", "caller_pre_02", "caller_pre_03", "caller_pre_04", "caller_pre_05"], caller_voice)
	card.reset_size()
	card.call_deferred("reset_size")
	card.position.x = 560
	card.pivot_offset = card.size / 2
	card.scale = Vector2(0.9, 0.9)
	create_tween().tween_property(card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _lock(p: int, choice: int) -> void:
	if state != State.CALLING or pick[p] != -1: return
	if players == 1:
		pick[0] = choice
		_reveal(); return
	pick[p] = choice
	panels[p]["status"].text = "LOCKED IN!"
	_play(["sfx_lock_in"])
	if pick[0] == -1 or pick[1] == -1: _play(["caller_lock_p%d" % (p + 1)], caller_voice)
	panels[p]["a"].disabled = true; panels[p]["b"].disabled = true
	if pick[0] != -1 and pick[1] != -1: _reveal()

func _chance(i: int) -> float:
	return current[3] if i == 0 else 1.0 - current[3]

func _payout(i: int) -> int:
	return int(round(100.0 * 0.5 / _chance(i) / 10.0)) * 10

func _mult(p: int) -> int:
	return 1 + int(min(streak[p] / 3.0, 4.0))

func _reveal() -> void:
	var generation := _round_generation
	var has_match_context := not card_data.is_empty() and not str(card_data.get("context", "")).strip_edges().is_empty()
	state = State.REVEAL
	_log("reveal", "Reveal", "answer: %s" % current[1 + answer])
	btn_a.disabled = true; btn_b.disabled = true
	var result: String = current[1 + answer]
	var n: int = players
	var right := []
	var any_long := false
	for p in n:
		var ok: bool = pick[p] == answer
		right.append(ok)
		if ok and _chance(pick[p]) <= 0.3: any_long = true
	var steal: bool = n == 2 and right[0] != right[1] and pick[0] != -1 and pick[1] != -1   # a timeout is not outplayed
	for p in n:
		if right[p]:
			var pts: int = _payout(pick[p]) * _mult(p) + (STEAL_BONUS if steal else 0)
			score[p] += pts
			streak[p] += 1
			best[p] = max(best[p], streak[p])
			if n == 2:
				panels[p]["status"].text = "+%d%s" % [pts, "  STEAL!" if steal else ""]
		else:
			streak[p] = 0
			if n == 2:
				panels[p]["status"].text = "TOO SLOW" if pick[p] == -1 else "Wrong call"
		if n == 2: _stamp(panels[p]["stamp"], right[p])
	prompt_lbl.text = "It was  %s" % result
	var someone_right: bool = right.has(true)
	for p in n:
		_log("score", "Player %d %s" % [p + 1, "RIGHT" if right[p] else ("TIMED OUT" if pick[p] == -1 else "WRONG")], "score %d, streak %d, x%d%s" % [score[p], streak[p], _mult(p), "  STEAL" if steal and right[p] else ""], "P%d" % (p + 1))
	var big := false
	if someone_right:
		shake = 22.0 if any_long else 9.0
		bg_mat.set_shader_parameter("pulse", 1.0)
		confetti.position = size / 2
		confetti.amount = 260 if any_long else 140
		confetti.visible = true
		confetti.restart()
		_log("visual", "Confetti + screen shake + background pulse", "%d particles, shake %d" % [confetti.amount, int(shake)])
		_sfx("called", 1.0 if any_long else 1.1)
		var milestone: bool = n == 1 and streak[0] in [3, 6, 9]
		big = steal or any_long or milestone
		if big:
			# Big moment: the Hype Man owns it (one voice), Archivist stays quiet.
			var line: String = HYPE_LONGSHOT[randi() % HYPE_LONGSHOT.size()] if any_long else HYPE_LINES[randi() % HYPE_LINES.size()]
			var cues: Array = []
			if steal:
				line = "PLAYER %d STEALS IT!" % (right.find(true) + 1)
				cues = ["hype_steal_p%d" % (right.find(true) + 1)]; _play(["sfx_steal"])
			elif any_long:
				cues = ["hype_long_01", "hype_long_02", "hype_long_03"]; _play(["sfx_crowd_ohh"])
			else:
				cues = ["hype_streak%d" % streak[0]]
			_play(["sfx_confetti_pop"])
			_hype_after(line, cues)
	else:
		shake = 6.0
		_log("visual", "Small screen shake", "shake 6")
		_sfx("missed")
	# Ordinary result: Archivist only (popup + one stamp line). Big moments: Hype Man only.
	if not big:
		# The Archivist says exactly what her bubble shows: one line per ordinary reveal.
		if n == 1:
			if right[0]: _archivist("Called it.", "arch_calledit")
			elif pick[0] == -1: _archivist("Too slow. No signature, no credit.", "arch_tooslow")
			else: _archivist("All talk.", "arch_alltalk")
		elif not someone_right:
			_archivist("Both of you. All talk.", "arch_both_wrong")
		else:
			var k := randi() % 3
			_archivist(ARCHIVIST_RIGHT[k], "arch_right_0%d" % (k + 1))
	if n == 1:
		if not has_match_context:
			sub_lbl.text = ("+%d   ·   Streak %d" % [_payout(answer) * _mult(0), streak[0]]) if right[0] else "Streak reset"
		var word := "CALLED IT" if right[0] else ("TOO SLOW" if pick[0] == -1 else "ALL TALK")
		_flash(word, (GOLD if any_long else GREEN) if right[0] else RED, REVEAL_SECONDS, true)
		_play(["sfx_stamp_slam_big"] if any_long else ["sfx_stamp_slam"])
	else:
		if not has_match_context:
			sub_lbl.text = "Both called it!" if right[0] and right[1] else ("Both all talk." if not someone_right else "Only one called it...")
	_update_huds()
	await get_tree().create_timer(REVEAL_SECONDS).timeout
	if generation != _round_generation: return
	if time_left <= 3.0: _end_round()   # too little time for a fair card: go straight to the finish
	else: _next_call()

func _end_round() -> void:
	var generation := _round_generation
	state = State.RESULTS
	results_ready = false   # ignore Start presses until the results have landed
	idle = -10.0
	# Beat 1: let the last line finish, then a clean "TIME!" with the music ducking out.
	while _vo and _vo.playing:
		await get_tree().process_frame
		if generation != _round_generation: return
	if generation != _round_generation: return
	_log("visual", "Round over beat", "music fades, TIME!")
	if _music: create_tween().tween_property(_music, "volume_db", -40.0, 0.8)
	if sfx.has("called") and sfx["called"].playing: create_tween().tween_property(sfx["called"], "volume_db", -40.0, 0.4)
	_sfx("tick", 0.8)
	_play(["caller_time"], caller_voice)
	_play(["sfx_buzzer"])
	await _flash("TIME!", RED, 1.2)
	if generation != _round_generation: return
	if sfx.has("called"): sfx["called"].stop(); sfx["called"].volume_db = 0.0
	if _music: _music.stop(); _music.volume_db = -8.0
	await get_tree().create_timer(0.3).timeout
	if generation != _round_generation: return
	_log("screen", "Results screen")
	_show_only(results_layer)
	if demo_banner: demo_banner.visible = false   # results footer needs the bottom edge
	var board := _load_board()
	_queue_initials(board)
	res_title.add_theme_color_override("font_color", GOLD)
	if players == 1:
		var top: bool = score[0] > 0 and (board.is_empty() or score[0] >= int(board[0]["score"]))
		var oracle: bool = top or score[0] >= ORACLE_SCORE   # solo Oracle card has to be earned
		res_title.text = "THE ORACLE!" if oracle else "ALL TALK AWARD"
		res_sub.text = "%d points   ·   best streak %d" % [score[0], best[0]]
		if top: res_sub.text += "   ·   NEW RECORD"
		elif not oracle: res_sub.text += "\nThe Oracle takes %d+." % ORACLE_SCORE
	else:
		if score[0] == score[1]:
			res_title.text = "DEAD EVEN!"
			res_sub.text = "%d  –  %d   ·   Both signed. Both proved it." % [score[0], score[1]]
		else:
			var w := 0 if score[0] > score[1] else 1
			res_title.text = "PLAYER %d IS THE ORACLE!" % (w + 1)
			res_title.add_theme_color_override("font_color", BLUE.lightened(0.3) if w == 0 else RED.lightened(0.2))
			res_sub.text = "%d  –  %d\nPlayer %d takes home the All Talk Award." % [score[0], score[1], 2 - w]
	res_board.text = "HALL OF RECORDS\n" + _leaderboard_text(false)
	res_board.visible = false   # Cards use the Hall of Records' center area.
	res_again.disabled = true
	var date_info: Dictionary = Time.get_date_dict_from_system()
	var month_names := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	var award_date := "%s %02d %d" % [month_names[date_info["month"] - 1], date_info["day"], date_info["year"]]
	var award_positions := [Vector2(550, 330), Vector2(950, 330)]
	if players == 1: award_positions[0] = Vector2(750, 330)
	var active_awards := []
	for p in players:
		var award := "THE ORACLE"
		var stamp_text := ""
		var stamp_color: Color = Color("2E9E4F")
		if players == 1:
			if res_title.text == "THE ORACLE!":
				stamp_text = "CALLED IT"
			else:
				award = "ALL TALK"; stamp_text = "ALL TALK"; stamp_color = Color("D63A3A")
		elif score[0] == score[1]:
			stamp_text = "DEAD EVEN"; stamp_color = Color("D63A3A")
		elif p == (0 if score[0] > score[1] else 1):
			stamp_text = "CALLED IT"
		else:
			award = "ALL TALK"; stamp_text = "ALL TALK"; stamp_color = Color("D63A3A")
		var award_card: Dictionary = award_cards[p]
		_configure_award_card(award_card, award, score[p], p, award_date, stamp_text, stamp_color, award_positions[p])
		active_awards.append(award_card)
	# Beat 2: fanfare + confetti with the title. Beat 3: one award line. Beat 4: results music.
	if not initials_queue.is_empty(): _begin_initials_entry()
	_play(["sfx_results_fanfare"])
	res_again.text = "PLAY AGAIN"
	confetti.position = size / 2
	confetti.amount = 300
	confetti.visible = true
	confetti.restart()
	_animate_award_cards(active_awards, generation)
	await get_tree().create_timer(1.4).timeout
	if generation != _round_generation or state != State.RESULTS: return
	while initials_active:
		await get_tree().process_frame
		if generation != _round_generation or state != State.RESULTS: return
	results_ready = true
	res_again.disabled = false
	await get_tree().create_timer(1.0).timeout   # award line lands on the fanfare's tail, not over its peak
	if generation != _round_generation or state != State.RESULTS: return
	_play(["arch_oracle"] if res_title.text.contains("ORACLE") else ["arch_alltalk_award"] if res_title.text.contains("ALL TALK") else ["arch_tie"] if res_title.text.contains("DEAD EVEN") else ["hype_again"])
	while _vo and _vo.playing:
		await get_tree().process_frame
		if generation != _round_generation or state != State.RESULTS: return
	if generation != _round_generation or state != State.RESULTS: return
	_music_to("music_results")
	_outro_after_results(generation)
	_log("visual", "Results title", res_title.text + " | " + res_sub.text)
	_log("visual", "Confetti", "300 particles")
	if auto and not demo:
		await get_tree().create_timer(4.0).timeout
		if generation != _round_generation or state != State.RESULTS: return
		auto_rounds += 1
		if auto_rounds < 2:   # bots play two rounds back to back (checks hosts alternate)
			_log("input", "Play again", "autoplay", "bots")
			_start_round(2)
			return
		_log("system", "Log end")
		_write_log()
		get_tree().quit()

# ---------- crew + fx ----------
func _say(bubble: Label, txt: String) -> void:
	_log("visual", "Speech bubble", txt, "Caller" if bubble == caller_bubble else ("Hype Man" if bubble == hype_bubble else "Archivist"), 2.65)
	bubble.text = txt
	bubble.visible = true
	bubble.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(bubble, "modulate:a", 1.0, 0.15)
	t.tween_interval(2.2)
	t.tween_property(bubble, "modulate:a", 0.0, 0.3)

func _hype(txt: String, cues := []) -> void:
	var fem := randi() % 2 == 1
	hype_img.texture = tex["hype_f"] if fem else tex["hype_m"]
	if cues.size() > 0: _play(cues, "f" if fem else "m")   # the voice matches the face
	_log("visual", "Hype Man slides in", "male" if hype_img.texture == tex["hype_m"] else "female", "Hype Man", 1.55)
	var t := create_tween()
	t.tween_property(hype_img, "position:x", 1480.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(1.1)
	t.tween_property(hype_img, "position:x", 1960.0, 0.25)
	_say(hype_bubble, txt)

func _hype_after(line: String, cues: Array) -> void:
	var generation := _round_generation
	await get_tree().create_timer(0.3).timeout
	if generation != _round_generation or (state != State.REVEAL and state != State.CALLING): return
	_hype(line, cues)

func _archivist(txt: String, cue := "") -> void:
	var fem := randi() % 2 == 1
	arch_img.texture = tex["archivist_f"] if fem else tex["archivist_m"]
	if cue != "": _play([cue], "f" if fem else "m")   # the voice matches the face
	_log("visual", "Archivist pops up", "male" if arch_img.texture == tex["archivist_m"] else "female", "Archivist", 1.55)
	var t := create_tween()
	t.tween_property(arch_img, "position:y", 760.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(1.1)
	t.tween_property(arch_img, "position:y", 1100.0, 0.25)
	_say(arch_bubble, txt)

func _stamp(l: Label, ok: bool) -> void:
	_play(["sfx_stamp_slam"])
	l.text = "CALLED IT" if ok else "ALL TALK"
	_log("visual", "Panel stamp", l.text, "P1" if l == panels[0]["stamp"] else "P2")
	l.add_theme_color_override("font_color", GREEN if ok else RED)
	l.visible = true
	l.pivot_offset = l.size / 2
	l.scale = Vector2(2.2, 2.2)
	create_tween().tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _flash(txt: String, col: Color, secs: float, stamp_style := false) -> void:
	var generation := _round_generation
	_log("visual", "Big center text", txt, "", secs)
	reveal_lbl.text = txt
	reveal_lbl.add_theme_color_override("font_color", col)
	reveal_lbl.rotation = -0.12 if stamp_style else 0.0
	reveal_lbl.visible = true
	reveal_lbl.pivot_offset = reveal_lbl.size / 2
	reveal_lbl.scale = Vector2(1.8, 1.8)
	reveal_lbl.modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(reveal_lbl, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(reveal_lbl, "modulate:a", 1.0, 0.1)
	await get_tree().create_timer(secs).timeout
	if generation != _round_generation: return
	reveal_lbl.visible = false

# Drop files named per the VO/SFX script into audio/vo, audio/sfx or audio/music; the game finds them by name.
var _cue_cache := {}
var _music: AudioStreamPlayer
var _vo: AudioStreamPlayer
func _cue(cue_name: String) -> AudioStream:
	if _cue_cache.has(cue_name): return _cue_cache[cue_name]
	var found: AudioStream = null
	for dir in ["vo", "sfx", "music"]:
		for ext in ["wav", "ogg", "mp3"]:
			var p := "res://audio/%s/%s.%s" % [dir, cue_name, ext]
			if ResourceLoader.exists(p):
				found = load(p); break
		if found: break
	_cue_cache[cue_name] = found
	return found

func _play(names: Array, voice := "") -> void:
	var opts := []
	for n in names:
		if voice != "f" and _cue(n): opts.append(n)
		if voice != "m" and _cue(n + "_f"): opts.append(n + "_f")   # female Crew takes
	if opts.is_empty() and voice != "": _play(names); return   # no take in that voice: fall back to either
	if opts.is_empty(): return
	var pick_name: String = opts[randi() % opts.size()]
	var is_vo := not pick_name.begins_with("sfx_")
	var cut := ""
	if is_vo and _vo and _vo.playing: cut = " (cuts off previous line)"
	_log("audio", ("VO " if is_vo else "SFX ") + pick_name, cut.strip_edges(), "voice channel" if is_vo else "sfx", _cue(pick_name).get_length())
	if not pick_name.begins_with("sfx_"):
		# One voice channel: a new Crew line cuts off the previous one, so voices never stack.
		if not _vo:
			_vo = AudioStreamPlayer.new(); add_child(_vo)
		_vo.stream = _cue(pick_name)
		_vo.play()
		return
	var pl := AudioStreamPlayer.new()
	pl.stream = _cue(pick_name)
	add_child(pl)
	pl.finished.connect(pl.queue_free)
	pl.play()

func _music_to(track: String) -> void:
	var st := _cue(track)
	if not _music:
		_music = AudioStreamPlayer.new(); _music.volume_db = -8.0; add_child(_music)
	if st == null or (_music.stream == st and _music.playing): return
	if st is AudioStreamOggVorbis: st.loop = track != "music_results"
	_music.stream = st
	_music.play()
	_log("audio", "Music " + track, "", "music", st.get_length())

func _sfx(cue: String, pitch := 1.0) -> void:
	if sfx.has(cue):
		_log("audio", "SFX " + cue, "pitch %.2f" % pitch, "sfx", sfx[cue].stream.get_length())
		sfx[cue].pitch_scale = pitch
		sfx[cue].play()

func _update_huds() -> void:
	for p in 2:
		var pips: Array = panels[p]["pips"]
		for i in pips.size():
			var col := GOLD if i >= 6 else (GREEN if i >= 3 else CYAN)
			pips[i].bg_color = col if i < streak[p] else Color(1, 1, 1, 0.1)

func _process(delta: float) -> void:
	if shake > 0.0:
		position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
		shake = max(shake - delta * 60.0, 0.0)
		if shake == 0.0: position = Vector2.ZERO
	var pv = bg_mat.get_shader_parameter("pulse")
	var pulse: float = pv if pv != null else 0.0
	if pulse > 0.0: bg_mat.set_shader_parameter("pulse", max(pulse - delta * 2.0, 0.0))
	if state == State.TITLE:
		var s := 1.0 + sin(Time.get_ticks_msec() / 300.0) * 0.03
		for b in [btn_1p, btn_2p]:
			b.pivot_offset = b.size / 2
			b.scale = Vector2(s, s)
		title_logo.pivot_offset = title_logo.size / 2
		title_logo.rotation = sin(Time.get_ticks_msec() / 700.0) * 0.02
		idle += delta
		if idle > 30.0: _run_splash(true)   # attract loop
	if state == State.RESULTS:
		if initials_active:
			initials_idle += delta
			if initials_idle >= INITIALS_TIMEOUT: _confirm_initials()
		else:
			idle += delta
			if idle > 20.0: _play_bumper()   # results -> Hoopla Hoorah video bumper -> title
	if state != State.CALLING and state != State.REVEAL: return
	for p in players:
		shown[p] = move_toward(shown[p], score[p], max(delta * 1200.0, (score[p] - shown[p]) * delta * 8.0))
		panels[p]["score"].text = "%d" % int(shown[p])
	var was := time_left
	time_left -= delta
	if was > 10.0 and time_left <= 10.0:
		_play(["sfx_final10_alarm"])
		if not (_vo and _vo.playing): _play(["caller_final10"], caller_voice)
	if players == 1:
		clock_lbl.text = "%d  ·  x%d  ·  %ds" % [int(shown[0]), _mult(0), ceili(max(time_left, 0.0))]
		clock_lbl.size = Vector2(700, 90); clock_lbl.position.x = 610
	else:
		clock_lbl.text = "%ds" % ceili(max(time_left, 0.0))
		clock_lbl.size = Vector2(300, 90); clock_lbl.position.x = 810
	clock_lbl.add_theme_color_override("font_color", RED if time_left < 10.0 else CYAN)
	if state == State.CALLING:
		call_left -= delta
		var lim := CALL_SECONDS if players == 1 else VS_CALL_SECONDS
		var f := clampf(call_left / lim, 0.0, 1.0)
		timer_bar.value = f * 100.0
		timer_fill.bg_color = RED.lerp(GREEN, f)
		if call_left <= 0.0:
			for p in players:
				if pick[p] == -1: _log("input", "Player %d timed out" % (p + 1), "", "P%d" % (p + 1))
			_reveal()

# ---------- records ----------
func _queue_initials(board: Array) -> void:
	initials_queue.clear()
	if auto or demo: return
	var ranked := board.duplicate(true)
	for p in players:
		ranked.append({"name": "AAA", "score": score[p], "_player": p})
	ranked = _sort_records(ranked)
	for p in players:
		for i in mini(5, ranked.size()):
			if int(ranked[i].get("_player", -1)) == p:
				initials_queue.append({"player": p, "score": score[p]})
				break

func _sort_records(records: Array) -> Array:
	var sorted: Array = []
	# Insert after ties so existing records stay first, followed by P1 then P2.
	for record in records:
		var index := 0
		while index < sorted.size() and int(sorted[index]["score"]) >= int(record["score"]): index += 1
		sorted.insert(index, record)
	return sorted

func _record_name(value) -> String:
	var name := str(value).to_upper()
	if name == "---": return name
	if name.length() != 3: return "---"
	for i in 3:
		var letter := name.unicode_at(i)
		if letter < 65 or letter > 90: return "---"
	return name

func _load_board() -> Array:
	if not FileAccess.file_exists(SAVE_PATH): return []
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not (data is Array): return []
	var records: Array = []
	for entry in data:
		var record_score = null
		var record_name := "---"
		if entry is Dictionary:
			record_score = entry.get("score", null)
			record_name = _record_name(entry.get("name", "---"))
		elif typeof(entry) == TYPE_INT or typeof(entry) == TYPE_FLOAT:
			record_score = entry
		if typeof(record_score) != TYPE_INT and typeof(record_score) != TYPE_FLOAT: continue
		records.append({"name": record_name, "score": int(record_score)})
	return _sort_records(records).slice(0, 5)

func _save_board(b: Array) -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not f: return
	var records: Array = []
	for entry in _sort_records(b):
		if records.size() >= 5: break
		records.append({"name": _record_name(entry.get("name", "---")), "score": int(entry.get("score", 0))})
	f.store_string(JSON.stringify(records))

func _leaderboard_text(with_header := true) -> String:
	var b := _load_board()
	if with_header: b = b.slice(0, 3)
	if b.is_empty(): return "No records yet — be the first Oracle!"
	var s := "HALL OF RECORDS\n" if with_header else ""
	for i in b.size(): s += "%d.  %s   %d\n" % [i + 1, b[i]["name"], int(b[i]["score"])]
	return s


# ---------- playtest telemetry + autoplay (drop an empty file at res://data_local/autoplay.flag to enable) ----------
var auto := false
var auto_rounds := 0
var _log_rows: Array = []
var _t0 := 0
var _call_t0 := 0
func _log(cat: String, event: String, detail := "", who := "", dur := 0.0) -> void:
	if demo:
		if event == "Demo start" or event == "Demo interrupted": print("[demo] " + event)
		return
	if not auto: return
	var st: String = State.keys()[state]
	_log_rows.append([Time.get_ticks_msec() - _t0, st, round_no, snappedf(time_left, 0.01) if state in [State.CALLING, State.REVEAL] else "", cat, who, event, detail, snappedf(dur, 0.01) if dur > 0.0 else ""])
func _csv(v) -> String:
	var t := str(v).replace("\n", " / ")
	if t.contains(",") or t.contains("\"") : t = "\"" + t.replace("\"", "\"\"") + "\""
	return t
func _write_log() -> void:
	if not auto or demo: return
	var out := "t_ms,state,call_no,round_clock_s,category,who,event,detail,duration_s\n"
	for r in _log_rows:
		var cells := []
		for c in r: cells.append(_csv(c))
		out += ",".join(cells) + "\n"
	for path in ["res://data_local/playtest_log.csv", "user://playtest_log.csv"]:
		var f := FileAccess.open(path, FileAccess.WRITE)
		if f: f.store_string(out); f.close()
func _bot_play(this_call: int) -> void:
	for p in players:
		_bot_one(p, this_call)
func _bot_one(p: int, this_call: int) -> void:
	var generation := _round_generation
	var lim := CALL_SECONDS if players == 1 else VS_CALL_SECONDS
	var delay := randf_range(0.5, lim + 1.0)      # sometimes too slow on purpose
	await get_tree().create_timer(delay).timeout
	if generation != _round_generation or state != State.CALLING or round_no != this_call or pick[p] != -1: return
	var fav := 0 if current[3] >= 0.5 else 1
	var choice := fav if randf() < 0.65 else 1 - fav
	_log("input", "Player %d locks" % (p + 1), "%s (%d%% odds) after %.2fs" % [current[1 + choice], int(round(_chance(choice) * 100)), (Time.get_ticks_msec() - _call_t0) / 1000.0], "P%d" % (p + 1))
	_lock(p, choice)


# ---------- Hoopla Hoorah video bumper (after results, before the attract loop) ----------
var _bumper: VideoStreamPlayer
func _play_bumper() -> void:
	if state != State.RESULTS: return
	if demo:
		demo = false
		_stop_demo_banner()
	var vs = load("res://video/hh_bumper.ogv")
	if vs == null or auto:
		_show_title(); return
	state = State.BUMPER
	if _music: _music.stop()
	if not _bumper:
		_bumper = VideoStreamPlayer.new()
		_bumper.set_anchors_preset(Control.PRESET_FULL_RECT)
		_bumper.expand = true
		var black := ColorRect.new(); black.color = Color.BLACK; black.set_anchors_preset(Control.PRESET_FULL_RECT)
		black.name = "bumper_bg"; add_child(black); black.add_child(_bumper)
		_bumper.finished.connect(_end_bumper)
	_bumper.get_parent().visible = true
	_bumper.stream = vs
	_bumper.play()
	_log("screen", "Hoopla Hoorah bumper")
func _end_bumper() -> void:
	if state != State.BUMPER: return
	if _bumper:
		_bumper.stop(); _bumper.get_parent().visible = false
	_show_title()

# After the results jingle, a looping outro bed keeps the audio alive until the bumper or the next round.
func _outro_after_results(generation: int) -> void:
	if not _music: return
	await _music.finished
	if generation == _round_generation and state == State.RESULTS:
		_music_to("music_outro")
