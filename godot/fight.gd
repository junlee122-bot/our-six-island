class_name Fight extends RefCounted
## 손맛 미니게임, the same rules as the first village (app/lounge-fish-minigame.ts), whole numbers only: a catch zone you lift
## by holding and drop by letting go, a fish that swims as its kind does. 40 steps a second. The same seed and the same holds
## always end the same way, so a server can replay a catch later.
const TRACK := 10000
const FULL := 10000
const TICK := .025
const MOVE := {calm = 16, dart = 16, sink = 20, float = 20, mixed = 22}
var kind := "calm"
var hard := 15
var bar := 3100
var gain := 42
var loss := 35
var tick := 0
var zone := 0
var zone_v := 0
var fish := 0
var fish_v := 0
var target := 0
var got := 3000
var perfect := true
var done := ""
var a := 0

func _init(seed_: int, kind_: String, hard_: int, bar_ := 3100) -> void:
	a = seed_ & 0xffffffff
	kind = kind_
	hard = hard_
	bar = bar_
	loss = 30 + hard / 3
	fish = 1000 + roll(2500)
	target = fish

static func _mul(x: int, y: int) -> int:
	return (x * y) & 0xffffffff
func roll(n: int) -> int:
	a = (a + 0x6d2b79f5) & 0xffffffff
	var t := _mul(a ^ (a >> 15), a | 1)
	t = (t ^ ((t + _mul(t ^ (t >> 7), t | 61)) & 0xffffffff)) & 0xffffffff
	var u := (t ^ (t >> 14)) & 0xffffffff
	return u % n if n > 0 else 0
func inside() -> bool:
	return fish >= zone and fish <= zone + bar

func step(hold: bool) -> void:
	if done:
		return
	tick += 1
	var top_speed := 50 + hard * 22 / 10
	var accel := 4 + hard / 10
	if roll(1000) < MOVE[kind] + hard * 2 / 5:
		var b: String = ["calm", "dart", "sink", "float"][roll(4)] if kind == "mixed" else kind
		var surge := roll(4) == 0
		match b:
			"calm":
				target = clampi(fish + roll(4001) - 2000, 0, TRACK)
			"dart":
				target = roll(TRACK + 1)
				fish_v += 20 + hard / 2 if target > fish else -(20 + hard / 2)
			"sink":
				target = roll(TRACK + 1) if surge else roll(5501)
			_:
				target = roll(TRACK + 1) if surge else TRACK - roll(5501)
	var desired := clampi((target - fish) / 4, -top_speed, top_speed)
	var wobble := hard / 8
	fish_v += clampi(desired - fish_v, -accel, accel) + (roll(wobble * 2 + 1) - wobble if wobble else 0)
	fish_v = clampi(fish_v, -(top_speed + 60), top_speed + 60)
	fish += fish_v
	if fish <= 0 or fish >= TRACK:
		fish = clampi(fish, 0, TRACK)
		fish_v = 0
	zone_v = clampi(zone_v + (9 if hold else -9), -200, 200)
	zone += zone_v
	if zone < 0:
		zone = 0
		zone_v = -zone_v / 3 if zone_v <= -30 else 0
	elif zone > TRACK - bar:
		zone = TRACK - bar
		zone_v = 0
	if inside():
		got = mini(FULL, got + gain)
	elif tick > 20:
		got = maxi(0, got - loss)
		perfect = false
	if got >= FULL:
		done = "caught"
	elif got <= 0 or tick >= 1800:
		done = "escaped"

## A fair player, for tests and photographs: looks again every 75 ms.
var _lag := 0
var _hold := false
func bot() -> bool:
	if _lag <= 0:
		_hold = fish > zone + bar / 2 + zone_v * 6
		_lag = 3
	_lag -= 1
	return _hold
