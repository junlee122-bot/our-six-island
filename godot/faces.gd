class_name Faces extends RefCounted
## What everybody who lives here wears in a month, the same for the whole island, and which of the drawings goes with it (design paper 40).
## Six feelings: calm, gasp and laugh are for anybody. flutter, shy and tender appear only where a line asks for them by name: "{shy}…" in front of it.
## Having the drawing, or being close, is no reason to show one; and none of it ever leaves this computer.
const OPEN := ["calm", "gasp", "laugh"]
const CLOSE := ["flutter", "shy", "tender"]
const SAME := {joy = "laugh", hooray = "laugh", clap = "laugh"}
const FURRED := "volibas" # his everyday uniform is the one with the fur
## Words that carry something, for the drawing alone: the body listens to fewer (Feel.hear).
const SAYS := [["laugh", ["하하", "호호", "후후", "크하", "푸하", "흐흐", "헤헤", "고맙", "고마워", "고마운", "감사합니다", "축하", "최고", "다행", "신난다", "잘했", "기뻐", "기쁘", "반가", "즐거"]],
	["gasp", ["깜짝", "어머", "세상에", "?!", "앗", "어라", "어이쿠", "맙소사", "뭐?", "뭐라고?", "정말요?", "정말?", "잠깐!", "아니, "]]]
static var on := {} # who -> what they have on over their own: "", "gwen_w", "jeong_s"

static func month() -> int:
	return Kst.date().month
## What to put on this month, if they have such a thing.
static func coat(who: String) -> String:
	var m := month()
	var k := who + ("_w" if m in [12, 1, 2] else "_s" if m in range(5, 10) else "_")
	return k if not Figure.kit.is_empty() and Figure.kit.people.has(k) else ""
static func warm(who: String, c: String) -> bool:
	return c.ends_with("_w") or who == FURRED and c == ""
static func path(who: String, c: String, k: String, close := false) -> String:
	k = SAME.get(k, k)
	if not (k in OPEN or close and k in CLOSE):
		k = "calm"
	var at := "res://people/face-%s-%s-%s.webp" % [who, "winter" if warm(who, c) else "day", k]
	if not ResourceLoader.exists(at):
		at = "res://people/portrait-%s.webp" % who
	return at if ResourceLoader.exists(at) else ""
## [the feeling a line asks for by name or "", the line without it]
static func named(l: String) -> Array:
	if l.begins_with("{"):
		var i := l.find("}")
		var k := l.substr(1, i - 1)
		if k in OPEN or k in CLOSE:
			return [k, l.substr(i + 1)]
	return ["", l]
static func hear(l: String) -> String:
	for q in SAYS:
		for w in q[1]:
			if Feel.begins(l, w):
				return q[0]
	return ""

## Nobody changes before your eyes: one at a time, only while they cannot be seen and nobody is in the middle of anything with you.
static func step(main: Node3D) -> void:
	if main.talking or main.story.running():
		return
	for q in main.crowd + [{who = "gabung", fig = main.G.fig}]:
		if not on.has(q.who) or on[q.who] == coat(q.who) or q.who == "mongeul" and main.story.hung: # her hat is out there
			continue
		var at: Vector3 = q.fig.root.global_position + Vector3(0, .9, 0)
		if q.fig.root.is_visible_in_tree() and at.distance_to(main.cam.global_position) < 60. and [Vector3.ZERO, Vector3(.9, 0, 0), Vector3(-.9, 0, 0), Vector3(0, .9, 0), Vector3(0, -.9, 0)].any(func(o): return main.cam.is_position_in_frustum(at + o)):
			continue
		q.fig.dress({coat = coat(q.who)})
		return
