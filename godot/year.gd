class_name Year extends RefCounted
## What is written on a day. The wooden calendar in the hall and your own notebook read the same thing here; the notebook adds what is only yours.
## Days are the island's days (kst.gd): one number from five in the morning to the next. A thing is only written down here once the game can really do it.
const FRIENDS := {seungjun = [1, 22], hohyeon = [7, 10], dowon = [8, 2], minseo = [8, 2], gangjae = [10, 6], minjae = [11, 12]} # month and day, and never more. Of the other three nobody has told us
## Feasts of the moon's calendar, by the sun's. No table for a year, nothing written: a guess would be a wrong day.
const MOON := {
	2027: [[2, 7], [2, 21], [6, 9], [9, 15]], 2028: [[1, 27], [2, 10], [5, 28], [10, 3]], 2029: [[2, 13], [2, 27], [6, 16], [9, 22]],
	2030: [[2, 3], [2, 17], [6, 5], [9, 12]], 2031: [[1, 23], [2, 6], [6, 24], [10, 1]], 2032: [[2, 11], [2, 25], [6, 12], [9, 19]]}
const FEASTS := [["설날", "한 해가 새로 열려요. 만나면 새해 인사부터 해요."], ["정월대보름", "한 해의 첫 보름달이 떠요."], ["단오", "여름이 문턱까지 왔어요."], ["추석", "달이 가장 둥근 밤이에요."]]
const SEASON := ["겨울", "봄", "여름", "가을"]
## What the island does together. The days are the server's (shared.gd); each comes in here with the thing itself.
const TOGETHER := {fold = ["모서리를 열어 봐", "우체국 옆 선반. 이웃과 친구, 내년의 나에게 편지를 접어요. 아무 때나 와도 돼요."], name = ["이름이 긴 채소", "가게 뒤 풀밭. 채소를 그리고 이름을 지어요. 아무 때나 와도 돼요."], lights = ["한 박자 늦는 바다", "낚시 기록소 앞. 낮 12시 50분, 밤 8시 50분, 9시 50분에 불꽃이 떠요."], wing = ["손수건 나비", "광장 옆 벚나무 아래. 꽃잎을 손수건에 접어요. 아무 때나 와도 돼요."], soup = ["화롯가 수프", "저녁 8시 50분, 회관 화덕. 낮에는 냄비에 한 조각씩 보태요."]}
static func season(month: int) -> int:
	return (month % 12) / 3

## Whose birthday it is on that day.
static func born(d: int) -> Array:
	var o := Kst.date(d)
	return FRIENDS.keys().filter(func(w): return FRIENDS[w] == [o.month, o.day]).map(func(w): return str(w))
## [{k: which mark, t: what, s: more about it, who}], the most important first.
static func on(d: int, main: Node3D, mine := false) -> Array:
	var o := Kst.date(d)
	var l := []
	var b := born(d)
	if b:
		var n := " · ".join(b.map(func(w): return main.NAMES[w]))
		l.append({k = "cake", t = n + ("의 생일" if b.size() == 1 else ", 함께 맞는 생일"), s = ("오늘은 내 생일이에요. 느긋하게 보내요." if b.size() == 1 else "내 생일이기도 해요. 같이 축하해요.") if main.me.who in b else "광장에 케이크가 놓이는 날이에요." if b.size() == 1 else "케이크 하나에 이름이 둘이에요."})
	if MOON.has(o.year):
		for i in 4:
			if MOON[o.year][i] == [o.month, o.day]:
				l.append({k = "moon", t = FEASTS[i][0], s = FEASTS[i][1]})
	for k in main.shared.plan if main.shared else {}: # only what this island's server knows how to hold
		if TOGETHER.has(k) and d >= main.shared.plan[k][0] and d <= main.shared.plan[k][1]:
			l.append({k = "flag", t = TOGETHER[k][0], s = TOGETHER[k][1]})
	if main.news:
		for e in main.news.live.events:
			if Kst.at(e.at) == d:
				var c := Kst.clock(e.at)
				l.append({k = "bell", t = e.title, s = "%s, %s에서 모여요." % [hour(c), News.PLACES[e.place]]})
	if main.ledger.few():
		var first: int = main.ledger.live.values().reduce(func(a, h): return mini(a, int(h[1])), 1 << 30)
		var came: Array = main.ledger.live.keys().filter(func(w): return int(main.ledger.live[w][1]) == d and d > first)
		if came:
			l.append({k = "home", t = "%s 이사 온 날" % ", ".join(came.map(func(w): return _name(main, w))), s = "이날부터 이웃이 되었어요.", who = came[0]})
	if mine:
		l.append_array(own(d, main))
	return l
static func _name(main: Node3D, who: String) -> String:
	return main.hud.NAMES_.get(who, who)
## Only what has really been, or what already grows in your yard.
static func own(d: int, main: Node3D) -> Array:
	var l := []
	var o := Kst.date(d)
	var bond: Dictionary = main.bond.all()
	var says := {first = [], hundred = [], year = []}
	for w in bond:
		var met := int(bond[w].met)
		if met < 0 or met > Kst.day():
			continue
		var m := Kst.date(met)
		if met == d:
			says.first.append(w)
		elif met + 99 == d:
			says.hundred.append(w)
		elif d > met and [m.month, m.day] == [o.month, o.day]:
			says.year.append(w)
	for k in says:
		var w: Array = says[k]
		if w:
			var n := ", ".join(w.slice(0, 3).map(func(q): return _name(main, q))) + (" 외 %d명" % (w.size() - 3) if w.size() > 3 else "")
			l.append({k = "heart", who = w[0], t = {first = "처음 만난 날", hundred = "만난 지 백 일", year = "처음 만났던 날"}[k], s = n})
	var lit: Dictionary = main.purse.mine().get("feast", {}).get(str(o.year), {})
	var deeds: Dictionary = main.purse.mine().get("deeds", {})
	for w in born(d):
		var book: Dictionary = deeds.get(SignPage.id(w, o.year), {})
		if book.get("v") == "book":
			l.append({k = "cake", t = "내 방명록", s = "친구 %d명이 한 줄씩 적어 주었어요." % book.with.size()})
		elif lit.has(w) or book:
			l.append({k = "cake", t = "%s의 생일" % main.NAMES[w], s = " ".join((["초에 불을 켜고"] if lit.has(w) and book else ["광장 케이크에 불을 켜 주었어요."] if lit.has(w) else []) + (["방명록에 한 줄 적었어요."] if book else []))})
	for id in deeds:
		if id.begins_with("name-") and int(deeds[id].get("day", -1)) == d:
			var whose: String = id.get_slice("-", 2)
			var q := LongName.parse(deeds[id].v)
			if whose == main.me.who and q:
				var p := LongName.of(whose, deeds[id].with.reduce(func(a, s): a[s.get_slice(":", 0)] = s.get_slice(":", 1); return a, {whose: deeds[id].v}))
				l.append({k = "heart", t = LongName.said(p), s = "%s 이은 이름이에요." % Talk.with(", ".join(p.came.slice(1).map(func(e): return main.NAMES.get(e[0], e[0])))) if p.came.size() > 1 else "내가 그리고 이름 지은 채소예요."})
			elif LongName.number(deeds[id].v):
				l.append({k = "heart", t = "이름이 긴 채소", s = "%s의 채소에 ‘%s’ 한 단어를 이었어요." % [main.NAMES.get(whose, whose), LongName.WORDS[int(deeds[id].v)]]})
		if id.begins_with("wing-") and int(deeds[id].get("day", -1)) == d:
			l.append({k = "heart", t = "손수건 나비", s = "%s 한쪽씩 놓아 접었어요." % Talk.with(main.NAMES.get(deeds[id].with[0].get_slice(":", 0), "")) if deeds[id].with else "꽃잎을 놓고 손수건을 접었어요."})
		if (id.begins_with("meal-") or id.begins_with("plate-")) and int(deeds[id].get("day", -1)) == d and Meal.said(main, deeds[id]):
			l.append(Meal.said(main, deeds[id]))
		if id.begins_with("soup-%d-" % d):
			var q: Dictionary = deeds[id]
			l.append({k = "heart", t = "화롯가 수프", s = {warm = "%s 함께 먹었어요" % Talk.with(", ".join(q.with.map(func(w): return main.NAMES.get(w, w)))) if q.with else "화덕 앞에서 한 그릇 먹었어요", kept = "남겨 둔 한 그릇을 먹었어요", helped = "수프를 거들었어요"}.get(q.v, "")})
	var folded: Dictionary = main.letters.book() if main.letters else {}
	if folded:
		var to: Array = []
		for y in folded.to:
			to.append_array(folded.to[y].keys().filter(func(w): return int(folded.to[y][w].day) == d))
		if to:
			l.append({k = "heart", t = "모서리를 열어 봐", s = "%s에게 편지를 부쳤어요." % ", ".join(to.slice(0, 5).map(func(w): return _name(main, w))) if to.size() < 6 else "이웃 %d명에게 편지를 부쳤어요." % to.size()})
		if folded.next.values().any(func(q): return int(q.day) == d):
			l.append({k = "heart", t = "내년의 나에게", s = "편지 한 통을 맡겼어요."})
		var came: Array = folded.got.values().filter(func(q): return int(q.day) == d).map(func(q): return main.NAMES.get(q.from, q.from))
		if came:
			l.append({k = "heart", t = "모서리를 열어 봐", s = "%s 편지를 바꿨어요." % Talk.with(", ".join(came))})
	var saw: Array = deeds.keys().filter(func(id): return id.begins_with("lights-%d-" % d)) # however many of that day
	if saw:
		var with := []
		var sent := ""
		for id in saw:
			with.append_array(deeds[id].with.filter(func(w): return not w in with))
			sent = deeds[id].v.get_slice("/", 0) if deeds[id].v.get_slice("/", 0) else sent
		l.append({k = "heart", t = "한 박자 늦는 바다", s = " ".join((["%s 보내고"  % Talk.object(Lights.named(sent))] if sent else []) + ["%s 함께 봤어요." % Talk.with(", ".join(with.map(func(w): return main.NAMES.get(w, w)))) if with else "바다의 대답을 봤어요."])})
	var grown := {}
	for q in main.purse.mine().crops:
		if int(q[3]) + Play.CROPS[q[0]].days == d:
			grown[q[0]] = grown.get(q[0], 0) + 1
	if grown:
		l.append({k = "sprout", t = "마당에서 다 자라요" if d > Kst.day() else "마당에서 다 자랐어요", s = ", ".join(grown.keys().map(func(k): return "%s %d포기" % [Goods.about(k).name, grown[k]]))})
	return l
## The next day after d on which something is written: [day, what], or [].
static func next(d: int, main: Node3D, mine := false) -> Array:
	for i in range(1, 367):
		var l := on(d + i, main, mine)
		if l:
			return [d + i, l[0]]
	return []

# ---- the hour
const HOURS := {day = 0., dusk = .55, night = .72}
## How long until it is `t` on the island: seconds. -1 when the hour is yours to choose and there is nothing to wait for.
static func till(main: Node3D, t: String) -> float:
	if not (main.net.url and main.net.state == "on"):
		return -1.
	return fposmod(HOURS[t] * Net.DAYS - fposmod(Kst.now(), Net.DAYS), Net.DAYS)
static func long(s: float) -> String:
	return "%d분 뒤" % ceili(s / 60. - .001) if s > 60.01 else "곧"
## For a door that is shut till evening.
static func opens(main: Node3D) -> String:
	var s := till(main, "dusk")
	return "해가 지면 문을 열어요" if s < 0. else "%s, %s에 문을 열어요" % [long(s), hour(Kst.clock(Kst.now() + s))]
## What the hour is good for, for the foot of the page.
static func soon(main: Node3D) -> String:
	return "노을이 지면 골동품, 카드, 윷판 · " + main.trade.tonight() if main.sky.time == "day" else "밤 골동품, 카드 탁자, 윷판이 열려 있어요"
static func hour(c: Dictionary) -> String:
	return "%s %d시" % ["오전" if c.hour < 12 else "오후", (int(c.hour) + 11) % 12 + 1] + (" %d분" % c.minute if c.minute else "")
## Seoul's hour, and where the island's sky stands: they are two things, and both are told.
static func now(main: Node3D) -> String:
	var s := "한국 시각 " + hour(Kst.clock())
	if not (main.net.url and main.net.state == "on"):
		return s
	var t: float = Kst.now()
	var u := fposmod(t, Net.DAYS)
	var at: String = Net.sky(t)[0]
	var left: float = {day = .55, dusk = .72, night = 1.}[at] * Net.DAYS - u
	return s + " · 섬은 %s, %s까지 %s" % [{day = "낮", dusk = "노을", night = "밤"}[at], {day = "노을", dusk = "밤", night = "아침"}[at], ("%d분" % ceili(left / 60. - .001)) if left > 60.01 else "곧"]
