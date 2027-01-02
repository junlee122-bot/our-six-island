class_name Paint extends RefCounted
## What the nine homes are painted with: the roof, the door, the walls. Shutters, frames, lamps and pots stay as they are built.
## Each corner of a home knows what it is part of (godot-forge/moshi/forge.js, in its alpha). A coat keeps the light and dark of every shingle and only moves the colour under it;
## without one the home shows the very mesh it was baked with. Bought once, changed whenever you like, and the first colours cost nothing, ever.
##   mine().paint = {on = {roof, door, wall}, own = {roof = [], door = [], wall = []}}; "" is how it was built. An id this game does not know is kept, and looks like "".
const PARTS := ["roof", "door", "wall"]
const NAMES := {roof = "지붕", door = "문", wall = "벽"}
const ALPHA := {51: "roof", 102: "wall", 153: "door"}
const COLOURS := { # name, colour, price (a trial)
	roof = {mint = ["민트", "#7dbba0", 1600], orange = ["구운 귤", "#ed6841", 1800], bay = ["바닷빛", "#508ba9", 2200], azalea = ["진달래", "#bc7191", 2400], pine = ["솔잎", "#59895f", 1600], night = ["밤하늘", "#4c5a7c", 2800], brick = ["벽돌", "#aa5545", 1900], straw = ["볏짚", "#c59a50", 1700], lilac = ["라일락", "#9183b5", 2100]},
	door = {sea = ["바다", "#4f8fb0", 700], leaf = ["새잎", "#8caa45", 700], maple = ["단풍", "#b34732", 900], walnut = ["호두", "#8d583c", 650], honey = ["꿀빛", "#f3b741", 850], berry = ["딸기우유", "#e79396", 950], lagoon = ["물총새", "#287f7c", 800], wine = ["산머루", "#784b67", 900], ink = ["먹빛", "#465467", 750]},
	wall = {milk = ["우유빛", "#f4f8ee", 900], butter = ["버터크림", "#ffe6b9", 900], apricot = ["살구", "#ffc9ac", 1100], mist = ["안개꽃", "#c8dfdf", 1300], grass = ["들풀", "#cbe0ad", 1200], shell = ["조개분홍", "#f1d4d6", 1050], sand = ["모래", "#e1cba8", 950], rain = ["비구름", "#b1c5d5", 1200], violet = ["연보라", "#d9d3eb", 1300]},
}
const SETS := [ # name, roof, door, wall
	["민재네 바람", "mint", "sea", "milk", "민트 지붕에 바다색 문. 꺾인 벽이 밝아요"],
	["귤빛 둥근 집", "orange", "leaf", "butter", "초록 문이 귤 꼭지처럼 보여요"],
	["포구의 아침", "bay", "honey", "mist", "푸른 벽에 꿀빛 문 하나가 멀리서도 보여요"],
	["봄의 우편함", "azalea", "wine", "shell", "연한 꽃빛 벽에 산머루 문이 또렷해요"],
	["숲 끝 찻집", "pine", "walnut", "grass", "잎색 두 겹에 나무 문 하나"],
	["눈 오는 밤", "night", "maple", "rain", "눈이 쌓이면 붉은 문이 먼저 보여요"],
	["돌담 옆 빵집", "brick", "lagoon", "sand", "구운 벽돌과 모래빛 사이 물총새 문"],
	["보리밭 노을", "straw", "ink", "apricot", "해 질 무렵에도 먹빛 문은 묻히지 않아요"],
	["사탕 한 봉지", "lilac", "berry", "violet", "연보라와 분홍. 작은 집에 잘 어울려요"],
]
const WAS := [["#4f8fb0", "#e07a45", "#f1f5f5"], ["#e2796a", "#8f3b4c", "#fff0ec"], ["#4d5a70", "#dfa74a", "#f3f1ee"], ["#dd8fa0", "#7dbba0", "#fff5f2"], ["#7dbba0", "#4f8fb0", "#f4f8ee"], ["#e07a45", "#3f8f8b", "#fff3e0"], ["#83b4d3", "#c9584a", "#eef5fa"], ["#dfa74a", "#8b6090", "#fdf6e0"], ["#cf4b38", "#6f9a4c", "#fdf3e2"]] # as godot-forge/moshi/build.js builds them: roof, door, wall
var main: Node3D
var built := {} # friend's number -> the mesh it was baked with
var laid := {} # friend's number -> what it shows now
var kept := {} # a few coats already mixed
var t := 0.

func _init(m: Node3D) -> void:
	main = m

static func fresh() -> Dictionary:
	return {on = {roof = "", door = "", wall = ""}, own = {roof = [], door = [], wall = []}}
static func id(v) -> String:
	return v if v is String and v.length() < 25 and v.is_valid_ascii_identifier() else ""
static func clean(o) -> Dictionary:
	var p := fresh()
	if o is Dictionary:
		for k in PARTS:
			if o.get("on") is Dictionary:
				p.on[k] = id(o.on.get(k))
			if o.get("own") is Dictionary and o.own.get(k) is Array:
				for v in o.own[k]:
					if id(v) and not v in p.own[k]:
						p.own[k].append(v)
	return p
func page() -> Dictionary: # only read: looking writes nothing
	return main.purse.mine().get("paint", fresh())
func on(who: String) -> Dictionary:
	if who == main.me.who:
		return page().on
	var h: Dictionary = main.homes.seen.get(who, {})
	if h:
		return h.get("paint", fresh().on)
	return fresh().on if main.homes.told or not main.purse.all.has(who) else main.purse.all[who].get("paint", fresh()).on
func has(k: String, v: String) -> bool:
	return v == "" or v in page().own[k]
func cost(want: Dictionary) -> int:
	var n := 0
	for k in PARTS:
		if not has(k, want[k]):
			n += COLOURS[k][want[k]][2]
	return n
## All at once or not at all: what it costs, what is yours from now on, and how the home looks.
func put(want: Dictionary, price: int) -> bool:
	for k in PARTS:
		if want[k] and not COLOURS[k].has(want[k]) and want[k] != page().on[k]:
			return false
	var m: Dictionary = main.purse.mine()
	var c := cost(want)
	if c != price or m.beom < c or want == page().on:
		return false
	var p := clean(page())
	for k in PARTS:
		if not has(k, want[k]):
			p.own[k].append(want[k])
		p.on[k] = want[k]
	m.beom -= c
	m.paint = p
	main.stamps.did("S37")
	lay(main.FRIENDS.find(main.me.who), p.on)
	main.keep()
	return true

# ---- the coat itself
func step(dt: float) -> void: # one home at a time, so that nine at once are no jerk
	t -= dt
	if t > 0.:
		return
	t = .25
	for i in main.FRIENDS.size():
		if lay(i, on(main.FRIENDS[i])):
			return
static func known(want: Dictionary) -> Dictionary:
	var o := {}
	for k in PARTS:
		o[k] = want.get(k, "") if COLOURS[k].has(want.get(k, "")) else ""
	return o
func shell(i: int) -> MeshInstance3D: # the part of the home that holds its roof, door and walls
	var h: Node = main.isle.root.get_node_or_null("home%d" % i)
	if h:
		for c in h.get_children():
			if c is MeshInstance3D and c.get_meta("k", "") == "clay":
				return c
	return null
func lay(i: int, want: Dictionary) -> bool:
	var o := known(want)
	if laid.get(i, known({})) == o:
		return false
	var n := shell(i)
	if n == null:
		return false
	laid[i] = o
	n.mesh = mixed(i, o)
	return true
func mixed(i: int, want: Dictionary) -> Mesh:
	if not built.has(i):
		built[i] = shell(i).mesh
	var o := known(want)
	if o == known({}):
		return built[i]
	var key := "%d %s %s %s" % [i, o.roof, o.door, o.wall]
	if not kept.has(key):
		if kept.size() > 23:
			kept.erase(kept.keys()[0])
		kept[key] = coat(built[i], i, o)
	return kept[key]
static func coat(from: ArrayMesh, i: int, o: Dictionary) -> ArrayMesh:
	var new: ArrayMesh = from.duplicate()
	var s := RenderingServer.mesh_get_surface(from.get_rid(), 0)
	var f: int = s.format
	var n: int = s.vertex_count
	var step_ := RenderingServer.mesh_surface_get_format_attribute_stride(f, n)
	var at := RenderingServer.mesh_surface_get_format_offset(f, n, Mesh.ARRAY_COLOR)
	var b: PackedByteArray = s.attribute_data
	recolour(b, at, step_, n, i, o)
	new.surface_update_attribute_region(0, 0, b)
	return new
## Every corner in its new colour. Whole shingles and boards share one, so each is worked out once.
static func recolour(b: PackedByteArray, at: int, step_: int, n: int, i: int, o: Dictionary) -> void:
	var by := {}
	for a in ALPHA:
		var k: String = ALPHA[a]
		if o[k]:
			var was := Color(WAS[i][PARTS.find(k)]).srgb_to_linear()
			var to := Color(COLOURS[k][o[k]][1]).srgb_to_linear()
			by[a] = Color(to.r / maxf(was.r, .004), to.g / maxf(was.g, .004), to.b / maxf(was.b, .004))
	var done := {}
	for v in n:
		var c := b.decode_u32(at)
		var a := c >> 24
		if by.has(a):
			if not done.has(c):
				var l := Color8(c & 255, c >> 8 & 255, c >> 16 & 255).srgb_to_linear()
				var q: Color = by[a]
				var r := Color(minf(l.r * q.r, 1.), minf(l.g * q.g, 1.), minf(l.b * q.b, 1.)).linear_to_srgb()
				done[c] = r.r8 | r.g8 << 8 | r.b8 << 16 | a << 24
			b.encode_u32(at, done[c])
		at += step_
