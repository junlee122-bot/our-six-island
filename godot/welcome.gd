class_name Welcome extends RefCounted
## Three lines from the postman for somebody who has been away for a week or longer (design paper 33 of the second parcel, 49 here): glad to see you; one thing that has
## really come about; one thing to do with it. Never how long it was, what was missed, or what another friend did with whom.
## `away` on your page: {at: when you last walked about, shown: what the museum had then}. The letter keeps only what it is about, in its name ("news:hall:goldfish"), and
## the words are made from that; so a game of another age neither loses nor bends it.
const LONG := 7. * 86400. # by the clock, not by how many mornings there were
const PATIENCE := 45. # so long the island may take to say what stands in the museum
const WHO := "jjajang"
var main: Node3D
var t := 0.
var waited := 0.
var for_who := ""
func _init(m: Node3D) -> void:
	main = m
static func clean(o) -> Dictionary:
	if not o is Dictionary or not (o.get("at") is float or o.get("at") is int) or not is_finite(float(o.at)) or float(o.at) <= 0.:
		return {}
	var a := {at = float(o.at)}
	if o.get("shown") is Array:
		a.shown = o.shown.filter(func(k): return k is String)
	return a
func step(dt: float) -> void:
	t -= dt
	if t > 0. or not main.started or main.title.visible or main.nap.step != "" or main.talking or main.story.running() or main.story.arrival.stage != "" or main.title.boarding.quay != null:
		return
	t = 5.
	if for_who != main.me.who:
		for_who = main.me.who
		waited = 0.
	var a: Dictionary = main.purse.mine().get("away", {})
	var now := Kst.now()
	if a and now - float(a.at) >= LONG and main.bond.met(WHO):
		if not main.hall.known() and waited < PATIENCE:
			waited += 5.
			return
		main.bond.post().box.append({w = WHO, k = news(a), d = Kst.day(), read = false, re = -1, out = false, v = -1})
		_here(now)
		main.keep()
		main.toast("신짜장이 소식을 한 장 두고 갔어요. 집 앞 우체통을 열어 보세요")
		return
	_here(now)
func _here(now: float) -> void:
	waited = 0.
	var o := {at = now}
	if main.hall.known():
		o.shown = main.hall.all().keys().map(func(k): return str(k))
	elif main.purse.mine().get("away", {}).has("shown"):
		o.shown = main.purse.mine().away.shown
	main.purse.mine().away = o
## What there is to say: a neighbour who moved in, something new in the museum that is not from you, what the island does together just now, an errand you have taken on,
## or nothing at all. Only what the island's book or your own page really says.
func news(a: Dictionary) -> String:
	var then_ := Kst.at(float(a.at))
	if main.ledger.few():
		var came: Array = main.ledger.live.keys().filter(func(w): return main.ledger.since(w) > then_ and main.ledger.since(w) <= Kst.day() and Cast.has(w))
		if came:
			came.sort_custom(func(x, y): return main.ledger.since(x) > main.ledger.since(y))
			return "news:home:" + str(came[0])
	if main.hall.known() and a.has("shown"):
		for k in Hall.TAKES:
			if main.hall.has(k) and not k in a.shown and not main.me.who in main.hall.who(k) and not Goods.about(k).is_empty():
				return "news:hall:" + k
	for k in main.shared.plan:
		if Year.TOGETHER.has(k) and then_ < int(main.shared.plan[k][0]) and Kst.day() >= int(main.shared.plan[k][0]) and Kst.day() <= int(main.shared.plan[k][1]):
			return "news:feast:" + k
	for i in main.story.errand.mine().on:
		if Errand.words().has(i):
			return "news:ask:" + str(i)
	return "news:none"
static func is_news(k: String) -> bool:
	return k.begins_with("news")
func _bits(k: String) -> Array: # [about what, which], or nothing that this game knows
	var l := k.split(":")
	if l.size() != 3:
		return ["none", ""]
	var fine: bool = Cast.has(l[2]) if l[1] == "home" else not Goods.about(l[2]).is_empty() if l[1] == "hall" else Year.TOGETHER.has(l[2]) if l[1] == "feast" else Errand.words().has(l[2]) if l[1] == "ask" else false
	return [l[1], l[2]] if fine else ["none", ""]
func lines(k: String) -> Array:
	var q := _bits(k)
	match q[0]:
		"home":
			return ["오셨군요! 새 주소 소식입니다.", "%s의 문패가 걸렸습니다." % main.hud.NAMES_.get(q[1], q[1]), "지나는 길에 들러 보시겠습니까?"]
		"hall":
			var n: String = Goods.about(q[1]).name
			var see := "이름표에 누가 맡겼는지 적혀 있습니다."
			if Goods.is_fish(q[1]) and not q[1] in Hall.FIRST:
				see = "가운데 유리 아래를 보세요." if Pond.water(q[1]) == "fresh" else "물안경통을 들여다보세요."
			return ["작은 소식이 하나 있습니다!", "박물관에 %s%s 왔습니다." % [n, ga(n)], see]
		"feast":
			return ["마침 잘 오셨습니다!", "지금은 ‘%s’ 기간입니다." % Year.TOGETHER[q[1]][0], "어디로 가면 되는지는 달력에 있습니다."]
		"ask":
			var e: Dictionary = Errand.words()[q[1]]
			return ["오셨군요! 쪽지는 잘 두었습니다.", "‘%s’ 부탁이 남아 있네요." % e.title, "수첩에서 %s의 쪽을 보시면 됩니다." % main.hud.NAMES_.get(e.who, e.who)]
	return ["반갑습니다! 짧게 한 장만 적습니다.", "새로 적을 큰 소식은 없습니다.", "오늘은 어디부터 걸어 보시겠습니까?"]
static func ga(s: String) -> String:
	var c := s.unicode_at(s.length() - 1)
	return "이" if c >= 0xAC00 and c <= 0xD7A3 and (c - 0xAC00) % 28 else "가"
## What the button on the letter does, as things are today: [what it says, what to do], or nothing.
func way(k: String) -> Array:
	var q := _bits(k)
	match q[0]:
		"home":
			return ["지도에서 보기", func(): main.look_at_map(q[1])] if main.ledger.lives(q[1]) else []
		"hall":
			return ["지도에서 보기", func(): main.look_at_door("museum")] if main.hall.known() and main.hall.has(q[1]) else []
		"feast":
			var on: bool = main.shared.plan.has(q[1]) and Kst.day() >= int(main.shared.plan[q[1]][0]) and Kst.day() <= int(main.shared.plan[q[1]][1])
			return ["달력 보기", func(): _page("diary", -1)] if on else []
		"ask":
			return ["수첩에서 보기", func(): _page("folk", FolkPages.order(main.book).find(Errand.words()[q[1]].who))] if main.story.errand.mine().on.has(q[1]) else []
	return []
func _page(mode: String, sel: int) -> void:
	main.book.close()
	main.open_book(mode)
	if sel >= 0 and main.book.visible:
		main.book.sel = sel
		main.book.draw_all()
