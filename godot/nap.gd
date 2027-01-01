class_name Nap extends Node
## Bed. You pull the quilt up and sleep; the game wakes you there with a yawn and a stretch, and puts you there again when you leave it.
const UP := -.27 # the quilt's edge when it is under the chin, from the middle of the bed
const WAIST := .13
const OFF := .52
const DOWN := .08 # the hips a little below the middle, so that the head is on the pillow
const CHEST := -.12
var main: Node3D
var bed := {}
var step := "" # in, asleep, stir, up; "" is on your feet
var t := 0.
var top := 0.
var body := 0.
var tip := .4 # how far down it looks: into the face of one who lies, across to one who sits
var near := 0. # how close the camera comes
var after := Callable() # what comes once you are asleep: the first page, or the end
var off := Callable() # somebody waits beside the bed: what comes if you get up after all. With it you stay asleep until give_up()
var held := false # `after` has been called, and you sleep on while things are brought to their end
var bye := 0.
var own_ := false # it is this that puts you on your feet and to bed again, and not you
var dark := ColorRect.new()
var word := Label.new()
var zs: Array[Label3D] = []

func setup(m: Node3D) -> void:
	main = m
	dark.color = Color("#141c2c")
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.modulate.a = 0.
	dark.z_index = 40
	main.hud.root.add_child(dark)
	main.hud._label(word, 38, Color("#fff4dc"), Color(0, 0, 0, 0), main.hud.sign_font)
	word.add_theme_color_override("font_outline_color", Color(.08, .11, .17, .85))
	word.add_theme_constant_override("outline_size", 14)
	word.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	word.offset_bottom = -64
	word.offset_top = -64
	word.grow_vertical = Control.GROW_DIRECTION_BEGIN
	word.grow_horizontal = Control.GROW_DIRECTION_BOTH
	word.z_index = 41
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	word.modulate.a = 0.
	word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main.hud.root.add_child(word)
	for i in 3:
		var z := Label3D.new()
		z.text = "z"
		z.font = main.hud.sign_font
		z.font_size = 96
		z.pixel_size = .0011 + .0005 * i
		z.outline_size = 22
		z.modulate = Color("#fff8e8")
		z.outline_modulate = Color("#27696f")
		z.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		z.no_depth_test = true
		z.visible = false
		main.add_child(z)
		zs.append(z)

func quilt() -> Quilt:
	return bed.n.find_child("Quilt", true, false) if bed and is_instance_valid(bed.get("n")) else null
## Your own bed on the ground floor: [thing], or nothing if you have put it away.
func own() -> Dictionary:
	for it in main.haul.all:
		if it.has("room") and Haul.KINDS[it.k].has("lie"):
			return it
	return {}
func _lie(it: Dictionary, side: float) -> void: # flat on the back, at once
	var P = main.P
	_feet()
	bed = it
	var way := Vector2(sin(it.a), cos(it.a))
	P.goal = null
	P.act = "sit"
	P.fig.pose = "snug"
	P.fig.bed = Haul.KINDS[it.k].seat
	P.fig.sit_u = 1.
	P.want = it.a
	P.a = it.a
	P.v = 0.
	P.p = it.p + Vector2(way.y, -way.x) * side + way * DOWN
	P.slip = Vector2.ZERO

# ---- going to sleep
## You have just climbed in: main.homes.lie_down has put you there.
func into(it: Dictionary) -> void:
	bed = it
	step = "in"
	t = 0.
	var q := quilt()
	top = q.made if q else 0.
## Asleep already, and it is morning, whatever the clock says.
func morning() -> bool:
	var it := own()
	if it.is_empty():
		return false
	_lie(it, 0.)
	step = "stir"
	t = 0.
	top = UP
	body = 1.
	near = 1.
	main.P.fig.clip = "sleep"
	return true
## Home to bed from wherever you are, and then `then`.
func night(then: Callable, off_ := Callable()) -> void:
	if main.going: # the window is being shut already
		return
	if off.is_valid(): # something else after all: the one who waited goes home, and you sleep on
		var o := off
		off = Callable()
		held = false
		after = then
		bye = minf(bye, 2.4)
		o.call()
		return
	if after.is_valid(): # asked twice: still one going to bed. What was asked last is what comes, and a little sooner
		after = then
		bye = maxf(bye, 2.4)
		return
	main.ride.away()
	var safe: bool = main.keep()
	after = then
	off = off_
	held = false
	bye = 0.
	_bars(false)
	word.text = "잘 자요, %s.\n%s" % [main.NAMES[main.me.who], "오늘 한 일은 모두 적어 두었어요." if safe else "그런데 오늘 한 일을 적지 못했어요. 걸으면 다시 깨요."]
	if step != "asleep":
		step = "home"
		t = 0.
func _feet() -> void:
	var was := own_
	own_ = true
	main.stop()
	own_ = was
func _home() -> bool: # behind the dark
	main.play.empty()
	main.play.leave()
	main.haul.leave()
	if main.book.visible:
		main.book.close()
	_feet()
	main.hud.note("", "")
	main.homes.deco = false
	var id: String = main.homes.my_home()
	if main.shop.id != id:
		main.shop.going = {}
		main.shop.lay_floor(id)
		main.go(main.shop.mats[id])
		main.shop.step(0.)
	main.c.yaw = 0.
	main.c.pitch = .36
	var it := own()
	if it.is_empty():
		return false
	_lie(it, 0.)
	step = "in"
	t = .9
	top = OFF
	body = 1.
	near = 1.
	main.P.fig.clip = "tuck"
	return true

# ---- getting up
func rise() -> void:
	_call_off()
	if step == "asleep":
		step = "stir"
		t = 3.6 # no dawdling: straight to the yawn
func _bars(on: bool) -> void:
	for b in main.hud.bars:
		b.visible = on
## Up again, by whatever door: E, a step, a word to the others. What was to come once you slept does not come.
func _call_off() -> void:
	if not after.is_valid():
		return
	drop()
	main.toast("그럼 조금 더 놀아요")
## What was to come once you slept is taken back, whole and once: nothing of it waits for the next time you lie down.
func drop() -> void:
	after = Callable()
	held = false
	bye = 0.
	var o := off
	off = Callable()
	if o.is_valid():
		o.call()
	word.modulate.a = 0.
	_bars(true)
func leave() -> void: # on your feet, however it came about
	if step == "":
		return
	if own_ or step == "home" and not held and not main.shop.going.is_empty(): # not you: you are being put to bed, or a door is just being gone through
		return
	_call_off() # you walked off: not going after all
	step = ""
	if main.P.fig.clip in ["tuck", "sleep", "toss", "yawn", "rub", "stretch"]:
		main.P.fig.clip = ""
## Nothing came of it: whoever waited says so, and you wake.
func give_up() -> void:
	if not held:
		return
	after = Callable()
	off = Callable()
	held = false
	word.modulate.a = 0.
	_bars(true)
	if step == "home":
		step = ""
		dark.modulate.a = 1. # and it lifts
	else:
		rise()
## You sleep, and it has been said to whoever waits. The words change; the rest is as it was.
func _hold() -> void:
	held = true
	word.text = "기록을 섬에 맞추고 있어요.\n걸으면 다시 깨요."
	after.call()
func _busy() -> bool: # anything but lying still
	return main.book.visible or main.talking or main.hud.typing() or main.hud.moods.visible or main.c.wide or main.hud.menu.visible or main.title.visible or step == "home" and main.P.v > .1
func over() -> void: # the room is gone
	leave()
	bed = {}
	near = 0.

func _clip(k: String) -> void:
	if main.P.fig.clip != k:
		main.P.fig.clip = k
func run(dt: float) -> void:
	var P = main.P
	t += dt
	var q := quilt()
	var goal := top
	var pace := 5.
	match step:
		"home" when held: # no bed to lie in: one stands in the dark for so long
			dark.modulate.a = 1.
			word.modulate.a = move_toward(word.modulate.a, 1., dt * 2.)
		"home":
			dark.modulate.a = smoothstep(0., .45, t)
			if t > .5:
				own_ = true
				var there := _home()
				own_ = false
				if not there: # no bed to go to
					if off.is_valid():
						_hold()
					else:
						_end()
				return
		"in":
			if t < .9:
				goal = OFF
				pace = 9.
				body = move_toward(body, 1. if t > .5 else 0., dt * 3.)
			else:
				P.fig.pose = "snug"
				_clip("tuck")
				var u := t - .9
				goal = OFF if u < .55 else UP
				pace = 6.5
				if u > 1.7:
					step = "asleep"
					t = 0.
					_clip("sleep")
					if main.keep() and not after.is_valid():
						main.toast("포근해요. 지금까지 한 일은 적어 두었어요")
		"asleep":
			goal = UP
			_clip("sleep")
			if held:
				word.modulate.a = move_toward(word.modulate.a, 1., dt * 2.)
				dark.modulate.a = move_toward(dark.modulate.a, .82, dt * 2.)
			elif after.is_valid():
				if off.is_valid() and _busy(): # and if somebody waits, this comes before them, however near you were
					rise()
					return
				bye += dt
				word.modulate.a = smoothstep(.2, .8, bye) * (1. - smoothstep(3.1, 3.6, bye))
				dark.modulate.a = maxf(dark.modulate.a, smoothstep(2.4, 3.6, bye))
				if bye > 3.8:
					if off.is_valid():
						_hold()
					else:
						_end()
					return
		"stir": # asleep; turns this way and that; a yawn; up on the seat of the trousers; the eyes; and the arms as high as they go
			if t < 1.5:
				goal = UP
				_clip("sleep")
			elif t < 3.6:
				_clip("toss")
			elif t < 5.7:
				goal = CHEST # one hand comes out
				_clip("yawn")
			elif t < 7.5:
				P.fig.pose = "bedup"
				goal = WAIST
				_clip("rub")
			elif t < 10.2:
				P.fig.pose = "bedup"
				goal = WAIST
				_clip("stretch")
			else:
				step = "up"
				P.fig.clip = ""
				P.fig.smile = 2.5
				main.toast({day = "잘 잤어요, %s? 볕이 좋아요", dusk = "낮잠이 길었네요, %s. 노을이 져요", night = "%s, 별이 많이 떴어요"}[main.sky.time] % main.NAMES[main.me.who])
		"up":
			goal = WAIST
		"":
			body = move_toward(body, 0., dt * 4.)
			if q:
				goal = OFF if t < .1 else q.made # and made again behind you
				pace = 2.2
	if held and _busy(): # you have thought of something else: that comes first
		if step == "asleep":
			rise()
		else:
			leave()
	if step == "":
		near = lerpf(near, 0., 1. - exp(-dt * 2.4))
	else:
		near = lerpf(near, .55 if step == "up" else 1., 1. - exp(-dt * 1.8))
		if step != "home" and not (P.act == "sit" and P.fig.bed > 0.):
			leave()
	if dark.modulate.a > 0. and step != "home" and not (step == "asleep" and after.is_valid()): # it is dark only on the way home and on the way out
		dark.modulate.a = move_toward(dark.modulate.a, 0., dt * 2.)
	tip = lerpf(tip, .98 if P.fig.pose == "snug" else .36, 1. - exp(-dt * (1.6 if near > .3 else 9.)))
	top = lerpf(top, goal, 1. - exp(-dt * pace))
	if q:
		var x: float = (P.p - bed.p as Vector2).rotated(bed.a).x if step != "" else 0.
		q.lay(top, body, x, sin(P.fig.t * 1.3) if step == "asleep" or step == "stir" and t < 3.6 else 0.)
	_zs(step == "asleep" and t > .8 or step == "stir" and t < 1.4)
func _zs(on: bool) -> void:
	var way := Vector2(sin(main.P.a), cos(main.P.a))
	var head: Vector2 = main.P.p - way * .42
	for i in 3:
		zs[i].visible = on
		if on:
			var u := fposmod(main.P.fig.t * .26 + i / 3., 1.)
			zs[i].position = Vector3(head.x + .22 + .2 * u + .05 * sin(u * 9.), main.P.fig.root.position.y + 1.0 + .62 * u, head.y)
			var a := smoothstep(0., .2, u) * (1. - smoothstep(.65, 1., u))
			zs[i].modulate.a = a
			zs[i].outline_modulate.a = a
func _end() -> void:
	var f := after
	after = Callable()
	word.modulate.a = 0.
	_bars(true)
	leave()
	bed = {}
	near = 0.
	body = 0.
	dark.modulate.a = 0.
	if f.is_valid():
		f.call()

# ---- when it cannot be written down, and while the island is being told
var card: PanelContainer
var tries := 0
func waiting() -> void:
	dark.mouse_filter = Control.MOUSE_FILTER_STOP
	dark.modulate.a = .82
	word.modulate.a = 1.
	word.text = "이 기기에는 저장했어요.\n섬에는 아직 확인 중이에요."
## Nothing is shut over something that is not written down, unless you say so yourself.
func unsaved() -> void:
	tries = tries + 1 if card else 0
	_card_off()
	card = PanelContainer.new()
	card.z_index = 45
	card.add_theme_stylebox_override("panel", Hud.flat(Hud.CREAM, 26, Vector2(36, 26)))
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)
	main.title._line(v, "아직 저장하지 못했어요", 32, Hud.INK_, main.hud.sign_font)
	main.title._line(v, "컴퓨터에 빈자리가 있는지 봐 주세요. 지금까지 한 일은 게임 안에 그대로 있어요.", 20, Color("#7d7164"))
	var again: Button = main.title._button("다시 저장하고 끝내기", main.bye, true, 420.)
	v.add_child(again)
	var l := [main.title._button("돌아가기", _back, false, 200.)]
	if tries: # it has been tried again and there is no room: nobody is held here
		l.append(main.title._button("저장 없이 끝내기", main.the_end, false, 240.))
	v.add_child(main.title._row(l))
	main.hud.root.add_child(card)
func _back() -> void:
	tries = 0
	_card_off()
func _card_off() -> void:
	if card:
		card.queue_free()
	card = null
