extends SceneTree
## How an umbrella is held over each hair there is (brolly.gd): the friends', every cut of the salon, the residents' in each season; and the first two with every cap on.
## After new hair, hats or people:   godot --headless --path godot --script bake_brolly.gd
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.set_process(false)
	m.net.set_process(false)
	Brolly.found = {"-" = []}
	var o := {}
	for cut in m.FRIENDS + Salon.cuts().keys():
		for cap in [""] + Trinket.all("cap"):
			m.P.fig.dress({hair = cut, cap = cap})
			o[Brolly.key(m.P.fig)] = Brolly.measure(m.P.fig)
		m.P.fig.dress({cap = ""})
	for q in m.crowd:
		if q.who in m.FRIENDS or Figure.LANTERNS.has(q.who):
			continue
		for coat in [""] + Figure.kit.people.keys().filter(func(k): return k.begins_with(q.who + "_")):
			q.fig.dress({coat = coat})
			o[Brolly.key(q.fig)] = Brolly.measure(q.fig)
	var t := FileAccess.open(Brolly.BOOK, FileAccess.WRITE)
	t.store_string(JSON.stringify(o, "", true))
	t.close()
	print("%d kinds of hair" % o.size())
	quit()
