extends SceneTree
## Run: godot --headless --path . --script tests/test_chart.gd

var fails := 0

func ok(c: bool, m: String) -> void:
	print(("PASS " if c else "FAIL ") + m)
	if not c:
		fails += 1

func _init() -> void:
	# swing directions
	ok(Chart.dir_ok(Vector3(0, -2, 0), 1) and not Chart.dir_ok(Vector3(0, -2, 0), 0), "down swing hits a down arrow, not an up arrow")
	ok(Chart.dir_ok(Vector3(0, 2, 0), 0) and not Chart.dir_ok(Vector3(0, 2, 0), 1), "up swing hits an up arrow, not a down arrow")
	ok(Chart.dir_ok(Vector3(-2, 0, 0), 2) and Chart.dir_ok(Vector3(2, 0, 0), 3) and not Chart.dir_ok(Vector3(2, 0, 0), 2), "left / right arrows")
	ok(Chart.dir_ok(Vector3(1.5, -1.5, 0), 7) and not Chart.dir_ok(Vector3(-1.5, -1.5, 0), 7) and Chart.dir_ok(Vector3(-1.5, 1.5, 0), 4), "diagonal arrows")
	ok(not Chart.dir_ok(Vector3(0, -2, 0), 2), "perpendicular swing is wrong")
	ok(not Chart.dir_ok(Vector3(0.1, 0.1, 0), 1), "too slow does not count")
	ok(Chart.dir_ok(Vector3.ZERO, 8), "dot block accepts any direction")
	ok(Chart.dir_ok(Vector3(1.6, -1.0, 0), 1) and not Chart.dir_ok(Vector3(2.0, -1.0, 0), 1), "about 60 degrees of tolerance")
	# arrow assignment
	var fake: Array = []
	for i in 60:
		fake.append({"t": 2.0 + i * 0.6, "h": "R" if i % 2 == 1 else "L", "dir": 8})
	Chart.assign_dirs(fake, "expert")
	var kinds := {}
	for n in fake:
		kinds[n["dir"]] = true
	ok(fake.all(func(n): return n["dir"] >= 0 and n["dir"] <= 7), "every block gets an arrow")
	ok(kinds.size() >= 4, "expert uses a variety of directions: %s" % str(kinds.keys()))
	var easy: Array = []
	for i in 40:
		easy.append({"t": 2.0 + i * 0.6, "h": "L", "dir": 8})
	Chart.assign_dirs(easy, "easy")
	ok(easy.all(func(n): return n["dir"] <= 1), "easy only uses up and down cuts")
	var alt := true
	for i in range(1, easy.size()):
		if easy[i]["dir"] == easy[i - 1]["dir"]:
			alt = false
	ok(alt, "the same hand alternates down / up")
	# geometry
	ok(absf(Chart.seg_dist(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(1, 0, 0)) - 1.0) < 1e-5, "distance to a saber segment")
	ok(Chart.multiplier(0) == 1 and Chart.multiplier(8) == 2 and Chart.multiplier(24) == 4 and Chart.multiplier(100) == 4, "multiplier steps up every 8 hits, max x4")
	ok(Chart.hit_score(0) == 100 and Chart.hit_score(24) == 400, "score per hit")
	# block spacing so bigger blocks never overlap
	var lane_gap := 9.0
	for i in range(1, Chart.LANES.size()):
		lane_gap = minf(lane_gap, Chart.LANES[i] - Chart.LANES[i - 1])
	var row_gap := 9.0
	for i in range(1, Chart.ROWS.size()):
		row_gap = minf(row_gap, Chart.ROWS[i] - Chart.ROWS[i - 1])
	ok(lane_gap > Chart.BLOCK and row_gap > Chart.BLOCK - 0.001, "lanes and rows are spaced wider than a block")
	# solo mode
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var base := Chart.notes_from_map([[1.0, 0, 1, 1], [1.0, 1, 2, 1], [2.0, 1, 2, 0]], 0.0)
	var solo := Chart.solo_filter(base, "R", rng, 0.0)
	ok(solo.size() == 2 and solo.all(func(n): return n["h"] == "R"), "solo mode: one block at a time, all for one hand")
	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)
