class_name Shoot extends SubViewport
## Where pictures of the friends are made: a second hall with nobody in it, and a second body for each who is to be in the picture. Nobody in the real hall is moved, turned or stopped for it.
## A picture is who stood where, in what and with which face (moshi-server/src/photos.ts). It is drawn here whenever it is wanted and never written to a file.
const WIDE := Vector2i(1152, 648)
const SCENE := 1 # how the hall is set up; of another number this game can only say that it does not know it yet
const FACES := {plain = ["", "smile"], glad = ["glad", "smile"], wink = ["wink", "smile"], oh = ["", "o"]}
const KEEP := 14 # pictures held ready
const SETTLE := 45 # steps until everybody stands as they are going to
signal made(id: String)
var main: Node3D
var room: Room
var eye := Camera3D.new()
var figs := {} # who -> [figure, what it wears]
var ready_ := {} # id -> texture, the one used last at the end
var asked: Array = [] # [id, slots]
var job := {}
var on: Array = [] # who stands there now, for a look at how it is going to be
var idle := 0.
var drawn := true # there is a screen to draw for

func _init(m: Node3D) -> void:
	main = m
	size = WIDE
	own_world_3d = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = UPDATE_DISABLED
	drawn = DisplayServer.get_name() != "headless"
	add_child(eye)

## Where so many stand: [place, which way, on what they sit or -1]. Those who came first stand in the middle.
static func places(n: int) -> Array:
	if n <= 3:
		var w := [0., .62, 1.17][n - 1] as float
		return ([0.] if n == 1 else [-w, w] if n == 2 else [0., -w, w]).map(func(x): return [Vector3(x, 0., -2.2), -x * .11, -1.])
	var front: int = {4: 2, 5: 2, 6: 2, 7: 2, 8: 4, 9: 4}[n]
	var back := n - front
	var wide := 1.36 if back > 3 else 1.24
	var l := []
	for i in back:
		l.append((i - (back - 1) / 2.) * wide)
	l.sort_custom(func(a, b): return absf(a) < absf(b) if not is_equal_approx(absf(a), absf(b)) else a < b)
	var o := l.map(func(x): return [Vector3(x, 0., -2.2), -x * .11, -1.])
	for x in [-2.5, 2.5] if n == 6 else [-1.68, 1.68, -2.89, 2.89].slice(0, front): # six: wider, or a head in front would be before a face
		o.append([Vector3(x, 0., -.47), -x * .11, .19 if absf(x) < 2. else .02])
	return o
## From where it is taken: [eye, what it looks at, how wide].
static func view(n: int) -> Array:
	return [Vector3(0, 1.55, 3.68), Vector3(0, 1.075, -1.8), [19.5, 21.5, 23.7][n - 1]] if n <= 3 else [Vector3(0, 4.1, 7.2), Vector3(0, .86, -1.8), 22.5 if n < 7 else 25.] if n < 8 else [Vector3(0, 4.55, 7.65), Vector3(0, .81, -1.8), 27.]
static func sits(n: int, i: int) -> bool:
	return places(n)[i][2] >= 0.

func _stand(slots: Array) -> void:
	if room == null:
		room = Room.new("hall", main.isle)
		add_child(room)
		eye.environment = room.env
	for c in room.get_child(0).get_children():
		if c.has_meta("stand"): # it would stand right before a face
			c.visible = slots.size() > 3
	for w in figs:
		figs[w][0].root.visible = false
	var at := places(slots.size())
	for i in slots.size():
		var q: Dictionary = slots[i]
		var f := _body(q.who, _wear(q))
		f.root.visible = true
		f.root.position = at[i][0]
		f.root.rotation.y = at[i][1]
		f.posed = FACES.get(q.face, FACES.plain)
	var v := view(slots.size())
	eye.fov = v[2]
	eye.look_at_from_position(v[0], v[1])
	eye.make_current()
static func _wear(q: Dictionary) -> Dictionary:
	return {coat = q.coat} if q.has("coat") else q.get("wear", {})
func _body(w: String, wear: Dictionary) -> Figure:
	var o: Dictionary = Mate.known(main, wear, w)
	var home: bool = not w in main.FRIENDS # a neighbour: their own clothes, of that season
	if home:
		o = {coat = wear.get("coat", "") if Figure.kit.people.has(wear.get("coat", "")) else ""}
	var worn_: String = Faces.on.get(w, "") # what the real one has on stays as it is
	var mark := JSON.stringify(o)
	if not figs.has(w):
		var props := (load("res://people/me.scn") as PackedScene).instantiate()
		main.isle.dress(props, true)
		var f := Figure.friend(w, props)
		add_child(f.root)
		for p in f.parts:
			f.parts[p].visible = false
		figs[w] = [f, ""]
	if figs[w][1] != mark:
		figs[w][1] = mark
		figs[w][0].dress(o)
	if home:
		Faces.on[w] = worn_
	return figs[w][0]
func _move(slots: Array, dt: float) -> void:
	var at := places(slots.size())
	for i in slots.size():
		var f: Figure = figs[slots[i].who][0]
		f.idle = 0. # no stretching now
		f.fid_t = 9.
		var s: float = at[i][2]
		if s >= 0.:
			f.pose = Figure.FLOOR.get(slots[i].who, "cross")
			f.seat = s
		f.update(dt, 0., "sit" if s >= 0. else "wave" if slots[i].pose == "wave" else "idle", 0., 0., 0.)

## The picture, or null until it is there.
func picture(id: String, slots: Array) -> Texture2D:
	if ready_.has(id):
		var t: Texture2D = ready_[id]
		ready_.erase(id)
		ready_[id] = t
		return t
	if not asked.any(func(q): return q[0] == id) and job.get("id") != id:
		asked.append([id, slots.duplicate(true)])
	return null
func forget(id: String) -> void: # somebody in it does not want it any more
	ready_.erase(id)
	asked = asked.filter(func(q): return q[0] != id)
	if job.get("id") == id:
		job = {}
## Everybody who is going to be in it, as they are at this moment.
func look(slots: Array) -> void:
	if slots.is_empty():
		if on:
			on = []
			render_target_update_mode = UPDATE_DISABLED
		return
	var was := JSON.stringify(on.map(func(q): return [q.who, q.face, q.get("wear", {})]))
	on = slots
	if was != JSON.stringify(on.map(func(q): return [q.who, q.face, q.get("wear", {})])):
		_stand(on)
	render_target_update_mode = UPDATE_ALWAYS if drawn else UPDATE_DISABLED
func step(dt: float) -> void:
	idle = 0. if on or job or asked else idle + dt
	if idle > 20. and room: # nobody looks at pictures: the second hall is cleared away
		clear()
	if on:
		_move(on, dt)
		return
	if job.is_empty():
		if asked.is_empty():
			return
		var q: Array = asked.pop_front()
		job = {id = q[0], slots = q[1], n = 0}
	var l: Array = job.slots
	if job.n < l.size(): # one body at a time, so that nothing stumbles
		if room == null:
			room = Room.new("hall", main.isle)
			add_child(room)
			eye.environment = room.env
		else:
			_body(l[job.n].who, _wear(l[job.n]))
			job.n += 1
		return
	job.n += 1
	if job.n == l.size() + 1:
		_stand(l)
		for i in l.size(): # the same picture every time it is drawn
			var f: Figure = figs[l[i].who][0]
			f.t = .62 + i * .41
		for i in SETTLE:
			_move(l, 1. / 30.)
		if drawn:
			render_target_update_mode = UPDATE_ONCE
	elif job.n >= l.size() + 4:
		var im: Image = get_texture().get_image() if drawn else null
		if im == null:
			im = Image.create(16, 9, false, Image.FORMAT_RGB8)
			im.fill(Color("#d8c7a0"))
		im.generate_mipmaps()
		ready_[job.id] = ImageTexture.create_from_image(im)
		while ready_.size() > KEEP:
			ready_.erase(ready_.keys()[0])
		var id: String = job.id
		job = {}
		made.emit(id)
func clear() -> void:
	look([])
	job = {}
	asked = []
	for w in figs:
		figs[w][0].root.queue_free()
	figs = {}
	if room:
		room.queue_free()
		room = null
