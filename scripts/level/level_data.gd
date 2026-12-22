class_name LevelData
extends RefCounted

## A whole level: named rooms joined by doors. Saved as readable JSON.

const FORMAT := 2
const USER_DIR := "user://levels"

var id := ""
var title := "Untitled"
var author := ""
var theme := "grass"
var music := ""            ## empty = the theme's own track
var start_room := "main"
var rooms: Array[RoomData] = []
var path := ""

static func blank(level_title: String = "My Level") -> LevelData:
	var l := LevelData.new()
	l.id = "level_%d" % (Time.get_unix_time_from_system() as int)
	l.title = level_title
	var r := RoomData.create("main", 24, 24)
	r.title = "Main"
	for y in range(8, 16):
		for x in range(4, 20):
			r.put(x, y, 1, Tiles.GROUND)
	r.objects.append({"t": "start", "x": 6, "y": 11})
	r.objects.append({"t": "goal", "x": 17, "y": 11})
	l.rooms.append(r)
	return l

func room(room_id: String) -> RoomData:
	for r in rooms:
		if r.id == room_id:
			return r
	return null

func first_room() -> RoomData:
	for r in rooms:
		for o in r.objects:
			if o["t"] == "start":
				return r
	return room(start_room) if room(start_room) else rooms[0]

func count(type: String) -> int:
	var n := 0
	for r in rooms:
		for o in r.objects:
			if o["t"] == type:
				n += 1
	return n

## Every door shares its pair number with exactly one partner.
func door_partner(from_room: String, door: Dictionary) -> Dictionary:
	for r in rooms:
		for o in r.objects:
			if o["t"] == "door" and int(o.get("pair", 1)) == int(door.get("pair", 1)):
				if r.id != from_room or o["x"] != door["x"] or o["y"] != door["y"]:
					return {"room": r.id, "door": o}
	return {}

## Plain-language problems that would stop a level from being finished.
func problems() -> Array[String]:
	var out: Array[String] = []
	if count("start") == 0:
		out.append("Place a START flag so Helio knows where to begin.")
	if count("goal") == 0 and count("boss") == 0:
		out.append("Place a GOAL ring so the level can be finished.")
	var pairs := {}
	var locks := 0
	for r in rooms:
		for o in r.objects:
			if o["t"] == "door":
				var p := int(o.get("pair", 1))
				pairs[p] = int(pairs.get(p, 0)) + 1
				if bool(o.get("locked", false)):
					locks += 1
	for p: int in pairs:
		if pairs[p] == 1:
			out.append("Door %d has no partner. Place a second door %d." % [p, p])
		elif pairs[p] > 2:
			out.append("Door %d is used %d times. Each number joins two doors." % [p, pairs[p]])
	if locks > count("key"):
		out.append("%d locked door(s) but only %d key(s)." % [locks, count("key")])
	return out

func to_dict() -> Dictionary:
	var rs: Array = []
	for r in rooms:
		rs.append(r.to_dict())
	return {"format": FORMAT, "id": id, "title": title, "author": author, "theme": theme, "music": music, "start_room": start_room, "rooms": rs}

static func from_dict(d: Dictionary) -> LevelData:
	if int(d.get("format", 0)) != FORMAT:
		return null
	var l := LevelData.new()
	l.id = str(d.get("id", "level"))
	l.title = str(d.get("title", "Untitled"))
	l.author = str(d.get("author", ""))
	l.theme = str(d.get("theme", "grass"))
	l.music = str(d.get("music", ""))
	l.start_room = str(d.get("start_room", "main"))
	for r: Variant in d.get("rooms", []):
		if r is Dictionary:
			l.rooms.append(RoomData.from_dict(r))
	return l if not l.rooms.is_empty() else null

static func load_file(file_path: String) -> LevelData:
	var text := FileAccess.get_file_as_string(file_path)
	if text == "":
		push_error("Level file missing or empty: " + file_path)
		return null
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		push_error("Level file is not valid JSON: " + file_path)
		return null
	var l := from_dict(parsed)
	if l:
		l.path = file_path
	else:
		push_error("Level file has an unsupported format: " + file_path)
	return l

func save_file(file_path: String) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(file_path.get_base_dir()))
	var f := FileAccess.open(file_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(_pretty(to_dict()))
	f.close()
	path = file_path
	return true

## Compact but diff-friendly JSON: one grid row or object per line.
static func _pretty(d: Dictionary) -> String:
	var s := "{\n"
	for k: String in ["format", "id", "title", "author", "theme", "music", "start_room"]:
		s += "\"%s\": %s,\n" % [k, JSON.stringify(d[k])]
	s += "\"rooms\": [\n"
	var rs: Array = d["rooms"]
	for i in rs.size():
		var r: Dictionary = rs[i]
		s += "{"
		for k: String in r:
			if r[k] is Array:
				continue
			s += "\"%s\": %s, " % [k, JSON.stringify(r[k])]
		for k: String in ["heights", "tiles", "objects"]:
			var rows: Array[String] = []
			for v: Variant in r[k]:
				rows.append(JSON.stringify(v))
			s += "\n\"%s\": [\n%s\n]%s" % [k, ",\n".join(rows), "" if k == "objects" else ","]
		s += "\n}%s\n" % ("" if i == rs.size() - 1 else ",")
	return s + "]\n}\n"

## Short text code so levels can be shared by copy and paste (handy for web builds).
func to_code() -> String:
	var raw := JSON.stringify(to_dict()).to_utf8_buffer()
	return "HELIO%d:%s" % [raw.size(), Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE))]

static func from_code(code: String) -> LevelData:
	code = code.strip_edges()
	var sep := code.find(":")
	if not code.begins_with("HELIO") or sep < 6:
		return null
	var size := code.substr(5, sep - 5).to_int()
	if size <= 0 or size > 4000000:
		return null
	var packed := Marshalls.base64_to_raw(code.substr(sep + 1))
	if packed.is_empty():
		return null
	var raw := packed.decompress(size, FileAccess.COMPRESSION_DEFLATE)
	var parsed: Variant = JSON.parse_string(raw.get_string_from_utf8())
	return from_dict(parsed) if parsed is Dictionary else null
