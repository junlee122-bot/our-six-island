class_name Damp extends RefCounted
## Rain and snow that stay on whoever was out in them: wet hair and hems, a little snow on the head and the collar, and the fire that dries both.
## It slows nobody down and costs nothing; it is not written down and not sent. Every computer works it out for the friends it sees.
## And what the residents say about it, when they can see it for themselves (design paper 43, words/climate.json).
const SOAK := 60. # seconds in the open until wet through
const COVER := 80. # and until the snow lies on your shoulders
const HOT := ["warm", "hearth", "stove", "m_warm", "j_pot", "de_stove", "st_stew"] # what gives heat in a room; a pretty lantern does not
const REACH := 1.9
const REST := 90. # seconds before the hands do the same again by themselves
const SEEN := ["rain_no_umbrella", "snow_collar", "shiver", "hearth_melt"] # on you; the others are in the air
static var book := {}
var main: Node3D
var of := {} # Figure -> [wet, snow, seconds in the open, as shown, on which clothes]
var t := 0.
var idle := 0.
var last := {} # what the body did by itself -> when
var bare := -999. # when it last rained on you with no umbrella up
var shook := -999. # when you last shivered
var melted := -999. # when a fire last took some of the snow
var ended := -999. # when the rain stopped here
var raining := false
var caught := false # they are just telling you that you have no umbrella: do not conjure one up
var fell: Image

func _init(m: Node3D) -> void:
	main = m
	if book.is_empty():
		book = JSON.parse_string(FileAccess.get_file_as_string("res://words/climate.json"))
func on(f: Figure) -> Array:
	return of.get(f, [0., 0., 0., Vector2.ZERO, 0])
## Is there a fire within reach of this place?
func hot(q: Vector2) -> bool:
	if q.x > Place.ROOMS_AT:
		var k := Shop.inside_at(q)
		for it in main.haul.all:
			if it.k == "fireplace" and it.get("room", "") == k and q.distance_to(it.p) < REACH:
				return true
		for c in Shop.about(k).get("touch", []):
			if c[0] in HOT and q.distance_to(Shop.base(k) + Vector2(c[1], c[2])) < REACH:
				return true
		return false
	var f: Array = main.isle.info.marks.fire
	return q.distance_to(Vector2(f[0][0], f[0][2])) < REACH + .6
## One body, a moment later. cover: under an umbrella.
func weather(f: Figure, q: Vector2, cover: bool, swims: bool, dt: float) -> void:
	if not of.has(f):
		of[f] = [0., 0., 0., Vector2(-1., -1.), 0]
	var o: Array = of[f]
	var sky: Atmosphere = main.sky
	var out := q.x < Place.ROOMS_AT
	var fire := hot(q) if o[0] > 0. or o[1] > 0. else false
	var rain: float = sky.rain if out and sky.rain > .3 else 0.
	var snow: float = sky.snowing if out and sky.snowing > .3 else 0.
	if swims:
		o[0] = 1.
		o[1] = 0.
	elif rain > 0. and (not cover or o[0] < .12):
		o[0] = minf(1., o[0] + dt * rain / SOAK)
	elif not (fire and o[1] > 0.): # first the snow
		o[0] = maxf(0., o[0] - dt / (18. if fire else 90. if not out else 160.))
	if snow > 0. and (not cover or o[1] < .1) and not fire:
		o[1] = minf(1., o[1] + dt * snow / COVER)
	elif o[1] > 0.:
		var less: float = minf(o[1], dt / (6. if fire else 25. if not out else 70. if rain > 0. or snow == 0. else 9999.))
		o[1] -= less
		o[0] = minf(1., o[0] + less * .3) # it turns into water
	o[2] = o[2] + dt if (rain > 0. or snow > 0.) and not cover else maxf(0., o[2] - dt * 3.)
	show(f)
func show(f: Figure) -> void:
	var o: Array = of[f]
	var v := Vector2(snappedf(o[0], .02), snappedf(o[1], .02))
	var on_ := f.skull.get_instance_id() if f.skull else 0
	if v != o[3] or on_ != o[4]: # clothes put on afresh know nothing yet
		o[3] = v
		o[4] = on_
		for m in f.skins():
			m.set_instance_shader_parameter("damp", v)

func step(dt: float) -> void:
	t += dt
	var P = main.P
	var inside: bool = main.shop.inside()
	var cover: bool = P.fig.parts.umbrella.visible
	var had: float = on(P.fig)[1]
	weather(P.fig, P.p, cover, main.play.wet, dt)
	for w in main.net.mates:
		var q: Mate = main.net.mates[w]
		if q.here and q.fig:
			weather(q.fig, q.p, q.fig.parts.umbrella.visible, q.is_.act == "swim", dt)
	for f in of.keys():
		if not is_instance_valid(f.root):
			of.erase(f)
	var o := on(P.fig)
	if main.sky.rain > .3:
		raining = true
		if not inside and not cover and not main.play.wet and not caught:
			bare = t
	elif raining and main.sky.rain < .05:
		raining = false
		ended = t
	if o[1] < had and hot(P.p):
		melted = t
	if caught and not main.talking:
		caught = false
	# the hands, by themselves, and only when they have nothing else to do
	var free: bool = P.act == "idle" and P.v < .1 and P.fig.clip == "" and not P.fig.feel_on and not main.talking and not main.book.visible and not main.hud.typing() and not main.title.visible and main.tea == 0 and P.fig.tool_k == "" and P.fig.prop == null and not main.story.running() and not main.haul.busy() and not main.sea.busy() and not main.cards.on and not main.yut.on and main.play.job.is_empty() and main.shop.going.is_empty() and not main.hud.menu.visible
	idle = idle + dt if free else 0.
	if idle > 2.:
		if o[1] > .3 and t - last.get("brush", -99.) > REST:
			last.brush = t
			P.fig.clip = "brush"
		elif o[2] > 40. and not inside and not hot(P.p) and (Kst.date().month in [11, 12, 1, 2, 3] or main.sky.snowing > .3) and t - last.get("shiver", -99.) > REST:
			last.shiver = t
			shook = t
			P.fig.clip = "shiver"
	if P.fig.clip == "brush": # two strokes: most of it goes with the first
		var was: float = P.fig.clip_t - dt
		for q in [[.43, .4], [.69, .5]]:
			if was < q[0] and P.fig.clip_t >= q[0]:
				of[P.fig][1] *= q[1]
				of[P.fig][0] *= .92

# ---- what they say
## What holds now, the nearest to you first.
func now() -> Array:
	var P = main.P
	var o := on(P.fig)
	var inside: bool = main.shop.inside()
	var l := []
	if main.sky.rain > .3 and not inside and o[0] > .3 and t - bare < 12. and not main.play.wet:
		l.append("rain_no_umbrella")
	if t - melted < 15.:
		l.append("hearth_melt")
	if o[1] > .35:
		l.append("snow_collar")
	if t - shook < 10.:
		l.append("shiver")
	if t - ended < 120. and not inside and main.sky.rain < .05:
		l.append("after_rain")
	if not inside and main.sky.weather == "clear" and main.sky.lie < .1 and main.season.was.litter > .3 and Kst.date().month in [10, 11, 12] and under_leaves(P.p):
		l.append("autumn_leaf")
	return l
func under_leaves(q: Vector2) -> bool:
	if fell == null:
		fell = (load("res://season/litter.res") as Texture2D).get_image()
	var at := Vector2i(((q + Vector2(main.isle.info.hx, main.isle.info.hz)) * 2.).floor())
	return Rect2i(Vector2i.ZERO, fell.get_size()).has_point(at) and fell.get_pixelv(at).a > .3
## Whether they bring it up at all is settled once a day for each: asking again does not change it.
static func minded(who: String, k: String) -> bool:
	return posmod(hash("%s %s %d" % [who, k, Kst.day()]), 100) < (70 if k in SEEN else 30)
func opening(who: String) -> Array:
	var r: Dictionary = main.bond.of(who)
	if not book.has(who) or int(r.said.get("w", -99)) == Kst.day():
		return []
	for k in now():
		if Kst.day() - int(r.said.get("w-" + k, -99)) > 3 and minded(who, k) and book[who].has(k):
			if k == "rain_no_umbrella":
				caught = true
			return ["w-" + k, ["{%s}%s" % [book[who][k][1], book[who][k][0]]]]
	return []
