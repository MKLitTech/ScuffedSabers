extends SceneTree
## Plays the real game headless: menus via the pointer, a real song, swings, pause, fail and the modes.
## Run: godot --headless --path . --script tests/test_flow.gd

var fails := 0
var main: Node3D
var hands: Hands
var menu: Menu
var game: Game


func ok(c: bool, m: String) -> void:
	print(("PASS " if c else "FAIL ") + m)
	if not c:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await process_frame


func px_world(px: Vector2) -> Vector3:
	return menu.to_global(Vector3((px.x / Menu.W - 0.5) * Menu.PANEL_W, (0.5 - px.y / Menu.H) * Menu.PANEL_H, 0))


## point a controller at a spot on the menu panel and pull the trigger, like a person would
func click(h: String, px: Vector2) -> void:
	var n: Node3D = hands.nodes[h]
	n.look_at(px_world(px), Vector3.UP)
	await frames(3)
	hands.trigger_changed.emit(h, true)
	await frames(2)
	hands.trigger_changed.emit(h, false)
	await frames(3)


func park_hands() -> void:
	hands.nodes["L"].position = Vector3(-0.2, 1.3, -0.3)
	hands.nodes["R"].position = Vector3(0.2, 1.3, -0.3)
	hands.nodes["L"].rotation = Vector3.ZERO
	hands.nodes["R"].rotation = Vector3.ZERO


## step the game by hand (fixed clock) so results do not depend on this machine's speed
func step(n: int, dt := 1.0 / 60.0) -> void:
	for i in n:
		game.clock += dt
		hands.update(dt)
		game._process(dt)


func swing_through(n: Dictionary, wrong := false) -> void:
	var h: String = n["h"]
	var d: int = n["dir"]
	var v: Vector2 = Vector2(0, -1) if d == 8 else Chart.DIRV[d]
	if wrong:
		v = -v
	var node: Node3D = n["node"]
	for k in 14:
		if n["done"] or not game.active:
			break
		var z := node.position.z + 0.45
		hands.nodes[h].position = Vector3(n["x"] + v.x * (k - 7) * 0.05, n["y"] + v.y * (k - 7) * 0.05, z)
		step(1)


## start the first song, with the given controllers connected at launch; then take over the clock
func start_song(l_on := true, r_on := true, hands_off_after := false) -> void:
	main.set_process(false)
	hands.nodes["L"].set_meta("online", l_on)
	hands.nodes["R"].set_meta("online", r_on)
	hands.update(1.0 / 60.0)
	await main._launch(main.library[0])
	game.set_process(false)
	game.manual = true
	game.clock = -Chart.LEAD
	if hands_off_after:
		hands.nodes["L"].set_meta("online", false)
		hands.nodes["R"].set_meta("online", false)
	hands.update(1.0 / 60.0)


func find_block(need_arrow: bool) -> Dictionary:
	for i in 1500:
		game.health = 100.0
		for n in game.live:
			if n["done"] or n["node"] == null:
				continue
			var z: float = (n["node"] as Node3D).position.z
			if (not need_arrow or n["dir"] != 8) and z > -2.4 and z < -1.8:
				return n
		step(1)
	return {}


func play_until(max_steps: int, stop_when: Callable) -> void:
	var i := 0
	while i < max_steps and game.active and not stop_when.call():
		i += 1
		step(1)


func _initialize() -> void:
	main = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await frames(4)
	hands = main.hands
	menu = main.menu
	game = main.game
	ok(main.library.size() >= 1 and main.library[0]["title"] == "The Unknown", "library finds the bundled demo song: %s" % str(main.library.map(func(e): return e["title"])))
	ok(main.library[0]["counts"]["hard"] == 217 and main.library[0]["counts"]["expert"] == 256, "with its own maps for every difficulty: %s" % str(main.library[0]["counts"]))
	ok(main.state == "menu", "opens straight on the main menu")

	# ---- menus through the pointer ----
	hands.nodes["L"].set_meta("online", false)
	hands.nodes["R"].set_meta("online", false)
	await frames(3)
	ok(menu._start_btn.disabled, "START is greyed out with no controller connected")
	await click("R", Vector2(512, 300))
	ok(main.state == "menu", "clicking START without a controller does nothing")
	hands.nodes["L"].set_meta("online", true)
	hands.nodes["R"].set_meta("online", true)
	await frames(3)
	ok(not menu._start_btn.disabled, "START turns on when a controller connects")
	await click("R", Vector2(512, 300))
	ok(main.state == "height", "pointing at START and pulling the trigger opens the height screen (got %s)" % main.state)
	await click("R", Vector2(150, 190))
	ok(main.settings.height > 0.1, "clicking the slider high raises the blocks: %.2f" % main.settings.height)
	await click("R", Vector2(150, 420))
	ok(main.settings.height < -0.1, "clicking it low lowers them: %.2f" % main.settings.height)
	await click("L", Vector2(790, 518))
	ok(main.state == "select", "CONTINUE opens the song list (got %s)" % main.state)
	await click("L", Vector2(638, 90))
	ok(main.settings.diff == "hard", "pick HARD")
	await click("L", Vector2(500, 178))
	await frames(4)
	ok(main.state == "play" and game.active, "tapping the song starts it (state %s)" % main.state)
	ok(game.template.size() == 217, "it plays its own HARD map: %d blocks" % game.template.size())
	ok(game.template.all(func(n): return n["dir"] >= 0 and n["dir"] <= 7), "every block has an arrow")
	ok(game.solo == false, "two controllers means normal play")
	ok(absf(float(game.template[0]["y"]) - (float(Chart.ROWS[game.template[0]["row"]]) + main.settings.height)) < 1e-6, "block height follows the slider setting")

	# ---- gameplay with a fixed clock ----
	main.set_process(false)
	game.set_process(false)
	game.manual = true
	game.clock = -Chart.LEAD
	park_hands()
	hands.update(1.0 / 60.0)
	step(60 * 5)
	ok(game.live.size() > 0, "blocks fly toward you (%d live)" % game.live.size())
	var target: Dictionary = find_block(false)
	ok(not target.is_empty(), "found a block approaching")
	var h0 := game.hits
	swing_through(target)
	ok(game.hits == h0 + 1 and game.combo >= 1, "swinging the right saber the right way scores a hit (hits %d, combo %d, score %d)" % [game.hits, game.combo, game.score])
	park_hands()
	# a swing the wrong way is a bad cut
	var target2: Dictionary = find_block(true)
	ok(not target2.is_empty(), "found a second block approaching")
	game.health = 100.0
	var combo_before := game.combo
	var health_before := game.health
	var miss_before := game.misses
	swing_through(target2, true)
	ok(game.misses > miss_before and game.combo == 0 and game.health < health_before, "a swing against the arrow is a bad cut (combo reset, health %.0f -> %.0f)" % [health_before, game.health])
	ok(combo_before >= 0, "combo before the bad cut was %d" % combo_before)
	park_hands()

	# ---- pause / resume ----
	main._on_face("R")
	ok(main.state == "paused" and game.paused and menu.current == "paused", "a face button pauses and shows the pause menu")
	await frames(2)
	main._on_face("L")
	ok(main.state == "play" and not game.paused, "pressing it again resumes")
	game.set_process(false)

	# ---- running out of health ----
	hands.nodes["L"].set_meta("online", false)
	hands.nodes["R"].set_meta("online", false)
	hands.update(1.0 / 60.0)
	play_until(60 * 200, func(): return false)
	ok(not game.active and game.failed and main.state == "end", "missing blocks drains health until the song ends in FAILED (health %.0f, state %s)" % [game.health, main.state])
	ok(menu._end_title.text == "FAILED" and menu._end_body.text.contains("The Unknown"), "the end screen says FAILED and shows the results")
	main._on_action("end_back", null)
	ok(main.state == "select", "BACK TO SONGS returns to the list")

	# ---- no fail: plays to the end no matter what ----
	main._on_action("mode", {"key": "nofail", "on": true})
	await start_song(true, true, true)
	play_until(60 * 200, func(): return false)
	ok(not game.active and not game.failed and game.misses > 20 and is_equal_approx(game.health, Chart.HEALTH_START), "no fail: the whole song plays out after missing %d blocks, health untouched" % game.misses)
	ok(menu._end_title.text == "SONG COMPLETE", "and it ends as SONG COMPLETE")
	main._on_action("end_back", null)

	# ---- loop (+ no fail = endless) ----
	main._on_action("mode", {"key": "loop", "on": true})
	await start_song(true, true, true)
	play_until(60 * 400, func(): return false)
	ok(game.active and game.clock > game.loop_len * 2.0, "loop + no fail keeps going past the end of the song (t = %.0fs, song %.0fs)" % [game.clock, game.loop_len])
	ok(game.cycles >= 3 and game.loop_idx >= 3, "the song repeats (cycles %d, loop %d)" % [game.cycles, game.loop_idx])
	ok(game.notes.size() < game.template.size() * 3, "old blocks are dropped so memory stays small (%d queued)" % game.notes.size())
	ok(game.live.size() < 60, "only a handful of blocks exist at once (%d)" % game.live.size())
	main._quit_to_menu()
	ok(main.state == "select" and not game.active and game.live.is_empty(), "QUIT leaves the loop and clears the blocks")

	# ---- loop alone ends by failing ----
	main._on_action("mode", {"key": "nofail", "on": false})
	await start_song(true, true, true)
	play_until(60 * 600, func(): return false)
	ok(game.failed and main.state == "end", "loop without no fail ends when health runs out")
	main._on_action("end_back", null)

	# ---- no arrows ----
	main._on_action("mode", {"key": "loop", "on": false})
	main._on_action("mode", {"key": "noarrows", "on": true})
	await start_song(true, true, false)
	ok(game.template.all(func(n): return n["dir"] == 8), "no arrows: every block is a plain dot block")
	game.stop()
	main._show("select")

	# ---- solo: one controller ----
	main._on_action("mode", {"key": "noarrows", "on": false})
	await start_song(true, false, false)
	var times := {}
	var dup := false
	for n in game.template:
		if times.has(snappedf(float(n["t"]), 0.0001)):
			dup = true
		times[snappedf(float(n["t"]), 0.0001)] = true
	ok(game.solo and not dup and game.template.all(func(n): return n["h"] == "L"), "one controller: solo mode, one block at a time, all for that hand (%d blocks)" % game.template.size())
	game.stop()

	# ---- settings are remembered ----
	var s2 := Settings.new()
	s2.load_from_disk()
	ok(s2.diff == "hard" and absf(s2.height - main.settings.height) < 1e-6, "difficulty and height are saved (%s, %.2f)" % [s2.diff, s2.height])

	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)
