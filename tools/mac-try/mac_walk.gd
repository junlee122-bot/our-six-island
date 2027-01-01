extends Node
## 계측용 사본에만 들어간다(전달판에는 없다). 사람이 하는 순서로 놀며 단계마다 한 줄과 사진 한 장을 남긴다.
## MAC_OUT: 남길 폴더. 꺼지면 마지막 줄이 어디까지 갔는지 말해 준다. 한 단계가 너무 길면 "멈춤"이라고 적는다.
var out := OS.get_environment("MAC_OUT")
var m: Node3D
var n := 0
func _ready() -> void:
	if out == "":
		return
	process_mode = PROCESS_MODE_ALWAYS
	say("창", true, {screen = DisplayServer.get_name(), driver = RenderingServer.get_current_rendering_driver_name(), method = RenderingServer.get_current_rendering_method(), device = RenderingServer.get_video_adapter_name(), size = str(DisplayServer.window_get_size()), user = OS.get_user_data_dir().replace(OS.get_environment("HOME"), "~")})
	if not await till(func(): return get_tree().current_scene and get_tree().current_scene.has_method("begin"), 420.):
		return stuck("섬 펼치기")
	m = get_tree().current_scene
	if not await till(func(): return m.title.step == "press", 300.):
		return stuck("첫 화면")
	await shot("첫 화면", true, {atomic = m.sky.can(), title = get_window().title, sdfgi = m.sky.env.sdfgi_enabled, fog = m.sky.env.volumetric_fog_enabled, hangul = m.hud.sign_font.has_char("섬".unicode_at(0))})
	m.title.go("list")
	await wait(1.)
	var first: bool = m.title.new_here
	if first: # 이름표를 고르고 '맞아요'까지
		m.title.go("who")
		await wait(2.)
		await shot("친구 고르기")
		m.become("minjae")
		m.me = m.own("minjae")
		m.put_on(m.me)
	var had: int = m.purse.mine().beom
	m.title.enter()
	if m.title.step == "look": # 배에 오르기 전에 첫 모습을 정하는 자리
		await wait(3.)
		await shot("첫 모습 정하기")
		m.title.boarding.go({})
	if not await till(func(): return not m.title.visible, 60.):
		return stuck("들어가기")
	await wait(6.)
	if first:
		await shot("첫 배", m.story.arrival.stage != "", {stage = m.story.arrival.stage})
		m.story.stop()
		m.story.arrival._note(3) # 첫날은 여기까지: 다음에 켜면 집에서 깬다
	else:
		await till(func(): return m.shop.inside() and m.shop.going.is_empty(), 40.)
		await wait(2.)
		await shot("내 집에서 깨기", m.shop.inside(), {room = m.shop.id})
	say("같은 친구", m.me.who == "minjae", {who = m.me.who, beom = had, again = not first})
	if not first:
		say("지난번 설정이 그대로", Prefs.now.calm == true)
	m.shop.going = {}
	m.go(Vector2(1., 6.5))
	await wait(6.)
	await shot("광장", not m.shop.inside(), {at = str(m.P.p)})
	var from: Vector2 = m.P.p # 진짜 자판처럼 앞으로 걷는다
	key(KEY_W, true)
	await till(func(): return m.P.p.distance_to(from) > .6, 25.)
	key(KEY_W, false)
	await shot("자판으로 걷기", m.P.p.distance_to(from) > .5, {far = snappedf(m.P.p.distance_to(from), .1)})
	m.go(m.shop.mats["bakery"])
	await till(func(): return m.shop.inside() and m.shop.going.is_empty() and m.shop.room, 30.)
	await wait(5.)
	await shot("빵집 안", m.shop.inside(), {room = m.shop.id})
	m.go(Vector2(0., 14.))
	m.P.a = 0.
	m.P.want = 0.
	await wait(2.)
	m.doing("fish")
	var got := await till(func():
		m.sea.bot = true
		if m.P.act == "idle":
			m.doing("fish")
		return m.sea.phase == "show", 150.)
	await shot("물고기 낚기", got, {kind = m.sea.kind, cm = m.sea.cm})
	m.stop()
	m.call_menu()
	await wait(1.)
	await shot("메뉴와 설정", m.hud.menu.visible)
	Prefs.put("calm", first)
	say("설정 적기", Prefs.now.calm == first)
	m.call_menu()
	for s in [["day", "rain"], ["night", "clear"]]:
		m.choose(s[0], s[1], true)
		await wait(2.)
		await shot({day = "비 오는 낮", night = "맑은 밤"}[s[0]])
	m.purse.mine().beom = had + 7
	say("기록 적기", m.keep(), {beom = m.purse.mine().beom})
	say("끄기 시작", true)
	m.bye()

func key(k: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout
func till(f: Callable, s: float) -> bool:
	var end := Time.get_ticks_msec() + int(s * 1000.)
	while Time.get_ticks_msec() < end:
		if f.call():
			return true
		await get_tree().process_frame
	return false
func stuck(what: String) -> void:
	await shot(what, false, {stuck = true})
	get_tree().quit(3)
func shot(what: String, fine := true, d := {}) -> void:
	await RenderingServer.frame_post_draw
	d.pic = "%02d.png" % n
	var im := get_viewport().get_texture().get_image()
	if im:
		im.resize(960, int(960. * im.get_height() / im.get_width()))
		im.save_png(out.path_join(d.pic))
	say(what, fine, d)
func say(what: String, fine: bool, d := {}) -> void:
	var at := out.path_join("walk.jsonl")
	var f := FileAccess.open(at, FileAccess.READ_WRITE) if FileAccess.file_exists(at) else FileAccess.open(at, FileAccess.WRITE)
	f.seek_end()
	d.merge({n = n, what = what, ok = fine, t = Time.get_ticks_msec() / 1000., q = m.sky.quality if m else -1, fps = Engine.get_frames_per_second()})
	f.store_line(JSON.stringify(d))
	f.close()
	n += 1
