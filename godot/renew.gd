class_name Renew extends Node
## While you play: what is new is fetched without a word and laid up for the next start (boot/patch.gd). Only when it is all here, and your hands are
## free, are you asked. Saying yes you go to bed as always; everything is written down, here and on the island, and only when both agree to the last
## letter does the game begin anew. If they do not, nothing happens: you get up again, and it waits.
const EVERY := 300. # seconds; the island's own word is only a sign to look sooner
var main: Node3D
var p = null # boot/patch.gd, with what this game was begun with
var now_ := {} # the list in use
var ready_ := {} # the one that waits
var whole := false # only a whole new game will do
var need := 0 # the least the island takes, once it has said so
var asking := false
var t := 0.
var quiet := 0. # how long your hands have been free
var later := 0. # you said later
var card := PanelContainer.new()
var going := false
var why := "" # why it did not begin anew

func setup(m: Node3D) -> void:
	main = m
	if Engine.has_meta("patch"):
		var o: Dictionary = Engine.get_meta("patch")
		p = o.p if o.p.able() else null
		now_ = o.now
		whole = p != null and p.said in ["host", "base"] # the first screen has asked already
	card.visible = false
## The number of the release that is being played, for the island. The base itself has one too.
static func seq() -> int:
	var j := JSON.new()
	var n := 0
	if j.parse(FileAccess.get_file_as_string("res://boot/base.json")) == OK and j.data is Dictionary:
		n = int(j.data.get("seq", 0))
	if Engine.has_meta("patch"):
		n = maxi(n, int(Engine.get_meta("patch").now.get("list", {}).get("seq", 0)))
	return n
static func shown() -> String: # as a friend would say it
	return str(Engine.get_meta("patch").now.get("list", {}).get("show", "")) if Engine.has_meta("patch") else ""
## The game stands when the first page has been there for a moment and the book has been read, or has said that it cannot be. Nothing of what is
## yours has been written by then. Until this moment the first screen counts it as one that did not arrive.
var frames := 0
func _process(_dt: float) -> void:
	frames += 1
	if frames > 40 and (main.title.visible or main.started) and main.purse.shut != "reading":
		if p:
			p.arrived(now_)
		set_process(false)
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and p: # shut by hand while it woke up: that is not its fault
		p.excuse()
	if what == NOTIFICATION_PREDELETE and is_instance_valid(card) and card.get_parent() == null: # never shown: nobody else throws it away
		card.free()
func heard(rule) -> void:
	if rule is Dictionary:
		need = int(rule.get("min", 0))
		if int(rule.get("seq", 0)) > maxi(seq(), int(ready_.get("list", {}).get("seq", 0))):
			t = EVERY # look soon
## Not in the middle of anything: nothing is in your hands, nobody is speaking with you, and nothing you asked for is still on its way.
func at_ease() -> bool:
	return main.started and not main.title.visible and not main.talking and not main.hud.typing() and not main.hud.moods.visible and not main.c.wide and not main.story.running() and main.story.arrival.stage == "" and not main.sea.on and not main.carry.busy() and not main.haul.busy() \
		and main.play.job.is_empty() and main.play.dip.is_empty() and not main.play.wet and not main.play.tune and main.nap.step in ["", "up"] and not main.book.visible and not main.homes.deco and main.shop.going.is_empty() \
		and not main.story.stay.asking and main.story.visit.stage == "" and main.ride.step in ["", "on", "by"] and not main.cards.on and not main.yut.on and main.P.act in ["idle", "sit", "lean", "ride"] and not main.hud.menu.visible and main.tea == 0
func step(dt: float) -> void:
	if p == null or going:
		return
	t += dt
	later -= dt
	if t > EVERY and not asking and not whole:
		look()
	quiet = quiet + dt if at_ease() else 0.
	var show_: bool = not ready_.is_empty() and quiet > 2.5 and later <= 0.
	if show_ and not card.visible:
		_card()
	card.visible = show_
func look() -> void:
	t = 0.
	asking = true
	var o: Dictionary = await p.ask(self, 10.)
	if o.ok and p.new_to_us(o, now_.get("id", "")) and o.id != ready_.get("id", ""):
		if await p.fetch(self, o.list) == "" and p.ready_(o):
			ready_ = o
			later = 0.
			if card.visible: # it speaks of the one that lies ready, not of the one before
				_card()
	elif o.why in ["host", "base"]:
		whole = true
	asking = false
func _card() -> void:
	if card.get_parent() == null:
		var b := Hud.flat(Hud.CREAM, 24, Vector2(28, 20))
		b.shadow_color = Color(.1, .07, .03, .25)
		b.shadow_size = 10
		card.add_theme_stylebox_override("panel", b)
		card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
		card.grow_horizontal = Control.GROW_DIRECTION_BOTH
		card.offset_top = 78
		main.hud.root.add_child(card)
	for c in card.get_children():
		card.remove_child(c)
		c.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)
	for q in [["섬의 새 소식이 도착했어요", 25, Hud.INK_], [str(ready_.list.news), 18, Hud.TEAL], [why, 17, Color("#b8502a")]]:
		if q[0]:
			var l: Label = main.hud._label(Label.new(), q[1], q[2], Color(0, 0, 0, 0))
			l.text = q[0]
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			v.add_child(l)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	v.add_child(h)
	for q in [["저장하고 다시 열기", begin, true], ["나중에", put_off, false]]:
		var b: Button = main.hud._btn(Button.new(), q[0], Hud.TEAL if q[2] else Color("#efe4c8"), Color.WHITE if q[2] else Hud.INK_, 24)
		b.add_theme_font_size_override("font_size", 19)
		b.custom_minimum_size = Vector2(210 if q[2] else 120, 48)
		b.pressed.connect(q[1])
		h.add_child(b)
func put_off() -> void: # the next time the game is started it is there by itself
	later = 1200.
	why = ""
	card.visible = false

# ---- anew
## You lie in your own bed until it is done (nap.gd: `held`). Whatever you do meanwhile, a step, the bag, a word, wakes you, and then nothing begins anew:
## what is on its way to the island goes on its way, and in a minute, when your hands are free again, the card is there once more.
var round_ := 0 # each time it is begun or called off; an answer to an earlier one means nothing any more
func begin() -> void:
	if going or ready_.is_empty():
		return
	card.visible = false
	going = true
	round_ += 1
	why = ""
	main.nap.night(_over, _off)
func _off() -> void:
	round_ += 1
	going = false
	quiet = 0.
	later = 60.
## You sleep. Nothing new can begin now; what was begun is brought to its end.
func _over() -> void:
	var mine := round_
	var w := await settle()
	if round_ != mine: # you got up
		return
	why = w
	if why == "":
		main.going = true
		anew()
		return
	going = false
	later = 60.
	main.nap.give_up()
	main.toast(why)
func anew() -> void: # a new process, told nothing: a word behind the name would make a game that keeps nothing (main.kept)
	begun = true
	if rehearsal:
		return
	OS.set_restart_on_exit(true, PackedStringArray())
	get_tree().quit()
var begun := false
var rehearsal := false # for the checks: up to the very door, and not through it
## "" when this computer and the island have the same page, or what to say. Twenty seconds at most.
func settle() -> String:
	if not main.keep():
		return "이 컴퓨터에 기록을 적지 못했어요. 저장 공간을 확인해 주세요. 지금 판으로 계속 놀 수 있어요"
	if main.net.key and not main.net.again():
		return "초대 정보를 아직 이 기기에 저장하지 못했어요. 저장된 다음에 다시 열게요"
	var mine := round_
	var until := Time.get_ticks_msec() + 20000
	if main.net.page:
		main.net.page.elsewhere = false # that was a while ago: ask once more
	while main.net.page and main.net.key:
		var left: String = main.net.page.unsettled()
		if left == "":
			break
		if left in ["clash", "elsewhere"]:
			return {clash = "섬에 더 새로운 기록이 있어요. 첫 화면에서 먼저 골라 주세요", elsewhere = "다른 컴퓨터에서 놀고 있어서 아직 전하지 못했어요"}[left]
		if Time.get_ticks_msec() > until:
			return "섬에서 아직 답이 없어요. 지금 판으로 계속 놀고, 이어지면 다시 할게요"
		if left == "owed":
			main.net.page.write()
		await get_tree().create_timer(.25).timeout
		if round_ != mine:
			return ""
	return ""
