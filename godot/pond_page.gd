class_name PondPage extends RefCounted
## Looking into the water of the museum through the diver's pail: a brook that widens into a lake, the mouth of a river, and the sand under the sea.
## What was given to the museum swims here. Nobody else sees this page; it is put away with the book.
const TITLES := {fresh = "개울과 호수", mouth = "물이 만나는 곳", sea = "바닷속 모래"}
const TINT := {fresh = [Color("#8cc2b4"), Color("#b9dcc8"), Color("#fff3d6")], mouth = [Color("#8fbfc0"), Color("#bfdcd6"), Color("#ffeed0")], sea = [Color("#6fb1c6"), Color("#a9d8e2"), Color("#fdf6e0")]}
const WIDE := 2.05
const DEEP := 1.95
static var water := "fresh"
static var first := "" # the one that was asked for

static func draw(b: Book) -> void:
	var m: Node3D = b.main
	var p := b._sheet(Rect2(130, 70, 1340, 760))
	b._words(p, "물속 들여다보기", Rect2(48, 30, 420, 60), 42, Book.INK, false, true)
	var given: Array = m.hall.kinds().filter(m.hall.has)
	var x := 470.
	for w in TITLES:
		b._press(p, TITLES[w], Rect2(x, 36, 208, 52), func(): water = w; first = ""; b.draw_all(), w == water).name = "Water_" + w
		x += 218.
	b._press(p, "×", Rect2(1262, 24, 52, 52), b.close)
	var l := Pond.of(given, water)
	var v := stand(b)
	var pond: Pond = v.get_node("Pond")
	pond.fill(l)
	if first in l:
		pond.call_(first)
	var pic := TextureRect.new()
	pic.position = Vector2(36, 104)
	pic.size = Vector2(1268, 520)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.texture = v.get_texture()
	p.add_child(pic)
	if l.is_empty():
		b._words(p, "아직 조용해요. 박물관에 맡긴 물고기가 여기서 헤엄쳐요.", Rect2(36, 656, 1268, 40), 24, Book.SOFT, true)
		return
	var w := 196.
	x = 670. - (l.size() * (w + 10.) - 10.) / 2.
	for k in l:
		b._press(p, Fish.KINDS[k].name, Rect2(x, 638, w, 50), func(): first = k; b.draw_all(), k == first).name = "Fish_" + k
		x += w + 10.
	var say := "이름을 누르면 그 물고기가 먼저 나와요."
	if first in l and m.hall.who(first):
		say = "%s 맡긴 %s예요. %s" % [Talk.subject(Hall.names(m.hall.who(first), m.NAMES)), Fish.KINDS[first].name, Fish.SEE[first]]
	b._words(p, say, Rect2(36, 700, 1268, 34), 21, Book.SOFT, true)

static func stand(b: Book) -> SubViewport:
	var v: SubViewport = b.get_node_or_null("Tank")
	if v and v.get_meta("w") == water:
		return v
	leave(b)
	v = SubViewport.new()
	v.name = "Tank"
	v.set_meta("w", water)
	v.size = Vector2i(1268, 520)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS if DisplayServer.get_name() != "headless" else SubViewport.UPDATE_DISABLED
	b.add_child(v)
	var c: Array = TINT[water]
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = c[0]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = c[1]
	env.ambient_light_energy = .62
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = c[0]
	env.fog_depth_begin = 6.5
	env.fog_depth_end = 17.
	env.fog_density = .85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.
	var eye := Camera3D.new()
	eye.environment = env
	eye.fov = 28.
	eye.position = Vector3(0, 1.35, 5.9)
	v.add_child(eye)
	eye.look_at(Vector3(0, .92, 0))
	var sun := DirectionalLight3D.new()
	sun.light_color = c[2]
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 16.
	sun.rotation = Vector3(-1.15, .5, 0)
	v.add_child(sun)
	var floor_: Node3D = (load("res://goods/tank_%s.scn" % water) as PackedScene).instantiate()
	Goods.isle.dress(floor_, true)
	v.add_child(floor_)
	for i in 4: # light that comes down through the water
		var ray := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(.5 + .22 * (i % 3), 5.)
		ray.mesh = q
		var mt := ShaderMaterial.new()
		mt.shader = preload("res://shaders/ray.gdshader")
		mt.set_shader_parameter("tint", c[2])
		mt.set_shader_parameter("shift", i * 1.7)
		ray.material_override = mt
		ray.position = Vector3([-1.7, -.5, .9, 2.1][i], 1.9, [-1.6, -.9, -1.9, -1.2][i])
		ray.rotation.z = -.34
		v.add_child(ray)
	var pond := Pond.new(WIDE, DEEP, 5)
	pond.name = "Pond"
	pond.big = 2.1
	pond.door = Vector3(-4.6, -1.1, -1.6)
	pond.position.y = DEEP
	v.add_child(pond)
	return v
static func leave(b: Book) -> void:
	var v := b.get_node_or_null("Tank")
	if v:
		b.remove_child(v)
		v.queue_free()
