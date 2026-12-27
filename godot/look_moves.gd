extends SceneTree
## godot --path godot --script look_moves.gd -- <out folder> <sits|walk|rest> : people on a plain floor, to look at how they move
var figs := []
var isle: Island
func _init() -> void:
	_go.call_deferred(OS.get_cmdline_user_args())

func person(who: String, x: float, z: float, a := 0.) -> Figure:
	var props := (load("res://people/me.scn") as PackedScene).instantiate()
	isle.dress(props, true)
	var f := Figure.friend(who, props)
	for n in f.parts:
		f.parts[n].visible = false
	f.root.position = Vector3(x, 0, z)
	f.root.rotation.y = a
	root.add_child(f.root)
	figs.append(f)
	return f

func slab(at: Vector3, size: Vector3, c: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	var s := StandardMaterial3D.new()
	s.albedo_color = c
	s.roughness = .9
	m.material_override = s
	root.add_child(m)

func _go(a: PackedStringArray) -> void:
	isle = Island.new()
	Goods.isle = isle
	for k in {g_snow = 0., g_wet = 0., g_glow = 0., g_lit = 1., g_cut = 0.}:
		RenderingServer.global_shader_parameter_set(k, 1. if k == "g_lit" else 0.)
	slab(Vector3(0, -.1, 0), Vector3(60, .2, 40), Color("#b9cf86"))
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-.9, .5, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 28.
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#dfeadf")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff3e4")
	env.ambient_light_energy = .75
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	cam.environment = env
	root.add_child(cam)
	if a[1] == "sits": # everyone on the ground their own way, and on seats of three heights
		var i := 0
		for who in Figure.FLOOR:
			var f := person(who, -4.2 + i * 1.2, 1.1, .42 - i * .12)
			f.pose = Figure.FLOOR[who]
			i += 1
		for q in [["seungjun", .22], ["minseo", .34], ["minjae", .48]]:
			var x := -1.7 + (i - 8) * 1.7
			var f := person(q[0], x, -1.1)
			slab(Vector3(x, q[1] * .5, -1.18), Vector3(.6, q[1], .5), Color("#c99a6c"))
			f.pose = "chair"
			f.seat = q[1]
			i += 1
		cam.look_at_from_position(Vector3(0, 3.1, 11.), Vector3(0, .5, 0))
		for n in 45:
			for f in figs:
				f.update(.05, 0., "sit", 0., .02, 0.)
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(a[0] + "/moves-sits.png")
	elif a[1] == "things": # everything that can be held
		var i := 0
		for k in Goods.KINDS.keys() + ["satchel", "parcel", "pouch"]:
			var g := Goods.make(k)
			g.position = Vector3(-.95 + i % 6 * .38, 0, -.25 + i / 6 * .5)
			g.rotation.y = .4
			root.add_child(g)
			i += 1
		cam.look_at_from_position(Vector3(0, 1.9, 2.9), Vector3(0, .05, .02))
		for q in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(a[0] + "/things.png")
	elif a[1] == "hands": # picks something up, hears three ways of telling, gives, is given
		Place.setup(isle.info)
		var st := Stand.new()
		root.add_child(st)
		var me := person("minjae", -.5, .1, .5)
		var her := person("makima", .5, -.1, -PI / 2 + .7)
		her.root.visible = false
		st.P.fig = me
		st.P.p = Vector2(-.5, .1)
		st.P.a = .5
		var c := Carry.new()
		c.setup(st)
		st.add_child(c)
		var g := Goods.make("honey")
		g.set_meta("k", "honey")
		g.position = Vector3(-.5 + sin(.5) * .4, 0, .1 + cos(.5) * .4)
		c.add_child(g)
		c.lying[0] = g
		var n := 0
		for beat in [["pick", 1.7], ["say1", 2.4], ["say2", 1.8], ["say3", 2.1], ["give", 3.0], ["rest", .5], ["buy", 2.4], ["rest", .5]]:
			her.say = int(beat[0].right(1)) if beat[0].begins_with("say") else 0
			if beat[0] != "pick":
				her.root.visible = true
				me.root.rotation.y = PI / 2 - .55
			match beat[0]:
				"pick": c.grab(0)
				"give": c.deal("honey", me, her, "love", func(): pass)
				"buy": c.deal("parcel", her, me, "like", func(): pass)
				"rest": c.drop()
			for i in int(beat[1] * 20.):
				if beat[0].begins_with("say") and i in [16, 32]:
					if i == 16: me.nod = 1.
					else: me.tilt = 1.
				st.sky.clock += .05
				me.update(.05, 0., "idle", 0., .02, 0.)
				her.update(.05, 0., "idle", 0., .02, 0.)
				c.step(.05)
				cam.look_at_from_position(Vector3(0, 1.5, 5.0), Vector3(0, .72, 0))
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_png("%s/mv-hands-%03d.png" % [a[0], n])
				n += 1
	elif a[1] == "faces": # every feeling close up, for one or more people: rows are people
		var who := a[2].split(",")
		cam.fov = 24.
		var n := 0
		for q in who:
			var f := person(q, 0., 0., .12)
			for k in [""] + Feel.ORDER:
				f.show_feel(k)
				for i in 60:
					f.blink = 3.
					f.update(.04 if k == "sleepy" else .022, 0., "idle", 0., .02, 0.)
				cam.look_at_from_position(Vector3(0, 1.12, 2.9), Vector3(0, 1.0, 0))
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_png("%s/faces-%03d.png" % [a[0], n])
				n += 1
			f.root.visible = false
	elif a[1] == "clips": # written movements, one after another: <who> <name,name>; with "sheet" ten moments of each in one row of files
		var f := person(a[2], 0., 0., .55)
		var n := 0
		for k in a[3].split(","):
			var c: Dictionary = Figure.clips()[k]
			f.clip = k
			var steps := int((c.t + .25) * 20.)
			for i in steps:
				if c.loop and i % 6 == 0:
					f.hits[(i / 6) % 2] = 1.
				f.update(.05, 0., "idle", 0., .02, 0.)
				if a.size() > 4 and i % maxi(1, steps / 10) != 0:
					continue
				cam.look_at_from_position(Vector3(0, 1.35, 5.2), Vector3(0, .74, 0))
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_png("%s/mv-clips-%s%03d.png" % [a[0], k + "-" if a.size() > 4 else "", i if a.size() > 4 else n])
				n += 1
			f.clip = ""
			f.take("")
	elif a[1] == "swim": # treads water, swims off, goes under, comes up, shakes its head: a sheet of water at y 0
		var sea := MeshInstance3D.new()
		var pl := PlaneMesh.new()
		pl.size = Vector2(60, 40)
		sea.mesh = pl
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color(.35, .68, .74, .42)
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.roughness = .15
		sea.material_override = sm
		root.add_child(sea)
		for q in root.get_children():
			if q is MeshInstance3D and q != sea:
				q.position.y = -2.5
		var f := person(a[2], 0., 0., PI / 2 - .35)
		var y := -.88
		var x := -2.
		var n := 0
		var look := x
		for beat in [["tread", 1.4], ["swim", 3.4], ["down", 1.0], ["under", 1.2], ["up", .7], ["shake", 1.2]]:
			var t := 0.
			while t < beat[1]:
				t += .05
				var v: float = {swim = 1.5, under = .9}.get(beat[0], 0.)
				f.pit_to = {tread = .3, swim = .85, down = 2.5, under = 1.5, up = -.0, shake = .2}[beat[0]]
				y = lerpf(y, {down = -1.9, under = -2.1, up = -.7}.get(beat[0], -.88), .12)
				if beat[0] == "shake" and t < .06:
					f.clip = "shake"
				x += v * .05
				f.root.position = Vector3(x, y, 0)
				f.update(.05, v, "swim", 0., 0., 0.)
				look = lerpf(look, x, .15)
				cam.look_at_from_position(Vector3(look, .9, 5.4), Vector3(look, -.45, 0))
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_png("%s/mv-swim-%03d.png" % [a[0], n])
				n += 1
	elif a[1] == "list": # any goods by name, each made about the same size, nine to a row
		var l := a[2].split(",")
		for i in l.size():
			var g := Goods.make(l[i])
			var hold := Node3D.new()
			hold.add_child(g)
			root.add_child(hold)
			if ResourceLoader.exists("res://goods/%s_w.scn" % l[i]):
				for s in [1., -1.]:
					var w := Goods.make(l[i] + "_w")
					w.scale.x = s
					w.position = Vector3(0, .045, .012)
					w.rotation.z = .35 * s
					g.add_child(w)
			var box := AABB()
			for m in g.find_children("*", "MeshInstance3D", true, false):
				var b: AABB = (g.global_transform.affine_inverse() * m.global_transform) * m.get_aabb()
				box = b if box.size == Vector3.ZERO else box.merge(b)
			var k := .82 / maxf(box.size.x, maxf(box.size.y, box.size.z))
			g.scale = Vector3.ONE * k
			g.position = -box.get_center() * k + Vector3(0, box.size.y * k * .5, 0)
			hold.position = Vector3(-4. + i % 9, 0, -2.4 + i / 9 * 1.15)
			hold.rotation.y = -.55
		cam.look_at_from_position(Vector3(0, 6.4, 9.6), Vector3(0, .15, .1))
		cam.fov = 30.
		for q in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(a[0] + "/list.png")
	elif a[1] == "yard": # everything that stands about a yard, and the tea
		var i := 0
		for k in ["crate", "stool", "planter", "table", "drawers", "deck", "teastand"]:
			var g := Goods.make(k)
			g.position = [Vector3(-1.9, 0, 1.2), Vector3(-1.1, 0, 1.3), Vector3(-.2, 0, 1.3), Vector3(1.1, 0, 1.0), Vector3(-1.9, 0, -.4), Vector3(.1, 0, -.4), Vector3(2.2, 0, -.7)][i]
			g.rotation.y = .3
			root.add_child(g)
			i += 1
		var u := Goods.make("cup")
		u.position = Vector3(1.1, .64, 1.0)
		root.add_child(u)
		cam.look_at_from_position(Vector3(.3, 2.7, 6.6), Vector3(.1, .55, 0))
		for q in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_viewport().get_texture().get_image().save_png(a[0] + "/yard.png")
	elif a[1] == "fourth": # carries a crate, pushes a chest, lies on the platform, leans and drinks
		var f := person(a[2] if a.size() > 2 else "minjae", -4., 0., PI / 2)
		var K := Haul.KINDS
		var crate := Goods.make("crate")
		crate.position = Vector3(-3.5, 0, 0)
		var chest := Goods.make("drawers")
		chest.position = Vector3(1.75, 0, .1)
		var deck := Goods.make("deck")
		deck.position = Vector3(6.4, 0, -.3)
		for g in [crate, chest, deck]:
			root.add_child(g)
		slab(Vector3(10., 1.1, -.75), Vector3(2.4, 2.2, .3), Color("#efe6d6"))
		var from := crate.global_transform
		var x := -4.
		var z := 0.
		var n := 0
		var gone := 0.
		var look := x
		# what, seconds
		for beat in [["lift", 1.1], ["walk", 2.6], ["set", 1.7], ["go", .8], ["slip", .4], ["push", 1.6], ["free", .5], ["sit", 1.4], ["lie", 2.8], ["lean", 1.2], ["sip", 2.7]]:
			var t := 0.
			match beat[0]:
				"lift": f.clip = "lift"
				"set": f.clip = "set"
				"slip": z = .1
				"sit":
					x = 6.2
					z = .12
					f.pose = "chair"
					f.seat = K.deck.seat
				"lie":
					f.pose = "lie"
					f.bed = K.deck.seat
					f.sit_u = .76
				"lean":
					f.bed = 0.
					f.hold_cup(true)
					x = 10.
					for i in 30:
						f.update(.05, 0., "idle", 0., 0., 0.)
					z = -.19
				"sip": f.clip = "sip"
			while t < beat[1]:
				t += .05
				var v := 0.
				var act := "idle"
				var turn := PI / 2
				match beat[0]:
					"lift":
						f.load_on = t > Haul.GRAB
					"walk": v = 1.5
					"set":
						f.load_on = t < Haul.DOWN
					"go": v = 1.6
					"slip":
						act = "push"
						f.stuck = true
						x = chest.position.x - K.drawers.d - .43
					"push":
						act = "push"
						f.stuck = false
						v = 1.05
						chest.position.x += v * .05
					"sit":
						act = "sit"
						turn = 0.
					"lie":
						act = "sit"
						z = lerpf(z, -.3, .2)
						x = lerpf(x, 6.6, .2)
						turn = PI / 2
					"lean", "sip":
						act = "lean"
						turn = .25
				x += v * .05
				f.root.position = Vector3(x, 0, z)
				f.root.rotation.y = lerp_angle(f.root.rotation.y, turn, .3) if beat[0] != "lean" or t > .1 else turn
				chest.rotation.y = -PI / 2
				f.update(.05, v, act, 0., 0., 0.)
				if beat[0] == "lift":
					crate.global_transform = from.interpolate_with(Haul.in_arms(f, K.crate, 0.), smoothstep(Haul.GRAB, .86, t))
				elif beat[0] == "walk":
					crate.global_transform = Haul.in_arms(f, K.crate, 0.)
				elif beat[0] == "set" and t < Haul.DOWN + .05:
					var end := Transform3D(Basis(Vector3.UP, PI / 2), Vector3(x + .62, 0, z))
					crate.global_transform = Haul.in_arms(f, K.crate, 0.).interpolate_with(end, smoothstep(.2, .5, t) * .93 + .07 * smoothstep(.5, Haul.DOWN, t))
				if beat[0] == "go":
					z = lerpf(z, .75 if t < .5 else .1, .3)
				if beat[0] == "sit" and t < .1 or beat[0] == "lean" and t < .1:
					look = x
				look = lerpf(look, x + .4, .12)
				cam.look_at_from_position(Vector3(look, 1.6, 4.7), Vector3(look, .66, 0))
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_png("%s/mv-fourth-%03d.png" % [a[0], n])
				n += 1
	elif a[1] == "still": # the fourth set, a moment of each: lying, leaning two ways, carrying, pushing high and low, drinking
		var l := []
		for q in [["minjae", "lie"], ["seungjun", "lean"], ["hohyeon", "lean"], ["minseo", "load"], ["dowon", "push", "drawers", .46 + .26], ["gangjae", "push", "deck", .5 + .57], ["jaemin", "sip"], ["frieren", "sip2"]]:
			var i := l.size()
			var f := person(q[0], -2.9 + i % 4 * 1.95, 0. if i < 4 else 20., [1.2, .5, -.5, .6, 1.1, 1.1, .4, -.3][i])
			if i == 1 or i == 2:
				var o := f.root.position - Vector3(sin(f.root.rotation.y), 0, cos(f.root.rotation.y)) * .51
				slab(o + Vector3(0, .95, 0), Vector3(1.3, 1.9, .2), Color("#efe6d6"))
				(root.get_child(-1) as Node3D).rotation.y = f.root.rotation.y
			if q[1] == "push":
				var g := Goods.make(q[2])
				g.rotation.y = f.root.rotation.y
				g.position = f.root.position + Vector3(sin(g.rotation.y), 0, cos(g.rotation.y)) * q[3]
				root.add_child(g)
				f.low = q[2] == "deck"
			if q[1] == "load":
				f.load_on = true
				var g := Goods.make("crate")
				f.root.add_child(g)
				g.position = Vector3(0, .44, .36)
			if q[1].begins_with("sip"):
				f.hold_cup(true)
			l.append([f, q[1]])
		for n in 64:
			for e in l:
				var f: Figure = e[0]
				if e[1] == "lie":
					f.pose = "lie"
				if n == 22 and e[1] == "sip" or n == 50 and e[1] == "sip2":
					f.clip = "sip"
				f.update(.033, 1.2 if e[1] in ["load", "push"] else 0., {lie = "sit", lean = "lean", push = "push"}.get(e[1], "idle"), 0., .02, 0.)
			await process_frame
		for i in 2:
			cam.look_at_from_position(Vector3(0, 1.9, 7.6 + i * 20.), Vector3(0, .62, i * 20.))
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_png("%s/still-%d.png" % [a[0], i])
	elif a[1] == "row": # who:feeling,who:feeling ... all at once, five to a row
		var l := a[2].split(",")
		var kind := {}
		for i in l.size():
			var q := l[i].split(":")
			var f := person(q[0], -2.7 + (i % 5) * 1.35, -.0 if i > 4 else -1.5, 0.)
			f.root.position.y = 0. if i > 4 else 1.05
			if i < 5:
				slab(Vector3(f.root.position.x, .52, -1.5), Vector3(1.36, 1.05, 1.3), Color("#e9e2d2"))
			kind[f] = q
		for n in 110:
			Feel.clock += .05
			for f in figs:
				if f.feel == "" and n % 10 == 0:
					Feel.on(kind[f][0], f, kind[f][1], true)
				f.update(.05, 0., "idle", 0., .02, 0.)
			cam.look_at_from_position(Vector3(0, 2.2, 7.7), Vector3(0, 1.22, 0))
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_png("%s/mv-row-%03d.png" % [a[0], n])
	elif a[1] == "feels": # each feeling from beginning to end: <who> <feeling,feeling>
		var f := person(a[2], 0., 0., .3)
		var n := 0
		for k in a[3].split(",") if a.size() > 3 else Feel.ORDER:
			f.show_feel(k)
			for i in int((Feel.ALL[k].t + .5) * 20.):
				Feel.clock += .05
				f.update(.05, 0., "idle", 0., .02, 0.)
				cam.look_at_from_position(Vector3(0, 1.4, 5.0), Vector3(0, .8, 0))
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_png("%s/mv-feels-%03d.png" % [a[0], n])
				n += 1
	elif a[1] == "swing": # hair and hems as far as they ever go: to the side, ahead, back
		var l := ["minseo", "gangjae", "yuchan", "gwen", "thresh", "frieren", "beatrice", "makima", "lumi"]
		for i in l.size():
			person(l[i], -4.2 + i * 1.05, 0., .3)
		cam.look_at_from_position(Vector3(0, 1.7, 9.6), Vector3(0, .8, 0))
		cam.fov = 32.
		for n in 4:
			for f in figs:
				f.update(.05, 0., "idle", 0., .02, 0.)
				var to: Vector3 = [Vector3.ZERO, Vector3(.17, .03, 0), Vector3(-.12, 0, .068), Vector3(0, .09, -.14)][n]
				for m in f.loose.hair:
					m.set_instance_shader_parameter("swing", to)
				for m in f.loose.cloth:
					m.set_instance_shader_parameter("swing", to * .5)
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_viewport().get_texture().get_image().save_png("%s/swing-%d.png" % [a[0], n])
	elif a[1] == "trip": # up six steps, a turn, a run, a stop, a hop up and down: one or more people, one after another
		var stone := Color("#d3c9b6")
		for i in 6:
			slab(Vector3(2.2 + i * .6, .1 + i * .1, 0), Vector3(.6, .2 + i * .2, 1.8), stone.darkened(.04 * (i % 2)))
		slab(Vector3(7.6, .6, 0), Vector3(4.8, 1.2, 1.8), stone)
		slab(Vector3(12.4, .3, 0), Vector3(4.8, .6, 1.8), Color("#a9bd78"))
		var n := 0
		for who in a[2].split(","):
			var f := person(who, .2, 0., PI / 2)
			var x := .2
			var v := 0.
			var face := PI / 2
			var y := 0.
			var hop := {}
			# until x, speed
			for leg in [[1.7, 3.2], [5.6, 2.3], [8.4, 6.4], [8.9, 0.], [6.4, -3.2], [9.9, 5.6], [10.6, 0., "hop"], [12.6, 3.2], [14.0, 0., "hop"], [14.0, 0., "rest"]]:
				var took := 0.
				if leg[1] == 0. and leg.size() == 2:
					f.fast = 2. # as after a longer run
				if leg.size() > 2 and leg[2] == "hop":
					hop = {t = 0., x0 = x, y0 = y}
				while true:
					took += .04
					var want: float = -PI / 2 if leg[1] < 0. else PI / 2
					if hop:
						hop.t += .04
						var u := clampf((hop.t - .12) / .36, 0., 1.)
						x = lerpf(hop.x0, hop.x0 + 1.3, u)
						var y1 := _floor(hop.x0 + 1.3)
						y = lerpf(hop.y0, y1, smoothstep(0., .8, u) if y1 > hop.y0 else smoothstep(.25, 1., u)) + 1.2 * u * (1. - u)
						f.hop = hop.t
						if hop.t > .65:
							hop = {}
							f.hop = -1.
					else:
						v = lerpf(v, absf(leg[1]), 1. - exp(-.04 * 11.))
						x += sin(face) * v * .04
						y = lerpf(y, maxf(_floor(x), _floor(x + .24 * sin(face)) if x < 5.4 and v > .3 else 0.), 1. - exp(-.04 * 16.))
					f.aim = angle_difference(face, want) if v > .2 and leg[1] != 0. else 0.
					face = lerp_angle(face, want + (.02 if absf(angle_difference(face, want)) > 3. else 0.), 1. - exp(-.04 * 12.)) if leg[1] != 0. else face
					var on := x > 1.9 and x < 5.5
					f.climb = sin(face) if on else 0.
					f.rung = (x - 1.9) / .6
					f.root.position = Vector3(x, y, 0)
					f.root.rotation.y = face
					f.update(.04, v, "idle", 0., 0., 0.)
					cam.look_at_from_position(Vector3(x + .3, y + 1.6, 5.6), Vector3(x + .3, y + .75, 0))
					await process_frame
					await RenderingServer.frame_post_draw
					root.get_viewport().get_texture().get_image().save_png("%s/mv-trip-%03d.png" % [a[0], n])
					n += 1
					if hop.is_empty() and (leg.size() > 2 and leg[2] == "hop" or leg.size() > 2 and took > 1.1 or leg.size() == 2 and leg[1] == 0. and took > 2.0 or leg[1] > 0. and x >= leg[0] or leg[1] < 0. and x <= leg[0]):
						break
			f.root.visible = false
	else:
		# [seconds, act, speed, pose or habit]
		var walk := a[1] == "walk"
		var plan: Array = [[.5, "idle", 0.], [2.2, "idle", 3.2], [1.6, "idle", 6.4], [1.3, "idle", 0.]] if walk else [[.3, "idle", 0.], [1.9, "sit", 0., "cross"], [1.1, "sit", 0., "hug"], [1.2, "sit", 0., "out"], [.9, "idle", 0.], [2.7, "idle", 0., 0], [2.3, "idle", 0., 1], [3.3, "idle", 0., 2], [2.5, "idle", 0., 3]]
		var f := person(a[2] if a.size() > 2 else "minjae", 0., 0., 1.15 if walk else .35)
		var n := 0
		var v := 0.
		for s in plan:
			if s.size() > 3 and s[3] is String:
				f.pose = s[3]
				if f.sit_u > .9:
					f.sit_u = .76
			elif s.size() > 3:
				f.fid = s[3]
				f.fid_t = 0.
			for i in int(s[0] * 20.):
				v = lerpf(v, s[2], 1. - exp(-.05 * 11.))
				f.root.position += Vector3(sin(f.root.rotation.y), 0, cos(f.root.rotation.y)) * v * .05
				f.update(.05, v, s[1], 0., 0., 0.)
				var c := f.root.position
				cam.look_at_from_position(c + Vector3(0, 1.5, 5.2), c + Vector3(0, .72, 0))
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_viewport().get_texture().get_image().save_png("%s/mv-%s-%03d.png" % [a[0], a[1], n])
				n += 1
	quit()

func _floor(x: float) -> float:
	if x < 1.9 or x > 14.8:
		return 0.
	return (floorf((x - 1.9) / .6) + 1.) * .2 if x < 5.5 else 1.2 if x < 10. else .6

## Just enough of the game around two pairs of hands.
class Stand extends Node3D:
	class Who:
		var p := Vector2.ZERO
		var a := 0.
		var act := "idle"
		var fig: Figure
	class Air:
		var clock := 0.
	class Told:
		func gain(_t: String) -> void: pass
	var P := Who.new()
	var sky := Air.new()
	var hud := Told.new()
	var purse := Purse.new()
	var isle := Goods.isle
	func face(_o, _p) -> void: pass
	func glide(_p) -> void: pass
	func keep() -> void: pass
	func toast(_t) -> void: pass
