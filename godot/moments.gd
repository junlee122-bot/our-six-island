class_name Moments extends RefCounted
## A small thing of the season, once with each of them (design paper 40, words/moments.json): they say a line, you do something with your hands, and what that brings to their face.
## Kept in your own page as r.said["m-summer-2026"]: the day it was heard to its end. Walk off in the middle and it is offered again.
const A_DAY := 3
static var book := {}
var main: Node3D
var who := ""
var key := ""
var steps := [] # [[lines], button] in turn; the last has no button
var at := 0
var later := {} # who -> the day you had no time for it

func _init(m: Node3D) -> void:
	main = m
	if book.is_empty():
		book = JSON.parse_string(FileAccess.get_file_as_string("res://words/moments.json"))
static func season() -> String:
	var m := Faces.month()
	return "summer" if m in [6, 7, 8] else "winter" if m in [12, 1, 2] else ""
## A winter is one winter from December to February.
static func year() -> int:
	return Kst.date().year - (1 if Faces.month() < 3 else 0)
func _fits(l: Array) -> bool:
	var sky: Atmosphere = main.sky
	var here := {day = sky.time == "day", dusk = sky.time == "dusk", night = sky.time == "night", rain = sky.weather == "rain", snow = sky.weather == "snow"}
	here["in"] = main.shop.inside()
	here["out"] = not here["in"]
	return l.all(func(k): return here[k])
func _today() -> int:
	return main.bond.all().values().reduce(func(n, r): return n + r.said.keys().filter(func(k): return str(k).begins_with("m-") and int(r.said[k]) == Purse.day()).size(), 0)
func next(w: String) -> Array: # [key, scene, private]
	var s := season()
	if s == "" or w == Letters.HOST and s == "winter" and main.letters.up():
		return []
	var r: Dictionary = main.bond.of(w)
	for k in [["m", "season"], ["h", "help"]]:
		var o: Dictionary = book[k[1]].get(w, {}).get(s, {})
		var id := "m-%s-%s-%d" % [k[0], s, year()]
		if o and not r.said.has(id) and int(r.n) >= int(o.get("need", 0)) and _fits(o.when):
			return [id, o, k[0] == "h"]
	return []
## What they begin with, if there is something: [key, lines]. Bond asks when nothing else is waiting to be said.
func opening(w: String) -> Array:
	drop()
	if _today() >= A_DAY or later.get(w, -1) == Purse.day():
		return []
	if main.story.running() or main.story.visit.shown or main.harvest.asks(w) + main.letters.asks(w) or main.story.asks(w).any(func(a): return a[1] is String and (a[1] in ["story", "stay_home"] or a[1].begins_with("settle"))): # something larger is waiting to be asked; a race of paper boats or a bowl of soup can be had any day
		return []
	var n := next(w)
	if n.is_empty():
		return []
	var faces: Array = ["calm"] + Faces.CLOSE if n[2] else Faces.OPEN
	steps = []
	var l := []
	for i in n[1].say.size():
		l.append("{%s}%s" % [faces[i], str(n[1].say[i]).replace("{me}", main.bond.me())])
		var hand: String = n[1].hand[i] if i < n[1].hand.size() else ""
		if hand or i == n[1].say.size() - 1:
			steps.append([l, hand])
			l = []
	who = w
	key = n[0]
	at = 0
	return ["", steps[0][0]] # it counts only at its end, so there is no key yet
func on() -> bool:
	return who != ""
func drop() -> void:
	who = ""
	key = ""
	steps = []
## The one button for your hands, and the way out.
func asks(w: String) -> Array:
	return [[steps[at][1], "moment_go"], ["다른 얘기부터 할게", "moment_no"]] if on() and w == who and at < steps.size() and steps[at][1] else []
func answer(k: String) -> void:
	if k == "moment_no": # you came for something else: they do not bring it up again today
		later[who] = Purse.day()
		drop()
		main.choices()
		return
	at += 1
	main.show_lines(steps[at][0], func():
		if at >= steps.size() - 1:
			finish()
		main.choices())
## The last line has been read.
func finish() -> void:
	if on():
		main.bond.of(who).said[key] = Purse.day()
		drop()
		main.keep()
