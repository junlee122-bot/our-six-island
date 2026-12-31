extends Node
## One game at a time on one set of saves: two would write over each other's book. Whoever is first holds a door on this computer (127.0.0.1, seen by
## nobody outside) and says so to whoever knocks. When the game is gone, however it went, so is the door.
const WORD := "moshi2 is here"
var door := TCPServer.new()
var guests: Array = []
static func port() -> int:
	return 41000 + absi(OS.get_user_data_dir().hash()) % 8000
## "" when this one is the only one; "busy" when another is up.
func hold() -> String:
	for i in 12: # the one before may just be on its way out
		if door.listen(port(), "127.0.0.1") == OK:
			return ""
		var p := StreamPeerTCP.new()
		if p.connect_to_host("127.0.0.1", port()) == OK:
			var heard := PackedByteArray()
			for k in 80: # it may be busy waking up
				p.poll()
				if p.get_status() == StreamPeerTCP.STATUS_CONNECTED and p.get_available_bytes() > 0:
					heard.append_array(p.get_data(p.get_available_bytes())[1])
				if heard.get_string_from_utf8().begins_with(WORD):
					return "busy"
				if p.get_status() == StreamPeerTCP.STATUS_ERROR or p.get_status() == StreamPeerTCP.STATUS_NONE:
					break
				await get_tree().create_timer(.1).timeout
			if p.get_status() == StreamPeerTCP.STATUS_CONNECTED:
				return "" # some other program has that door; it has nothing to do with us
		await get_tree().create_timer(.25).timeout
	return ""
func _process(_dt: float) -> void:
	if door.is_listening() and door.is_connection_available():
		var p := door.take_connection()
		p.put_data(WORD.to_utf8_buffer())
		guests.append([p, Time.get_ticks_msec()])
	guests = guests.filter(func(q): return Time.get_ticks_msec() - q[1] < 3000)
func _exit_tree() -> void:
	guests = []
	door.stop()
