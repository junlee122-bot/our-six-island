class_name CardTable extends Node3D
## The table in the 허풍 주점. The rules are LiarsBar's; here are the seats, the cards, the eyes, the buttons and the standings.
## Until there is a server the match is dealt on this computer and the other three are neighbours; what they do comes only from what they may see.
const AT := Vector2(.7, .45)
const REACH := 1.28
const SEAT := .48
const FOLK := ["fortune", "hyungman", "volibas"]
const NAMES := {fortune = "미스 포츈", hyungman = "신형만", volibas = "볼리바스"}
const TELL := {fortune = .7, hyungman = .8, volibas = .6} # how often a habit tells the truth
const POINTS := {4: [5, 3, 2, 1], 3: [4, 2, 1], 2: [3, 1]}
const BEST := 10 # the ten best evenings of a season count, so nobody has to come every day
const FACES := {K = 0, Q = 1, A = 2, J = 3, back = 4}
const CAPTAIN := {
	start = ["어서 와, 허풍 주점이다! 오늘 밤 제일 뻔뻔한 얼굴은 누굴까. 다하하!", "코르크는 방금 내가 넣었다. 뒤돌아서 넣었으니 나도 어느 칸인지 모른다.", "자리 잡았으면 시작하자. 여긴 웃으면서 속이는 사람이 이기는 데다."],
	round = ["이번 판 오늘의 카드는 {card}다.", "{card}! 자, 누가 제일 시치미를 잘 떼나 보자.", "오늘의 카드는 {card}. 얼굴 표정 관리 잘해라."],
	play = ["{name:이가} {n}장이래.", "{n}장이라… 배짱 좋네. 하하!", "{name}, {n}장 내려놨다."], mine = ["네 차례다. 웃으면서 “전부 {card}”라고 우겨 봐.", "네 차례다. 한 장에서 석 장까지다."],
	doubt = ["{prev}, {n}장이래. 믿을래, 말래?", "네 차례다. 수상하면 종을 쳐라."], forced = ["다른 사람 손이 다 비었다. 이번엔 “거짓말!”만 할 수 있어."], wait = ["{name} 차례다.", "{name:이가} 카드를 고르는 중이다. 느긋하게 기다리자."],
	truth = ["진짜였네! 이번엔 {shooter:이가} 당길 차례다.", "전부 진짜! {shooter}, 뻥총 앞으로."], lie = ["뻥이었구나! {shooter}, 뻥총 앞으로. 하하!", "들켰네! {shooter:이가} 당길 차례다."],
	trigger = ["천천히, 숨 한 번 쉬고.", "떨리지? 그 떨림까지가 이 판의 재미다.", "{shooter}, 하늘로 대고 당겨."], pull = ["네가 당길 차례다. 하늘로 대고, 숨 한 번 쉬고.", "허풍은 사람한테, 코르크는 하늘로. 당겨 봐."],
	safe = ["딸깍! 살았다! 다하하!", "하늘이 도왔네.", "딸깍! {shooter:이가} 아직 버틴다."], out = ["뻥! {shooter}, 오늘은 여기까지다. 수건은 바에 있다.", "뻥! {shooter:이가} 뻗었다. 한숨 돌리고 구경하자."], win = ["마지막까지 버틴 {name}! 오늘의 허풍왕이다! 다하하!", "{name} 우승! 오늘 밤은 네 이야기로 잔치다!"]}
var main: Node3D
var on := false
var g := {} # the match; nobody looks in here but the rules
var v := {} # what I may see
var who: Array = []
var figs: Array = []
var fell: Array = [] # the order in which they went
var t := 0.
var near := 0.
var picked: Array = []
var yaw := 0.
var pit := 0.
var still := 0.
var eye := Transform3D.IDENTITY
var fov := 40.
var hand := Node3D.new() # my own cards, before my own eyes
var cards: Array = [] # [node, id]
var fans: Array = [] # the backs the others hold
var pile: Array = [] # [[nodes], seat]
var today: Node3D
var gun: Node3D
var smoke: CPUParticles3D
var cork: Node3D
var cork_v := Vector3.ZERO
var ui := Control.new()
var say := Label.new()
var hint := Label.new()
var clock := Label.new()
var tags: Array = []
var play_: Button
var call_: Button
var pull_: Button
var up_: Button
var again_: Button
var board := PanelContainer.new()
var asked := false
## What a cork leaves on you: a face full of soot that goes with you out of the door, until it is washed off or has worn off.
const SOOT := 600. # seconds
var soot := 0.
var told: Array = []
const SEEN := {shanks = "다하하! 그 얼굴 좋다! 오늘은 닦지 마라, 훈장이다.", fortune = "그을음이 잘 어울리네. 다음엔 표정부터 숨겨.", gabung = "검댕이다! 용감하게 당긴 자의 표시다! 자랑스럽게 들고 다녀라!", gwen = "어머, 뻥 맞았구나! 부스스한 앞머리가 의외로 어울려요.",
	nasera = "얼굴이 화분 흙빛입니다. 물을 주어야겠습니다.", hyungman = "아이고, 저도 어제 그 얼굴이었어요. 동지네요, 동지.", bongmison = "세상에, 세수부터 하고 와요! 수건 빌려줘요?", volibas = "수상한 얼굴이다! …아, 뻥총이군. 무죄다!",
	himmel = "잠깐, 그 얼굴 그대로 사진 한 장 찍을까?", frieren = "그을음을 지우는 마법이 있어. 그냥 물이야.", beatrice = "그 얼굴로 책을 만지면 안 되는 거야.", lux = "반짝반짝 대신 까맣까맣! 그래도 멋져요!", thresh = "후후, 등불을 닦던 손보다 까맣군요.",
	makima = "옷에는 안 묻었네요. 다행이에요.", valkyrie = "검댕은 땀으로 지운다! 농담이다. 분수로 가라.", charong = "따뜻한 물수건, 여기 있어요. 천천히 닦아요.", ttukkang = "깡. …내 얼굴이랑 같네. 좋다.", mongeul = "우리 까만 양이랑 똑같네요. 귀여워요.",
	naru = "그 얼굴 물에 비추면 배가 깜짝 놀라. 분수 한 바퀴 돌고 와.", danchu = "어머, 얼굴에 먹구름이 앉으셨네요. 분수님께 부탁드려 볼까요?",
	jjajang = "얼굴에 소인이 찍히셨습니다! 반송은 분수로 하시면 됩니다!", muzan = "밤에 묻히기 좋은 색이군요. 그래도 씻으십시오. 진열품에 묻습니다.",
	lumi = "푸핫, 얼굴에 쉼표가 몇 개야? 분수에서 헹구고 한 박 쉬어!", jeong = "뻥 맞았구나. 괜찮아, 화투는 안 묻어. 세수하고 와서 앉아.",
	dami = "그 얼굴 한 장만요! …알았어요, 눈으로만 볼게요. 분수는 저쪽이에요."}
var smear := ColorRect.new()
var hit := 9. # seconds since it went off in my own hand
var fast_: Button
var set_: Button
var bell_: Button
var fill_: Button
var fast := false
func wash(said := "") -> void:
	if soot <= 0.:
		return
	soot = 0.
	main.P.fig.sooty(false)
	if said:
		main.P.fig.smile = 2.5
		main.toast(said)
func _soot(dt: float) -> void:
	hit += dt
	smear.visible = hit < 3.4
	if smear.visible: # it lands on the glass before your own eyes, and runs off
		smear.material.set_shader_parameter("amount", smoothstep(0., .08, hit) * (1. - smoothstep(1.5, 3.3, hit)) * (.45 if Prefs.now.calm else 1.))
		smear.material.set_shader_parameter("run", hit)
	if soot <= 0.:
		return
	soot -= dt
	main.P.fig.sooty(true) # new clothes do not wash a face
	if soot <= 0.:
		main.P.fig.sooty(false)
	elif not on:
		if main.play.wet:
			wash("바닷물에 말끔해졌어요")
		elif main.sky.rain > .4 and not main.shop.inside():
			wash("비가 검댕을 씻어 주었어요")
static var atlas: Texture2D
static var mats := {}

func setup(m: Node3D) -> void:
	main = m
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.visible = false
	smear.set_anchors_preset(Control.PRESET_FULL_RECT)
	smear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	smear.visible = false
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/smear.gdshader")
	smear.material = sm
	main.hud.root.add_child(smear)
	main.hud.root.add_child(ui)
	var h = main.hud
	h._label(say, 25, Hud.INK_, Color("#fbf4e4"))
	say.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	say.grow_horizontal = Control.GROW_DIRECTION_BOTH
	say.offset_top = 26
	ui.add_child(say)
	h._label(hint, 19, Color.WHITE, Color(.08, .13, .14, .74))
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 24
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_bottom = -26
	ui.add_child(hint)
	h._label(clock, 40, Color.WHITE, Color(0, 0, 0, 0), h.sign_font)
	clock.add_theme_color_override("font_outline_color", Color("#27696f"))
	clock.add_theme_constant_override("outline_size", 12)
	clock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	clock.grow_horizontal = Control.GROW_DIRECTION_BOTH
	clock.offset_top = 78
	ui.add_child(clock)
	for i in 4:
		var l: Label = h._label(Label.new(), 19, Color.WHITE, Color(.08, .13, .14, .78))
		ui.add_child(l)
		tags.append(l)
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_right = -24
	row.offset_bottom = -22
	ui.add_child(row)
	set_ = _button(row, "준비  Enter", func(): set_ready(who[0], not ready_[0]), true)
	bell_ = _button(row, "친구 부르기  B", bell)
	fill_ = _button(row, "주민과 연습  P", residents)
	play_ = _button(row, "내기  Enter", put, true)
	call_ = _button(row, "거짓말!  L", call_out)
	pull_ = _button(row, "당기기  Space", pull, true)
	again_ = _button(row, "한 판 더  Enter", again, true)
	fast_ = _button(row, "빨리 보기", func(): fast = true; _buttons())
	up_ = _button(row, "일어나기  Esc", stand)
	board.add_theme_stylebox_override("panel", Hud.flat(Hud.CREAM, 24, Vector2(32, 24)))
	board.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	board.offset_left = 28
	board.grow_vertical = Control.GROW_DIRECTION_BOTH
	board.visible = false
	ui.add_child(board)
	add_child(hand)
	hand.visible = false
func _button(row: Container, s: String, act: Callable, strong := false) -> Button:
	var b: Button = main.hud._btn(Button.new(), s, Hud.TEAL if strong else Hud.CREAM, Color.WHITE if strong else Hud.INK_, 24)
	b.add_theme_font_size_override("font_size", 21)
	b.custom_minimum_size = Vector2(150, 50)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(act)
	row.add_child(b)
	return b

# ---- things
static func card(face: String) -> Node3D:
	if atlas == null:
		atlas = load("res://cards/atlas.png")
	var n := Node3D.new()
	for q in [[face, 0.], ["back", PI]]:
		if not mats.has(q[0]):
			var mt := StandardMaterial3D.new()
			mt.albedo_texture = atlas
			mt.uv1_scale = Vector3(.2, 1, 1)
			mt.uv1_offset = Vector3(.2 * FACES[q[0]], 0, 0)
			mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mt.alpha_scissor_threshold = .5
			mt.roughness = .75
			mt.emission_enabled = true # paper by candlelight still has to be read
			mt.emission_texture = atlas
			mt.emission_energy_multiplier = .2
			mt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			mats[q[0]] = mt
		var m := MeshInstance3D.new()
		var p := QuadMesh.new()
		p.size = Vector2(.15, .21)
		m.mesh = p
		m.material_override = mats[q[0]]
		m.rotation.y = q[1]
		m.position.z = .0008 if q[1] == 0. else -.0008
		n.add_child(m)
	return n
static func pistol() -> Node3D: # stout and round, a wide mouth: a toy, held to the ceiling
	var n := Node3D.new()
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("#e0ae52")
	brass.metallic = .55
	brass.roughness = .35
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#8a5a3a")
	wood.roughness = .7
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#3a2f2a")
	for q in [[.028, .024, .13, Vector3(0, .13, 0), Vector3.ZERO, brass], [.05, .03, .045, Vector3(0, .21, 0), Vector3.ZERO, brass], [.034, .034, .012, Vector3(0, .231, 0), Vector3.ZERO, dark], [.047, .047, .075, Vector3(0, .055, 0), Vector3.ZERO, brass], [.024, .034, .13, Vector3(0, -.03, .035), Vector3(.75, 0, 0), wood]]:
		var c := CylinderMesh.new()
		c.top_radius = q[0]
		c.bottom_radius = q[1]
		c.height = q[2]
		var m := MeshInstance3D.new()
		m.mesh = c
		m.position = q[3]
		m.rotation = q[4]
		m.material_override = q[5]
		n.add_child(m)
	for i in 6:
		var b := SphereMesh.new()
		b.radius = .011
		b.height = .022
		var m := MeshInstance3D.new()
		m.mesh = b
		m.position = Vector3(sin(i * TAU / 6) * .044, .055, cos(i * TAU / 6) * .044)
		m.material_override = dark
		n.add_child(m)
	return n
func spot(i: int, r := REACH) -> Vector2:
	var a := _ang(i)
	return Shop.base("tavern") + AT + Vector2(sin(a), cos(a)) * r
func _ang(i: int) -> float: # players are counted round the table; the chair each one took may be further on
	return (chair[i] if i < chair.size() else i) * TAU / 4.
func _way(i: int) -> float:
	return _ang(i) + PI

# ---- sitting down and getting up
func open_now() -> bool:
	return main.sky.time != "day"
func sit() -> void:
	if on:
		return
	main.play.empty()
	main.stop()
	main.hud.note("", "")
	on = true
	ui.visible = true
	who = [main.me.who]
	figs = [main.P.fig]
	chair = [0]
	human = [true]
	ready_ = [false]
	line = []
	v = {}
	g = {}
	count = 0.
	var P = main.P
	P.goal = null
	P.act = "sit"
	P.fig.pose = "chair"
	P.fig.seat = SEAT
	P.fig.bed = 0.
	P.want = _way(0)
	main.glide(spot(0))
	for b in main.hud.bars:
		b.visible = false
	_waiting()
	if not open_now():
		_captain("해가 아직 높다! 낮에는 연습이다. 장부에도 안 적고, 검댕도 안 묻힌다.")
		main.toast("노을이 지면 진짜 판이 열려요" if Year.till(main, "dusk") < 0. else "진짜 판은 %s, 노을이 지면 열려요" % Year.long(Year.till(main, "dusk")))
## The table waits. Friends sit down when they like, everyone says when they are ready, and only then are the cards dealt.
## join, leave and set_ready are all the server will ever have to call.
var practice := false # by day: for nothing at all, and nothing of it is written down
var chair: Array = [0]
var human: Array = [true]
var ready_: Array = [false]
var line: Array = [] # who came while a match was on
var count := 0. # seconds everybody has been ready
const COUNT := 3.
func join(w: String, is_friend := true) -> bool:
	if not on or w in who or w in line:
		return false
	if v or who.size() >= 4:
		line.append(w)
		_captain(fill("{name:이가} 왔다! 이번 판은 구경하고 다음 판에 앉아라.", {name = name_of(w)}))
		return false
	var c := 0
	for k in [2, 1, 3]: # across from you first
		if not k in chair:
			c = k
			break
	var at := 0
	while at < chair.size() and chair[at] < c:
		at += 1
	var props := (load("res://people/me.scn") as PackedScene).instantiate()
	main.isle.dress(props, true)
	var f := Figure.friend(w, props)
	add_child(f.root)
	for q in f.parts:
		f.parts[q].visible = false
	chair.insert(at, c)
	who.insert(at, w)
	human.insert(at, is_friend)
	ready_.insert(at, not is_friend) # residents are always ready
	figs.insert(at, f)
	var p := spot(at)
	f.root.position = Vector3(p.x, 0, p.y)
	f.root.rotation.y = _way(at)
	f.pose = "chair"
	f.seat = SEAT
	f.sit_u = 1.
	_waiting()
	return true
func leave(w: String) -> void:
	line.erase(w)
	var i := who.find(w)
	if i < 1 or v: # during a match a resident plays the hand on
		return
	figs[i].root.queue_free()
	for l in [chair, who, human, ready_, figs]:
		l.remove_at(i)
	if line:
		join(line.pop_front())
	_waiting()
func set_ready(w: String, yes: bool) -> void:
	var i := who.find(w)
	if i >= 0 and v.is_empty() and on:
		ready_[i] = yes
		_waiting()
func residents() -> void: # an evening with the residents, for practice
	if on and v.is_empty():
		for w in FOLK:
			if who.size() < 4:
				join(w, false)
		ready_[0] = true
		if human.count(true) == 1:
			begin()
		else:
			_waiting()
func bell() -> void:
	figs[0].clip = "ring_bell"
	_captain("종소리는 좋은데, 지금 섬엔 너 혼자다. 서버가 열리면 친구들한테 들린다.")
func again() -> void: # the same faces, and anyone who has been waiting
	if v.is_empty() or v.phase != "over":
		return
	if human.count(true) == 1 and line.is_empty():
		begin()
		return
	_clear()
	_wash()
	board.visible = false
	v = {}
	g = {}
	for i in ready_.size():
		ready_[i] = not human[i]
		figs[i].clip = ""
	while line and (who.size() < 4 or false in human):
		if who.size() == 4:
			leave(who[human.rfind(false)]) # residents make room for friends, and leave() seats the next one
		else:
			join(line.pop_front())
	_waiting()
func _waiting() -> void:
	count = 0.
	for b in [play_, call_, pull_, again_, fast_]:
		b.visible = false
	set_.visible = true
	set_.text = "잠깐만  Enter" if ready_[0] else "준비  Enter"
	set_.disabled = who.size() < 2
	bell_.visible = who.size() < 4
	fill_.visible = who.size() < 4
	fill_.text = "주민과 연습  P" if human.count(true) == 1 else "빈자리는 주민이  P"
	hint.text = "친구가 앉으면 준비를 눌러요. 두 명부터 할 수 있어요" if who.size() < 2 else "모두 준비하면 셋을 세고 시작해요"
	hint.reset_size()
	var late := []
	for i in who.size():
		if not ready_[i]:
			late.append(name_(i))
	_captain("먼저 앉은 사람이 주인이다. 종을 쳐서 친구를 불러 봐라." if who.size() < 2 else "좋아, 모두 준비됐다! 코르크 넣는다." if late.is_empty() else fill("{name:이가} 준비되면 시작하자.", {name = ", ".join(late)}))
func _wait(dt: float) -> void:
	if who.size() > 1 and not false in ready_:
		count += dt
		if count > COUNT:
			begin()
			return
	clock.text = str(ceili(COUNT - count)) if count > 0. else ""
	for c in 4:
		var i := chair.find(c)
		var a := c * TAU / 4.
		var p: Vector2 = Shop.base("tavern") + AT + Vector2(sin(a), cos(a)) * REACH
		var at := Vector3(p.x, 1.62 if i >= 0 else .95, p.y)
		var l: Label = tags[c]
		l.visible = near > .7 and not main.cam.is_position_behind(at)
		l.text = "빈자리" if i < 0 else name_(i) + ("   준비!" if ready_[i] else "")
		l.modulate = Color(1, 1, 1, .6) if i < 0 else Color("#ffe2a0") if ready_[i] else Color.WHITE
		l.reset_size()
		l.position = main.cam.unproject_position(at) - l.size * Vector2(.5, 1.)
		l.position.y = maxf(l.position.y, 132.)
	for i in range(1, figs.size()):
		if figs[i].clip == "" and ready_[i] and count > 0. and count < .1:
			figs[i].show_feel("hooray")
		figs[i].update(dt, 0., "sit", 0., 0., 0.)
func begin() -> void:
	for b in [set_, bell_, fill_]:
		b.visible = false
	fell = []
	fast = false
	asked = false
	board.visible = false
	_wash()
	practice = not open_now() # asked once, when the cards are dealt: a match begun in the evening is an evening's match to its end
	var n: int = main.purse.cards.get("n", 0) + 1
	if practice:
		n = 900000 + randi() % 90000
	else:
		main.purse.cards.n = n
	g = LiarsBar.fresh("%s-%d" % [who[0], n], who.size(), 0, n)
	for f in figs:
		f.clip = "fan"
	_show()
func stand() -> void:
	if not on:
		return
	if g and g.phase != "over" and g.alive[0] and not asked:
		asked = true
		_captain("지금 일어나면 이번 판은 기권이다. 정말 갈래? 한 번 더 누르면 일어난다.")
		return
	if g and g.phase != "over":
		if g.alive[0]:
			fell.append(0)
			g = LiarsBar.act(g, 0, {kind = "forfeit"})
		for i in 4000: # the others play on without you, and the evening counts
			if g.phase == "over":
				break
			var a := LiarsBar.actor(g)
			g = LiarsBar.advance(g) if a < 0 else LiarsBar.act(g, a, LiarsBar.bot(LiarsBar.view(g, a)))
			if g.phase == "shot" and g.lastShot.out:
				fell.append(g.lastShot.seat)
		_score()
		main.toast("연습은 여기까지예요. 어디에도 적지 않았어요" if practice else "이번 판은 %d등으로 적어 두었어요" % (who.size() - fell.find(0)))
	on = false
	hit = 9.
	main.hud.where.visible = true
	ui.visible = false
	board.visible = false
	_clear()
	_wash()
	for i in range(1, figs.size()):
		figs[i].root.queue_free()
	figs = []
	g = {}
	v = {}
	main.P.fig.clip = ""
	main.P.fig.root.visible = true
	_mine(true)
	main.stop()
	for b in main.hud.bars:
		b.visible = true
	main.keep()
func _clear() -> void:
	for q in cards:
		q[0].queue_free()
	cards = []
	for f in fans:
		f.queue_free()
	fans = []
	for p in pile:
		for c in p[0]:
			c.queue_free()
	pile = []
	for q in [today, gun, cork, smoke]:
		if q and is_instance_valid(q):
			q.queue_free()
	today = null
	gun = null
	cork = null
	smoke = null
	picked = []

# ---- one step of the match
func _move(to: Dictionary) -> void:
	if to.is_empty():
		return
	g = to
	asked = false
	_show()
func put() -> void:
	if on and v and v.legal.play and picked:
		_play(0, {kind = "play", ids = picked.duplicate()})
func call_out() -> void:
	if on and v and v.legal.call:
		_play(0, {kind = "call"})
func pull() -> void:
	if on and v and v.legal.trigger and t > .9:
		_play(0, {kind = "trigger"})
func _play(i: int, a: Dictionary, auto := false) -> void:
	var to := LiarsBar.act(g, i, a, auto)
	if to.is_empty():
		return
	match a.kind:
		"play":
			figs[i].clip = "put_card"
			var l := []
			for c in a.ids:
				var n := card("back")
				add_child(n)
				var from := spot(i, .86)
				n.position = Vector3(from.x, .92, from.y)
				var at := spot(i, .47)
				var side := Vector2(cos(_ang(i)), -sin(_ang(i)))
				at += side * ((l.size() - (a.ids.size() - 1) / 2.) * .1)
				n.rotation = Vector3(-PI / 2, _ang(i) + randf_range(-.12, .12), 0)
				var tw := create_tween()
				tw.tween_property(n, "position", Vector3(at.x, .716 + .003 * pile.size() + .001 * l.size(), at.y), .35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				l.append(n)
			pile.append([l, i])
		"call":
			figs[i].clip = "ring_bell"
	picked = []
	_move(to)
## The table as I may see it, laid out anew after every step.
func _show() -> void:
	var was: Dictionary = v
	v = LiarsBar.view(g, 0)
	t = 0.
	if was.is_empty() or was.round != v.round or was.id != v.id: # new cards
		var keep_ := picked
		_clear()
		picked = keep_ if false else []
		today = Node3D.new()
		for s in [0., PI]:
			var c := card(v.table)
			c.scale = Vector3.ONE * 1.15
			c.position = Vector3(0, .125, .012 * cos(s))
			c.rotation.y = s
			today.add_child(c)
		var base_ := Shop.base("tavern") + AT
		today.position = Vector3(base_.x, .735, base_.y)
		add_child(today)
		if v.hand:
			for q in v.hand:
				var c := card(q.face)
				hand.add_child(c)
				cards.append([c, q.id])
	else: # what I have put down is no longer in my hand
		var left: Array = v.hand.map(func(q): return q.id) if v.hand else []
		for q in cards.filter(func(q): return not left.has(q[1])):
			q[0].queue_free()
			cards.erase(q)
	for f in fans:
		f.queue_free()
	fans = []
	for i in who.size():
		var f := Node3D.new()
		var p := spot(i, .93)
		f.position = Vector3(p.x, .86, p.y)
		f.rotation.y = _way(i)
		for k in v.handCount[i]:
			var c := card("back")
			c.scale = Vector3.ONE * .72
			var a: float = (k - (v.handCount[i] - 1) / 2.) * .2
			c.position = Vector3(sin(a) * .16, cos(a) * .16 - .15, k * .003)
			c.rotation = Vector3(-.25, PI, a)
			f.add_child(c)
		add_child(f)
		fans.append(f)
	if v.reveal and pile and v.phase == "reveal": # turned over, one after another, where all can see
		var l: Array = pile[-1][0]
		var c0 := Shop.base("tavern") + AT
		for i in l.size():
			var old: Node3D = l[i]
			var n := card(v.reveal.faces[i])
			n.position = old.position
			n.rotation = old.rotation + Vector3(PI, 0, 0)
			add_child(n)
			old.queue_free()
			l[i] = n
			var tw := create_tween().set_parallel()
			tw.tween_property(n, "position", Vector3(c0.x + (i - (l.size() - 1) / 2.) * .24, 1.08, c0.y + .3), .5).set_delay(.4 + i * .4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "rotation", Vector3(-.5, 0, 0), .5).set_delay(.4 + i * .4)
			tw.tween_property(n, "scale", Vector3.ONE * 1.35, .5).set_delay(.4 + i * .4)
	for f in figs:
		if f.clip == "sooted":
			f.clip = "slump"
	if v.phase == "trigger":
		for p in pile:
			for c in p[0]:
				c.queue_free()
		pile = []
		figs[v.shooter].clip = "gun_up"
		gun = pistol()
		add_child(gun)
	if v.phase == "shot":
		var f: Figure = figs[v.lastShot.seat]
		if v.lastShot.out:
			fell.append(v.lastShot.seat)
			f.clip = "sooted" # sits there, blinks twice, and only then keels over
			f.sooty(true)
			if v.lastShot.seat == 0 and not practice:
				soot = SOOT
				told = []
				hit = 0.
			_bang(f)
		else:
			f.clip = "phew"
	elif v.phase == "play":
		for i in who.size():
			if v.alive[i] and figs[i].clip in ["", "gun_up", "phew"]:
				figs[i].clip = "fan"
	if v.phase == "over":
		for i in who.size():
			if v.alive[i]:
				figs[i].clip = ""
				figs[i].show_feel("hooray")
		_score()
	_speak()
	_buttons()
func _bang(f: Figure) -> void:
	var at := gun.global_position + Vector3(0, .24, 0) if gun else f.root.position + Vector3(0, 1.5, 0)
	cork = Node3D.new()
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = .026
	c.bottom_radius = .02
	c.height = .05
	m.mesh = c
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("#d9a86c")
	m.material_override = mt
	cork.add_child(m)
	add_child(cork)
	cork.position = at
	cork_v = Vector3(randf_range(-.5, .5), 6.2, randf_range(-.5, .5))
	smoke = CPUParticles3D.new()
	var s := SphereMesh.new()
	s.radius = .09
	s.height = .18
	var g_ := StandardMaterial3D.new()
	g_.albedo_color = Color("#6a625c") if not Prefs.now.calm else Color("#d9d2c8")
	g_.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.material = g_
	smoke.mesh = s
	smoke.one_shot = true
	smoke.amount = 26
	smoke.lifetime = 1.3
	smoke.explosiveness = .95
	smoke.direction = Vector3.UP
	smoke.spread = 60.
	smoke.initial_velocity_min = .4
	smoke.initial_velocity_max = 1.3
	smoke.gravity = Vector3(0, .5, 0)
	var cu := Curve.new()
	cu.add_point(Vector2(0, .3))
	cu.add_point(Vector2(.25, 1.))
	cu.add_point(Vector2(1, 0.))
	smoke.scale_amount_curve = cu
	smoke.position = at
	smoke.emitting = true
	add_child(smoke)
func _wash() -> void:
	for f in figs:
		f.sooty(f == main.P.fig and soot > 0.)
		if f != main.P.fig:
			f.feel_on = false

func name_of(w: String) -> String:
	return main.NAMES.get(w, NAMES.get(w, w))
func name_(i: int) -> String:
	return main.NAMES.get(who[i], NAMES.get(who[i], ""))
static func fill(s: String, o: Dictionary) -> String:
	for k in o:
		var x := str(o[k])
		var end := x.unicode_at(x.length() - 1) if x else 0
		s = s.replace("{%s:이가}" % k, x + ("이" if end >= 0xAC00 and (end - 0xAC00) % 28 else "가")).replace("{%s}" % k, x)
	return s
func _captain(s: String) -> void:
	say.text = "샹크스   " + s
	say.reset_size()
func _speak() -> void:
	var o := {card = LiarsBar.FACE[v.table], shooter = name_(v.shooter) if v.shooter >= 0 else ""}
	var last: Dictionary = v.plays[-1] if v.plays else {}
	var k := "wait"
	if v.phase == "over":
		k = "win"
		o.name = name_(v.winner)
	elif v.phase == "reveal":
		k = "lie" if v.reveal.lie else "truth"
	elif v.phase == "trigger":
		k = "pull" if v.legal.trigger else "trigger"
	elif v.phase == "shot":
		k = "out" if v.lastShot.out else "safe"
	elif v.legal.forced:
		k = "forced"
	elif v.legal.enabled:
		k = "doubt" if v.legal.call else "mine"
		if last:
			o.prev = name_(last.seat)
			o.n = last.count
	elif last.is_empty():
		k = "start" if v.round <= 1 else "round"
	else:
		k = "play"
		o.name = name_(last.seat)
		o.n = last.count
	var l: Array = CAPTAIN[k]
	_captain(fill(l[absi(hash("%s:%d:%s" % [v.id, v.revision, k])) % l.size()], o)) # everyone at the table hears the same line
func _buttons() -> void:
	var may: Dictionary = v.legal
	play_.visible = may.play
	play_.disabled = picked.is_empty()
	call_.visible = may.call
	pull_.visible = may.trigger
	again_.visible = v.phase == "over"
	fast_.visible = v.role == "out" and v.phase != "over" and not fast
	hint.text = "1~5 또는 카드 누르기: 고르기\n오른쪽 끌기: 둘러보기   V: 시점" if may.play else "다른 사람 손이 다 비었어요. 거짓말!만 할 수 있어요" if may.forced else "뻥총은 하늘로. 준비되면 당겨요" if may.trigger else "뻗었어요. 끝까지 구경해도, 일어나서 놀아도 돼요" if v.role == "out" and v.phase != "over" else "오른쪽 끌기: 둘러보기   V: 시점"
	hint.reset_size()

# ---- the standings
static func season() -> String:
	var d := Kst.date()
	return "%d-%s" % [d.year if d.month > 2 else d.year - 1, ["겨울", "봄", "여름", "가을"][(d.month % 12) / 3]]
func _table() -> Dictionary:
	var c: Dictionary = main.purse.cards
	if c.get("season", "") != season():
		c.season = season()
		c.l = {}
		c.f = {}
	if not c.has("f"):
		c.f = {}
	return c.f if human.count(true) >= 3 else c.l # evenings among friends are counted apart from practice
func _score() -> void:
	var order := fell.duplicate()
	for i in who.size():
		if not i in order:
			order.append(i)
	order.reverse() # first the one who stood longest
	if practice:
		_board(order)
		return
	var l := _table()
	var pts: Array = POINTS[who.size()]
	for k in who.size():
		var w: String = who[order[k]]
		if not l.has(w):
			l[w] = []
		l[w].append(pts[k])
		l[w].sort()
		l[w].reverse()
		l[w] = l[w].slice(0, BEST)
	main.keep()
	_board(order)
func standing() -> Array: # [who, points, evenings], the best first
	var o := []
	var l := _table()
	for w in l:
		o.append([w, int(l[w].reduce(func(a, b): return a + b, 0)), l[w].size()])
	o.sort_custom(func(a, b): return a[1] > b[1] or a[1] == b[1] and a[2] < b[2])
	return o
func _board(order: Array) -> void:
	for q in board.get_children():
		board.remove_child(q)
		q.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	board.add_child(box)
	var put_ := func(s: String, px: int, c := Hud.INK_, sign_ := false) -> void:
		var l: Label = main.hud._label(Label.new(), px, c, Color(0, 0, 0, 0), main.hud.sign_font if sign_ else null)
		l.text = s
		box.add_child(l)
	put_.call("오늘 판", 32, Hud.INK_, true)
	for k in order.size():
		put_.call(("%d등   %s" % [k + 1, name_(order[k])] + ("" if practice else "   +%d점" % POINTS[who.size()][k])), 20, Hud.TEAL if order[k] == 0 else Hud.INK_)
	put_.call("%s %s" % [season().get_slice("-", 1), "친구 순위" if human.count(true) >= 3 else "연습 순위"], 32, Hud.INK_, true)
	var l := standing()
	for k in mini(l.size(), 6):
		put_.call("%d   %s   %d점   (%d판)" % [k + 1, main.NAMES.get(l[k][0], NAMES.get(l[k][0], "")), l[k][1], l[k][2]], 20, Hud.TEAL if l[k][0] == who[0] else Hud.INK_)
	put_.call("낮의 연습이라 이번 판은 적지 않았어요." if practice else "가장 잘한 열 판만 더해요. 계절이 바뀌면 새로 시작해요.", 16, Color("#7d7164"))
	board.visible = true
	board.reset_size()

# ---- every tick
func run(dt: float) -> void:
	_soot(dt)
	if on:
		main.hud.where.visible = false # the sign of the house is not wanted over the cards
	near = lerpf(near, 1. if on else 0., 1. - exp(-dt * 4.))
	hand.visible = on and near > .6 and not v.is_empty() and v.role == "player" and v.phase in ["play", "reveal"]
	if not on:
		return
	var P = main.P
	if P.act != "sit": # something got you up
		asked = true
		stand()
		return
	if v.is_empty():
		_wait(dt)
		return
	t += dt * (4. if fast and v.role != "player" else 1.)
	for i in range(1, figs.size()):
		var f: Figure = figs[i]
		var a: int = v.shooter if v.phase in ["trigger", "shot"] else v.turn if v.turn >= 0 else v.reveal.target if v.reveal else 0
		var look := 0.
		if a != i and a >= 0:
			var d := spot(a) - spot(i)
			look = clampf(angle_difference(_way(i), atan2(d.x, d.y)), -.9, .9)
		f.update(dt, 0., "sit", 0., look, 0.)
	if gun:
		var f: Figure = figs[v.shooter if v.shooter >= 0 else v.lastShot.seat]
		var h: Transform3D = f.sk.global_transform * f.sk.get_bone_global_pose(f.sk.find_bone("handR"))
		gun.position = h.origin + Vector3(0, -.01, 0)
		gun.rotation = Vector3(0, f.root.rotation.y, 0) # always at the ceiling
		if v.phase == "shot" and t > 1.1:
			gun.visible = false
	if v.phase == "shot" and v.lastShot.out and t > 2.1:
		figs[v.lastShot.seat].clip = "slump"
	if cork:
		cork_v.y -= 9.8 * dt
		cork.position += cork_v * dt
		cork.rotation += Vector3(9, 4, 0) * dt
		if cork.position.y > 3.4 and cork_v.y > 0.:
			cork_v.y *= -.4
		if cork.position.y < .74:
			cork.position.y = .74
			cork_v = Vector3(cork_v.x * .5, absf(cork_v.y) * .35, cork_v.z * .5)
	var limit: float = LiarsBar.LIMIT.get(v.phase, 0.)
	var a := LiarsBar.actor(g)
	clock.text = str(ceili(limit - t)) if a == 0 and v.phase != "over" else ""
	if v.phase in ["reveal", "shot"]:
		if t > limit:
			_move(LiarsBar.advance(g))
	elif a == 0:
		if t > limit:
			_play(0, LiarsBar.fallback(g, 0), true)
	elif a > 0 and t > (1.9 if v.phase == "trigger" else 1.5 + .9 * float(absi(hash([v.id, v.revision])) % 100) / 100.):
		_play(a, LiarsBar.bot(LiarsBar.view(g, a), "easy" if practice or int(main.purse.cards.get("n", 0)) <= 3 else "normal"))
	for i in range(who.size(), 4):
		tags[i].visible = false
	for i in who.size():
		var at: Vector3 = figs[i].root.position + Vector3(0, 1.62, 0)
		var l: Label = tags[i]
		var cam: Camera3D = main.cam
		l.visible = near > .7 and not cam.is_position_behind(at) and not (i == 0 and _first()) and not board.visible
		l.text = "%s   %s   %s" % [name_(i), "%d장" % v.handCount[i] if v.alive[i] else "뻗음", "●".repeat(v.pulls[i]) + "○".repeat(LiarsBar.CHAMBERS - v.pulls[i])]
		l.modulate = Color("#ffe2a0") if a == i else Color.WHITE if v.alive[i] else Color(1, 1, 1, .5)
		l.reset_size()
		l.position = cam.unproject_position(at) - l.size * Vector2(.5, 1.)
		l.position.y = maxf(l.position.y, 132.) # never under what 샹크스 says
		l.position.x = clampf(l.position.x, 12., ui.size.x - l.size.x - 12.)
	play_.disabled = picked.is_empty()

# ---- the eyes
func _first() -> bool: # looking out of my own head just now
	if v.is_empty() or v.role != "player":
		return false
	var how: String = Prefs.now.cards
	return how == "first" or how == "auto" and (v.legal.play or v.legal.call or v.phase == "reveal")
func _mine(yes: bool) -> void: # my own body is not in my own way
	main.P.fig.root.visible = yes
var faced := false
func look(cam: Camera3D, dt: float) -> void:
	if near < .002:
		return
	var c2 := Shop.base("tavern") + AT
	var c := Vector3(c2.x, .78, c2.y)
	var pos := Vector3.ZERO
	var to := c
	var f := 40.
	still += dt
	if still > 1.4:
		yaw = lerpf(yaw, 0., 1. - exp(-dt * 2.))
		pit = lerpf(pit, 0., 1. - exp(-dt * 2.))
	var how: String = Prefs.now.cards
	var first := _first() if on else false
	if first:
		var p := spot(0, REACH + .26)
		pos = Vector3(p.x, 1.46, p.y)
		var d := (c + Vector3(0, .02, 0) - pos).normalized().rotated(Vector3.UP, yaw)
		to = pos + d.rotated(d.cross(Vector3.UP).normalized(), pit)
		f = 62.
	elif on and v and how != "wide" and v.phase in ["trigger", "shot"] and v.shooter >= 0: # across the table at whoever holds it
		var i: int = v.shooter
		var d := spot(i) - c2
		var side := Vector2(d.y, -d.x).normalized()
		var p := c2 - d.normalized() * .3 + side * (.3 if i != 2 else -.3)
		pos = Vector3(p.x, 1.56 + .1 * smoothstep(0., 2., t), p.y)
		var s := spot(i)
		to = Vector3(s.x, 1.16, s.y)
		f = 50.
		if v.phase == "shot" and v.lastShot.out: # the face afterwards, from the height of the table
			p = c2 - d.normalized() * .55 + side * .2
			pos = Vector3(p.x, 1.2, p.y)
			to = Vector3(s.x, 1.1, s.y)
			f = 44.
	elif on and v and how != "wide" and v.phase == "reveal":
		pos = c + Vector3(.9, 1.6, .9)
		to = c + Vector3(0, .18, .1)
		f = 42.
	else: # from over my shoulder, all four of us
		var a := .76 + yaw
		pos = c + Vector3(sin(a) * 3.0, 2.85 - pit * 1.5, cos(a) * 3.0)
		to = c + Vector3(0, .16, 0)
		f = 40.
	var goal := Transform3D(Basis(), pos).looking_at(to)
	var face: bool = on and not v.is_empty() and v.phase == "shot" and v.lastShot.out
	if on and faced and not face: # cut away: gliding would take the eye through a head
		eye = goal
		fov = f
	faced = face
	var k := 1. - exp(-dt * 5.5) if near < .98 or eye != Transform3D.IDENTITY else 1.
	eye = goal if eye == Transform3D.IDENTITY else eye.interpolate_with(goal, k)
	fov = lerpf(fov, f, k)
	if not on and near < .05:
		eye = Transform3D.IDENTITY
	cam.global_transform = cam.global_transform.interpolate_with(eye, smoothstep(0., 1., near))
	cam.fov = lerpf(cam.fov, fov, near)
	if on:
		for i in figs.size(): # whoever's head the eye is in steps aside
			var head: Vector3 = figs[i].root.position + Vector3(0, 1.12, 0)
			figs[i].root.visible = cam.global_position.distance_to(head) > .62 and not (i == 0 and first and cam.global_position.distance_to(pos) < .9)
			if fans:
				fans[i].visible = figs[i].root.visible
	# my cards before me
	hand.global_transform = cam.global_transform
	var n := cards.size()
	var wide := cam.fov / 62.
	for i in n:
		var q: Array = cards[i]
		var a := (i - (n - 1) / 2.)
		var hot: bool = q[1] in picked
		var at := Vector3(a * .118, -.235 - .008 * a * a + (.05 if hot else 0.), -.62 + i * .002) * Vector3(wide, wide, 1.)
		q[0].position = q[0].position.lerp(at, 1. - exp(-dt * 14.)) if q[0].position != Vector3.ZERO else at
		q[0].rotation = Vector3(-.12, 0, -a * .055)
		q[0].scale = Vector3.ONE * .74 * wide

func input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		if e.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_LEFT):
			still = 0.
			yaw = clampf(yaw - e.relative.x * .0032 * Prefs.now.look, -1.3, 1.3)
			pit = clampf(pit - e.relative.y * .0026 * Prefs.now.look * (-1. if Prefs.now.flip else 1.), -.5, .32)
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and v and v.legal.play:
		var best := 46. * main.get_viewport().get_visible_rect().size.y / 720.
		var hit := -1
		for q in cards:
			var at: Vector2 = main.cam.unproject_position(q[0].global_position)
			var d := (e.position - at as Vector2) * Vector2(1., .62)
			if d.length() < best:
				best = d.length()
				hit = q[1]
		if hit >= 0:
			pick(hit)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				var i: int = e.physical_keycode - KEY_1
				if i < cards.size():
					pick(cards[i][1])
			KEY_ENTER, KEY_KP_ENTER:
				if v.is_empty():
					if who.size() > 1:
						set_ready(who[0], not ready_[0])
				elif again_.visible:
					again()
				else:
					put()
			KEY_B:
				if v.is_empty():
					bell()
			KEY_P: residents()
			KEY_L: call_out()
			KEY_SPACE: pull()
			KEY_V:
				var l := ["auto", "first", "wide"]
				Prefs.put("cards", l[(l.find(Prefs.now.cards) + 1) % 3], main.kept())
				main.hud.mark("cards", Prefs.now.cards)
				main.toast({auto = "시점: 알아서", first = "시점: 내 눈", wide = "시점: 넓게"}[Prefs.now.cards])
			KEY_ESCAPE, KEY_X: stand()
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_A:
				if v.is_empty():
					set_ready(who[0], who.size() > 1 and not ready_[0])
				elif v.legal.trigger:
					pull()
				else:
					put()
			JOY_BUTTON_Y: call_out()
			JOY_BUTTON_B: stand()
func pick(id: int) -> void:
	if v.is_empty() or not v.legal.play:
		return
	if id in picked:
		picked.erase(id)
	elif picked.size() < v.legal.max:
		picked.append(id)
	_buttons()
func adv() -> Dictionary: # for photographs
	return LiarsBar.advance(g)
