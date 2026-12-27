class_name Reel extends Control
## The pull between you and the fish: a length of split bamboo filled with water. Keep the net under the fish.
const S := Vector2(74, 340)
var fight: Fight
var kind := ""
var t := 0.
var shake := 0.
var font: Font
func _init() -> void:
	custom_minimum_size = S
	size = S
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
func _process(dt: float) -> void:
	if visible:
		t += dt
		queue_redraw()
func _pill(r: Rect2, c: Color, rad: int, edge := Color.TRANSPARENT, w := 0) -> void:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(rad)
	b.anti_aliasing_size = 1.2
	if w:
		b.border_color = edge
		b.set_border_width_all(w)
	draw_style_box(b, r)
func _draw() -> void:
	if not fight:
		return
	var off := Vector2(sin(t * 47.), cos(t * 39.)) * shake * 1.6
	draw_set_transform(off)
	var cane := Color("#d9b26a")
	var dark := Color("#8a6431")
	_pill(Rect2(Vector2(3, 5), S), Color(.05, .1, .1, .28), 26)
	_pill(Rect2(Vector2.ZERO, S), cane, 26, dark, 3)
	for y in [.02, .345, .67, .985]: # the joints
		_pill(Rect2(-4, S.y * y - 5, S.x + 8, 10), Color("#c79a52"), 5, dark, 2)
	var well := Rect2(12, 14, 34, S.y - 28)
	_pill(well, Color("#2f7f8c"), 15)
	var pts := PackedVector2Array([well.position + Vector2(0, 14), well.position + Vector2(well.size.x, 14), well.end - Vector2(0, 14), Vector2(well.position.x, well.end.y - 14)])
	draw_polygon(pts, PackedColorArray([Color("#8fd6d2"), Color("#8fd6d2"), Color("#1f5f74"), Color("#1f5f74")]))
	for i in 5:
		var y := fposmod(i * 67. - t * 22., well.size.y - 26.)
		draw_circle(Vector2(well.position.x + 8 + (i * 13) % 20, well.end.y - 13 - y), 1.6 + (i % 3) * .7, Color(1, 1, 1, .35))
	var h := well.size.y
	var at := func(v: float) -> float: return well.end.y - v / Fight.TRACK * h
	var on := fight.inside()
	var z := Rect2(well.position.x + 1, at.call(fight.zone + fight.bar), well.size.x - 2, fight.bar / float(Fight.TRACK) * h)
	_pill(z, Color(.98, .93, .72, .78 if on else .46), 12, Color("#fffdf2") if on else Color(1, 1, 1, .6), 2)
	var y0 := z.position.y + 10.
	while y0 < z.end.y - 6.: # the net's mesh
		draw_line(Vector2(z.position.x + 4, y0), Vector2(z.end.x - 4, minf(z.end.y - 4, y0 + 12)), Color(.45, .36, .16, .28), 1.4, true)
		draw_line(Vector2(z.end.x - 4, y0), Vector2(z.position.x + 4, minf(z.end.y - 4, y0 + 12)), Color(.45, .36, .16, .28), 1.4, true)
		y0 += 12.
	# The fish, in its own colours.
	var q: Dictionary = Fish.KINDS[kind]
	var p := Vector2(well.get_center().x, clampf(at.call(fight.fish), well.position.y + 12, well.end.y - 12))
	var lean := clampf(-fight.fish_v / 90., -1., 1.) * .7
	draw_set_transform(off + p, lean + sin(t * 9.) * .07, Vector2.ONE * (1.06 if on else .96))
	var body := PackedVector2Array()
	for i in 22:
		var a := i / 22. * TAU
		body.append(Vector2(cos(a) * 15., sin(a) * 9. * (1. - .18 * cos(a))))
	var tail := PackedVector2Array([Vector2(12, 0), Vector2(22, -8 + sin(t * 14.) * 2.), Vector2(19, 0), Vector2(22, 8 + sin(t * 14.) * 2.)])
	draw_colored_polygon(tail, Color(q.fin))
	draw_colored_polygon(body, Color(q.side))
	draw_polyline(body + PackedVector2Array([body[0]]), Color(q.top), 2., true)
	draw_circle(Vector2(-8, -2), 3.1, Color.WHITE)
	draw_circle(Vector2(-8.6, -2), 1.9, Color("#1c2026"))
	draw_set_transform(off)
	# How near it is.
	var bar := Rect2(54, 20, 9, S.y - 40)
	_pill(bar, Color(.25, .17, .08, .55), 4)
	var g := fight.got / float(Fight.FULL)
	var c := Color("#c8412f").lerp(Color("#e2b23c"), clampf(g * 2., 0., 1.)).lerp(Color("#3f9a63"), clampf(g * 2. - 1., 0., 1.))
	_pill(Rect2(bar.position.x, bar.end.y - bar.size.y * g, bar.size.x, bar.size.y * g), c, 4)
	draw_circle(Vector2(bar.get_center().x, bar.end.y - bar.size.y * g), 7., Color("#fffaf0"))
	draw_circle(Vector2(bar.get_center().x, bar.end.y - bar.size.y * g), 4.6, c)
