extends SceneTree
## b9d8d03. Baseline and opt-in design assertions. Use an offline test checkout only.
## godot --headless --path godot --script check_coast_walk.gd [-- target]
var m
var bad := 0
var target := false
func _init() -> void:
	target = "target" in OS.get_cmdline_user_args()
	go.call_deferred()
func check(b: bool, what: String) -> void:
	if not b:
		bad += 1
		print("FAIL ", what)
func go() -> void:
	var cfg = JSON.parse_string(FileAccess.get_file_as_string("res://server.json"))
	if not cfg is Dictionary or cfg.get("url","!") != "":
		print("Use offline source only.")
		quit(2)
		return
	var dir := "user://coast_walk_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var script := GDScript.new()
	script.source_code = "extends \"res://main.gd\"\nfunc kept() -> bool: return true\nfunc book_at() -> String: return \"%s/island.json\"\nfunc _lay_all() -> void: pass\n" % dir
	if script.reload() != OK:
		quit(2)
		return
	m = Node3D.new()
	m.set_script(script)
	root.add_child(m)
	await process_frame
	await process_frame
	m.set_process(false)
	m.G.wait = 1e6
	m.begin()
	m.alone = 9999.
	m.play.bugs.wait = 9999.
	print("ROOM_IDS ",Shop.order_())
	print("SLOTS count=", Shop.order_().size(), " end=", Shop.order_().slice(50))
	var door_count := 0
	for b in m.isle.info.places:
		if not b.id in ["fortune","weather","orchard"]:
			continue
		door_count += 1
		var p := Vector2(b.door[0],b.door[1])
		var a := Vector2(sin(b.r),cos(b.r))
		var exit_point := p
		for j in 12:
			if Place.stand(exit_point,.3):
				break
			exit_point += a * .2
		var free := 0
		for j in 11:
			if Place.stand(exit_point + a * (.2*j),.3):
				free += 1
		var access = m.shop.doors.filter(func(d): return d.p.distance_to(p) < .02)
		print("DOOR ",b.id," p=",p," safe=",exit_point," approach=",free,"/11 linked=",access.size())
		check(Place.stand(exit_point,.3), "walkable outside "+b.id)
		if target:
			check(access.size()==1, "single linked entry "+b.id)
	check(door_count==3,"3 outer buildings")
	var walkway := Vector2(13.5,36.9)
	for j in 28:
		var ahead := walkway + Vector2(0,-.1)
		walkway=Place.slide(walkway,ahead,Place.walk_y(walkway.x,walkway.y))
	print("DECK slide from (13.5,36.9) 28 x 0.10 -> ",walkway)
	check(walkway.distance_to(Arrival.DOCK)<.03,"pier walk")
	for j in 15:
		var z := 34. + j * .5
		print("PIER z=%.1f y=%.3f stand=%s" % [z,Place.walk_y(13.5,z),Place.stand(Vector2(13.5,z),.30)])
	shore()
	await process_frame
	for w in ["gangjae","minjae","hohyeon"]:
		for hz in [20,30,60,120]:
			land(w,hz)
			await process_frame
	print("MODE ",("target" if target else "baseline")," problems=",bad)
	m.story.stop()
	m.queue_free()
	await process_frame
	quit(1 if bad else 0)
func shore() -> void:
	var n := 0
	var nose := 0
	var shakes := 0
	var dry := 0
	var r := RandomNumberGenerator.new()
	r.seed = 19
	var distances := {}
	var max_over := 0.
	for i in 50000:
		if n>=24: break
		var p := Vector2(r.randf_range(-190,190),r.randf_range(-90,160))
		if not Place.stand(p,.3): continue
		m.P.p = p
		m.P.a = r.randf() * TAU
		var q = m.play.edge()
		if q == null: continue
		var d := (p - q as Vector2).normalized()
		m.P.p = q
		m.P.v = 1.5
		m.P.act = "swim"
		m.play.deep=false
		m.play.job={}
		m.play.dip={}
		m.play.wet=true
		m.play.y=Place.water(q.x,q.y)-.88
		m.P.fig.clip=""
		for j in 60:
			m.play.paddle(d,false,.05)
			if not m.play.dip.is_empty(): break
		if not m.play.dip.get("out",false): continue
		var dist: float = m.play.dip.from.distance_to(m.play.dip.to)
		var end: Vector2 = m.play.dip.get("top", m.play.dip.to) # up a bank without a stop, as the rule of the waterside has it
		distances[snappedf(dist,.1)]=int(distances.get(snappedf(dist,.1),0))+1
		n += 1
		var pinched: bool = m.P.fig.clip == "hold_nose"
		for j in 90:
			if m.play.dip.is_empty(): break
			var top: float = m.play.dip.y1
			m.play._dipping(1./60.)
			max_over=maxf(max_over,m.play.y-top)
			pinched=pinched or m.P.fig.clip=="hold_nose"
		nose += int(pinched)
		dry += int(not m.play.wet and m.play.dip.is_empty() and m.P.p.distance_to(end)<.01 and Place.stand(end,.3))
		shakes += int(m.P.fig.clip=="shake")
	print("SHORE n=",n," nose=",nose," shake=",shakes," dry=",dry," lengths=", distances," above_end_max=",max_over)
	check(n==24 and dry==n,"24 valid exits")
	if target: check(nose==0,"outbound clip must not pinch nose")
	m.play.dip={}
	m.play.job={}
	m.play.wet=false
	m.P.fig.clip=""
	m.P.act="idle"
func land(who: String,hz: int) -> void:
	var ar: Arrival = m.story.arrival
	m.story.stop()
	m.purse.clear()
	m.reread()
	m.title.open()
	m.become(who)
	m.choose("day","clear",true)
	m.title.enter()
	if m.title.boarding.visible:
		m.title.boarding.go({})
		m.title.sail()
	else:
		m.title.wake()
	m.choose("day","clear",true)
	for i in 500:
		if ar.stage=="land": break
		m.tick(.05)
		if m.story.mode=="talk":
			m.next_line()
			if m.story.mode=="talk": m.next_line()
	if ar.stage!="land":
		check(false,"did not get to land "+who)
		return
	var start: Vector3 = m.P.fig.root.position
	var delta_pos := 0.
	var peak := 0.
	var stride := 0.
	var frames := 0
	var phase0: float=m.P.fig.phase
	var ypeak := 0.
	while ar.stage=="land" and frames<hz*6:
		var old: Vector3 = m.P.fig.root.position
		m.tick(1./hz)
		var v: Vector3 = m.P.fig.root.position
		var len_ := Vector2(v.x-old.x,v.z-old.z).length()
		peak = maxf(peak,len_*hz)
		stride = maxf(stride,m.P.stride)
		ypeak = maxf(ypeak,v.y)
		delta_pos+=len_
		frames+=1
	var p: Vector3=m.P.fig.root.position
	var err:=Vector2(p.x,p.z).distance_to(Arrival.DOCK)
	print("LAND %s %dHz dist=%.3f peak=%.3f elapsed=%.3f strideMax=%.3f phaseDelta=%.3f yPeak=%.3f endErr=%.4f start=%s" % [who,hz,delta_pos,peak,float(frames)/hz,stride,m.P.fig.phase-phase0,ypeak,err,start])
	check(ar.stage=="pier" and err<.02 and delta_pos>0., "finish on pier "+who)
	if target: check(peak<=3.4,"peak over 3.4m/s "+who)
