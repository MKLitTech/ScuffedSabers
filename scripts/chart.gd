class_name Chart
extends RefCounted
## Game rules with no scene nodes: swing directions, hit tests, scoring, difficulty tables.
## Kept separate so it can be unit tested without a headset.

const LANES := [-0.75, -0.25, 0.25, 0.75]
const ROWS := [0.95, 1.4, 1.85]
const BLOCK := 0.44
const HIT_RADIUS := 0.34
const MIN_SWING := 1.2
const SABER_LEN := 1.0
const HIT_Z := -0.8
const SPAWN_Z := -30.0
const LEAD := 4.5            # seconds between pressing play and the music starting
const HEALTH_START := 60.0
const HIT_GAIN := 3.0

const DIFF_KEYS := ["easy", "normal", "hard", "expert"]
const DIFFS := {
	"easy":   {"label": "EASY",   "color": Color("2fbf71"), "speed": 7.0,  "miss": 6.0,  "bad": 8.0},
	"normal": {"label": "NORMAL", "color": Color("2f86e0"), "speed": 8.0,  "miss": 8.0,  "bad": 10.0},
	"hard":   {"label": "HARD",   "color": Color("e8962a"), "speed": 9.5,  "miss": 9.0,  "bad": 11.0},
	"expert": {"label": "EXPERT", "color": Color("e0324f"), "speed": 11.0, "miss": 10.0, "bad": 12.0},
}

# Cut directions as the player sees them (x = right, y = up). 8 = any direction (dot).
# 0 up, 1 down, 2 left, 3 right, 4 up-left, 5 up-right, 6 down-left, 7 down-right
const DIRV := [
	Vector2(0, 1), Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0),
	Vector2(-0.7071, 0.7071), Vector2(0.7071, 0.7071), Vector2(-0.7071, -0.7071), Vector2(0.7071, -0.7071),
]
# Rotation of the (down-pointing) arrow picture for each direction
const DIRROT := [PI, 0.0, -PI / 2.0, PI / 2.0, -3.0 * PI / 4.0, 3.0 * PI / 4.0, -PI / 4.0, PI / 4.0]


static func hash01(v: float) -> float:
	var t: int = (int(floor(v)) * 0x9E3779B1) & 0xFFFFFFFF
	t ^= t >> 15
	t = (t * 0x85EBCA6B) & 0xFFFFFFFF
	t ^= t >> 13
	return float(t & 0xFFFFFFFF) / 4294967296.0


## Turn the [t, hand(0=L,1=R), lane, row] arrays from a song map into note dictionaries.
static func notes_from_map(raw: Array, height_off: float) -> Array:
	var out: Array = []
	for a in raw:
		var lane: int = clampi(int(a[2]), 0, 3)
		var row: int = clampi(int(a[3]), 0, 2)
		out.append({
			"t": float(a[0]), "h": "R" if int(a[1]) == 1 else "L", "lane": lane, "row": row,
			"x": LANES[lane], "y": ROWS[row] + height_off, "dir": 8,
			"done": false, "node": null, "bad_since": -1.0,
		})
	return out


## Give every block a cut direction: mostly alternating down / up per hand (like a real swing).
## Harder levels add diagonals and sideways cuts.
static func assign_dirs(notes: Array, diff: String) -> void:
	var diag: float = {"easy": 0.0, "normal": 0.12, "hard": 0.3, "expert": 0.4}[diff]
	var side: float = {"easy": 0.0, "normal": 0.06, "hard": 0.12, "expert": 0.18}[diff]
	var vert := {"L": "", "R": ""}
	var t_last := {"L": -9.0, "R": -9.0}
	for n in notes:
		var h: String = n["h"]
		var r1 := hash01(float(n["t"]) * 977.0 + (1.0 if h == "L" else 2.0))
		var r2 := hash01(float(n["t"]) * 1543.0 + 7.0)
		var v: String
		if vert[h] == "" or float(n["t"]) - float(t_last[h]) > 1.4:
			v = "down"
		else:
			v = "up" if vert[h] == "down" else "down"
		t_last[h] = float(n["t"])
		if r1 < side:
			n["dir"] = 2 if r2 < 0.5 else 3
			continue
		if r1 < side + diag:
			var out_sign := -1 if h == "L" else 1
			var sgn := out_sign if r2 < 0.7 else -out_sign
			if v == "down":
				n["dir"] = 6 if sgn < 0 else 7
			else:
				n["dir"] = 4 if sgn < 0 else 5
		else:
			n["dir"] = 1 if v == "down" else 0
		vert[h] = v


static func set_all_any(notes: Array) -> void:
	for n in notes:
		n["dir"] = 8


## Only one controller: it plays every block (one at a time, in its own color).
static func solo_filter(notes: Array, hand: String, rng: RandomNumberGenerator, height_off: float) -> Array:
	var seen := {}
	var out: Array = []
	var pick := [0, 1, 1, 2, 2, 3]
	for n in notes:
		var key := snappedf(float(n["t"]), 0.0001)
		if seen.has(key):
			continue
		seen[key] = true
		n["h"] = hand
		n["lane"] = pick[rng.randi() % pick.size()]
		n["x"] = LANES[n["lane"]]
		n["y"] = ROWS[n["row"]] + height_off
		out.append(n)
	return out


## Is the saber moving (roughly, within 60 degrees of) the block's arrow direction?
static func dir_ok(vel: Vector3, d: int) -> bool:
	if d == 8:
		return true
	var m := Vector2(vel.x, vel.y).length()
	if m < 0.8:
		return false
	return (vel.x * DIRV[d].x + vel.y * DIRV[d].y) / m >= 0.5


static func seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	return Geometry3D.get_closest_point_to_segment(p, a, b).distance_to(p)


static func multiplier(combo: int) -> int:
	return 1 + mini(3, floori(combo / 8.0))


static func hit_score(combo: int) -> int:
	return 100 * multiplier(combo)
