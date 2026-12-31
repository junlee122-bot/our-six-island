class_name Spring extends RefCounted
## A week in April under the two cherry trees by the plaza: a mat with petals and handkerchiefs on it, and a line between two poles for whatever has been folded (fold_page.gd).
## It is there while the island's server says that the line hangs (shared.gd). Come alone, or together, or one after the other: it is the same.
const AT := Vector2(17., 4.6) # the mat
const LINE := Vector2(17., 2.15)
const HALF := 2.65
var main: Node3D
var n: Node3D
var cloths := {} # who -> [the cloth, what is on it]
var born: Array = [] # just folded: [code, the other's half]; it flies when the sheet is put away
var fly: Flutter
var beat := 1.
var t := 0.

func _init(m: Node3D) -> void:
	main = m
func up() -> bool:
	return main.shared.books.has(FoldPage.id())
func step(dt: float) -> void:
	t += dt
	beat += dt
	if born and not main.book.visible:
		if not main.shop.inside():
			if fly:
				fly.queue_free()
			fly = Flutter.new()
			main.add_child(fly)
			fly.make(main, born[0], born[1])
		born = []
	if fly and fly.t > Flutter.LONG:
		fly.queue_free()
		fly = null
	for w in cloths:
		var c: Node3D = cloths[w][0]
		c.rotation.x = .05 * sin(t * 1.3 + c.position.x * 1.9) + .03 * sin(t * 2.7 + c.position.x)
	if beat < 1.:
		return
	beat = fmod(beat, 1.)
	if (n != null) != up() and (main.shop.inside() or main.P.p.distance_to(AT) > (26. if n else 3.6) or not main.started): # never taken in before your eyes, and never put on your toes
		_lay()
	if n:
		_hang()
	if up() and main.started and not (main.title.visible or main.talking or main.nap.step != "" or main.story.running() or main.shop.inside()):
		var r: Dictionary = main.purse.mine()
		var y := str(Kst.date().year)
		if not r.get("feast", {}).get(y, {}).has("wing_"):
			if not r.has("feast"):
				r.feast = {}
			if not r.feast.has(y):
				r.feast[y] = {}
			r.feast[y].wing_ = 1
			main.keep()
			main.toast("광장 옆 벚나무 아래에 손수건이 놓였어요")
func _lay() -> void:
	if n:
		n.queue_free()
		n = null
		cloths = {}
		for k in ["springa", "springb", "springt"]:
			Place.drop_solid(k)
	if not up():
		return
	n = Node3D.new()
	main.add_child(n)
	_put("foldmat", AT)
	Place.put_solid("springt", [AT.x, AT.y - .1, .3, 0., 0.])
	for s in [-1., 1.]:
		_put("linepole", LINE + Vector2(s * HALF, 0))
		Place.put_solid("springa" if s < 0. else "springb", [LINE.x + s * HALF, LINE.y, .14, 0., 0.])
	var st := SurfaceTool.new() # the line itself
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 41:
		var x := (i / 20. - 1.) * HALF
		for q in [-.006, .006]:
			st.set_normal(Vector3(0, .3, 1))
			st.add_vertex(_on(x) + Vector3(0, q, 0))
	var l := MeshInstance3D.new()
	l.mesh = st.commit()
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("#8a6f58")
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	l.material_override = mt
	n.add_child(l)
	_hang()
func _on(x: float) -> Vector3:
	return Vector3(LINE.x + x, Place.walk_y(LINE.x, LINE.y) + 1.98 - .16 * (1. - pow(x / HALF, 2.)), LINE.y)
func _put(k: String, p: Vector2) -> Node3D:
	var o := Goods.make(k)
	n.add_child(o)
	o.position = Vector3(p.x, Place.walk_y(p.x, p.y), p.y)
	return o
## Everybody has a place of their own on the line, whether they come first or last.
func _hang() -> void:
	var l: Dictionary = main.shared.books.get(FoldPage.id(), {})
	for i in main.FRIENDS.size():
		var w: String = main.FRIENDS[i]
		var v: String = l.get(w, "")
		if cloths.get(w, [null, ""])[1] == v or not Wing.fits(v):
			continue
		if cloths.has(w):
			cloths[w][0].queue_free()
		var c := Goods.make("hanky")
		n.add_child(c)
		c.position = _on((i - 4) * .56)
		for side in [-1., 1.]:
			var h := Wing.half(v, side, .195)
			h.position = Vector3(0, -.265, .012)
			c.add_child(h)
		var b := Goods.make("wingbody")
		b.position = Vector3(0, -.265, .016)
		c.add_child(b)
		var t_ := Label3D.new()
		t_.text = main.NAMES[w]
		t_.font = main.hud.ui
		t_.font_size = 40
		t_.pixel_size = .0014
		t_.modulate = Color("#8a5a4c")
		t_.outline_size = 0
		t_.double_sided = false
		t_.position = Vector3(0, -.555, .012)
		c.add_child(t_)
		cloths[w] = [c, v]

func offer() -> Array:
	if n == null or main.shop.inside() or main.P.p.distance_to(AT) > 1.35 or not up():
		return []
	return ["spring", "꽃잎 접기"]
func pressed() -> void:
	if offer().is_empty():
		return
	main.stop()
	main.face(main.P, AT)
	main.play._work("drawer", func(): pass, .5)
	main.play.job.after = func(): FoldPage.open(main)
## 그웬 has an eye for whatever is folded; the day after, and only of what hung there.
func opening(who: String) -> Array:
	if who != "gwen":
		return []
	var r: Dictionary = main.purse.mine().get("deeds", {}).get(FoldPage.id(), {})
	if int(r.get("day", 0)) != Kst.day() - 1 or not up() or not main.shared.books[FoldPage.id()].has(main.me.who) or main.bond.of(who).said.has(FoldPage.id()):
		return []
	return [FoldPage.id(), ["빨랫줄에서 손수건 봤어요! 꿰매지도 않았는데 양쪽이 꼭 맞던데요?", "싹둑이가 가위질 없이 만든 건 처음 봤대요. 조금 분하대요!"]]

## It gets up from the cloth, goes round you twice, and is off over the trees.
class Flutter extends Node3D:
	const LONG := 13.
	var t := 0.
	var wings: Array = []
	var main: Node3D
	var from := Vector3.ZERO
	func make(m: Node3D, v: String, with: String) -> void:
		main = m
		from = Vector3(m.P.p.x, Place.walk_y(m.P.p.x, m.P.p.y) + .7, m.P.p.y) + Vector3(sin(m.P.a), 0, cos(m.P.a)) * .7
		for side in [-1., 1.]:
			var h := Wing.half(with if side > 0. and with else v, side, .17)
			add_child(h)
			wings.append(h)
		add_child(Goods.make("wingbody"))
		_process(0.)
	func at(u: float) -> Vector3:
		var c := Vector3(main.P.p.x, Place.walk_y(main.P.p.x, main.P.p.y), main.P.p.y)
		var a := u * 1.35 + 1.
		var ring := c + Vector3(cos(a) * 1.15, 1.35 + .18 * sin(u * 2.3), sin(a) * 1.15)
		var out := ring + Vector3(.3, 1., -.35) * maxf(0., u - 9.) * 1.7
		return from.lerp(out, smoothstep(0., 2.2, u)) + Vector3(0, .05 * sin(u * 9.), 0)
	func _process(dt: float) -> void:
		t += dt
		position = at(t)
		var way := at(t + .08) - position
		rotation = Vector3(-PI / 2. + .5, atan2(way.x, way.z) + PI, 0)
		rotation_order = EULER_ORDER_YXZ
		var f := .25 + .95 * absf(sin(t * 7.5 + .4 * sin(t * 2.)))
		wings[0].rotation.y = f
		wings[1].rotation.y = -f
		scale = Vector3.ONE * clampf(minf(t * 1.5, (LONG - t) * .8), .01, 1.)
