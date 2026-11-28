class_name Library
extends RefCounted
## Finds songs. Each song is a map file (json) next to an audio file with the same name.
##   res://songs/   songs that come with the game (map files end in .songmap)
##   user://songs/  songs you add (map files end in .json, audio is .mp3 or .ogg)

const BUNDLED_DIR := "res://songs/"
const USER_DIR := "user://songs/"


static func scan() -> Array:
	DirAccess.make_dir_recursive_absolute(USER_DIR)
	var out: Array = []
	for dir in [BUNDLED_DIR, USER_DIR]:
		var d := DirAccess.open(dir)
		if d == null:
			continue
		var bundled: bool = dir == BUNDLED_DIR
		for f in d.get_files():
			if not (f.ends_with(".songmap") if bundled else f.ends_with(".json")):
				continue
			var meta := read_map(dir + f)
			if meta.is_empty() or not meta.has("diffs"):
				continue
			var counts := {}
			for k in Chart.DIFF_KEYS:
				counts[k] = int(meta["diffs"][k]["notes"].size()) if meta["diffs"].has(k) else 0
			var id := f.get_basename()
			out.append({
				"id": id, "title": str(meta.get("title", id)), "ext": str(meta.get("ext", "mp3")),
				"bpm": int(meta.get("bpm", 0)), "duration": float(meta.get("duration", 0.0)),
				"counts": counts, "dir": dir, "file": dir + f, "bundled": bundled,
			})
	out.sort_custom(func(a, b): return String(a["title"]).naturalnocasecmp_to(String(b["title"])) < 0)
	return out


static func read_map(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(text)
	return parsed if parsed is Dictionary else {}


static func load_audio(e: Dictionary) -> AudioStream:
	var path: String = String(e["dir"]) + String(e["id"]) + "." + String(e["ext"])
	if e["bundled"]:
		return load(path) as AudioStream
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return null
	match String(e["ext"]):
		"mp3":
			var s := AudioStreamMP3.new()
			s.data = bytes
			return s
		"ogg":
			return AudioStreamOggVorbis.load_from_buffer(bytes)
	return null
