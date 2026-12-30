extends SceneTree
## A friend walking a circle on a good line, a rough one and a very bad one: do you see them walk, or stumble?
##   godot --headless --path godot --script check_mates.gd      in real time, about half a minute
const FAST := 3.2
var bad := 0
func ok(what: String, yes: bool) -> void:
	bad += int(not yes)
	print("  ok   " if yes else "PROBLEM ", what)
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	var m = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for q in [["good", 8., 10., 0., .3, 1.25], ["rough", 60., 90., .01, .55, 1.5], ["very bad", 120., 200., .03, 1.3, 2.6]]: # its name, least delay, how much it shakes, how often it stands still; how far behind they may be, how much faster than they walk they may seem
		var f := Mate.new(m, "dowon")
		f.fig.root.visible = false
		var word := [] # [when it arrives, message]
		var due := 0.
		var from := Time.get_ticks_msec()
		var sent := -100
		var was := Vector2.INF
		var t0 := from
		var worst := 0.
		var back := 0
		var stood := 0
		var n := 0
		var behind := 0.
		while Time.get_ticks_msec() - from < 8000:
			var now := Time.get_ticks_msec()
			if now - sent >= 100:
				sent = now
				var u := (now - from) * .001 * FAST / 6.
				due = maxf(due, now + q[1] + rng.randf() * q[2] + (450. if rng.randf() < q[3] else 0.))
				word.append([due, {at = {p = [cos(u) * 6., 2., sin(u) * 6., atan2(-sin(u), cos(u)), FAST], s = now}}])
			while word and word[0][0] <= now:
				f.see(word.pop_front()[1])
			var dt := maxf(.001, (now - t0) * .001)
			t0 = now
			f._where(dt)
			if now - from > 1500 and was != Vector2.INF and dt < .1:
				var u := (now - from) * .001 * FAST / 6.
				var seen := atan2(f.p.y, f.p.x)
				var before := atan2(was.y, was.x)
				var step := angle_difference(before, seen) * 6. / dt
				n += 1
				worst = maxf(worst, step)
				back += int(step < -.3)
				stood += int(step < FAST * .15)
				behind = maxf(behind, angle_difference(seen, u) * 6. / FAST)
			was = f.p
			await create_timer(.015).timeout
		ok("%s: at most %.2fs behind, never faster than %.1f times a walk, backward %d, standing %d of %d; shown %d ms late" % [q[0], behind, worst / FAST, back, stood, n, f.late], behind < q[4] and worst < FAST * q[5] and back == 0 and stood < n * (.02 if q[3] == 0. else .06))
		f.free_()
	print("problems ", bad)
	quit(1 if bad else 0)
