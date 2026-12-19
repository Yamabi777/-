class_name NetManager
extends Node
## Сетевой слой LAN/Radmin VPN (ENet): хост/клиент, лобби, рассылка состояний игроков, машин, мест, NPC, дверей и окружения.

const PORT := 27015
const MAX_CLIENTS := 7
const HEROES := ["igor", "eldar", "pgf", "dima", "spartak", "narych", "nikita"]

signal status_changed(text: String)
signal roster_changed
signal connection_changed
signal game_start_received
signal seats_changed(seats: Dictionary)
signal player_state_received(pid: int, state: Dictionary)
signal vehicle_state_received(state: Dictionary)
signal vehicle_horn_received(vidx: int)
signal env_state_received(t: float, rain: bool, spd: int)
signal npc_hit_received(idx: int, dmg: float, dir: Vector3, kind: String, from: Vector3)
signal npcs_snapshot_received(data: Array)
signal door_state_received(idx: int, open: bool)
signal peer_removed(pid: int)
signal connection_failed_signal
signal disconnected_from_server

var main: Node = null
var mode: String = "offline"  # offline | host | client
var my_id: int = 1
var local_hero: String = "igor"
var server_ip: String = ""
var connected_ok: bool = false
var game_started_net: bool = false
var roster: Dictionary = {}
var order: Array = []
var vehicle_seats: Dictionary = {}
var _pending: Array = []
var _next_idx: int = 0
var ping_ms: int = 0
var _ping_sent_ms: int = 0
var _ping_timer: float = 0.0
var last_status: String = "Сетевая игра выключена · хост: «Создать игру», клиенты: IP хоста (26.x.x.x) → «Подключиться»"


func setup(m: Node) -> void:
	main = m
	var mp := multiplayer
	if not mp.peer_connected.is_connected(_on_peer_connected):
		mp.peer_connected.connect(_on_peer_connected)
		mp.peer_disconnected.connect(_on_peer_disconnected)
		mp.connected_to_server.connect(_on_connected_to_server)
		mp.connection_failed.connect(_on_connection_failed)
		mp.server_disconnected.connect(_on_server_disconnected)


func is_online() -> bool:
	return mode != "offline"


func is_host() -> bool:
	return mode == "host"


func get_my_idx() -> int:
	var idx := order.find(my_id)
	return maxi(0, idx)


static func pick_seat(seats: Array) -> int:
	for i in 4:
		if i < seats.size() and int(seats[i]) == -1:
			return i
	return -1


static func _valid_hero(h: String) -> String:
	return h if HEROES.has(h) else "igor"


func _hero_name(hero_id: String) -> String:
	var d: CharacterData = load("res://resources/characters/%s.tres" % _valid_hero(hero_id))
	if d != null:
		return d.display_name
	return hero_id


func _local_nickname(hero_id: String) -> String:
	var nick := String(GameSettings.get_val("nickname")).strip_edges()
	if nick != "":
		return nick
	return _hero_name(hero_id)


func get_primary_ip() -> String:
	var ips := get_local_ips()
	for ip in ips:
		if String(ip).begins_with("26."):
			return String(ip)
	if not ips.is_empty():
		return String(ips[0])
	return "127.0.0.1"


func get_local_ips() -> Array:
	var radmin: Array = []
	var other: Array = []
	for a in IP.get_local_addresses():
		var s := String(a)
		if not s.contains(".") or s.begins_with("127.") or s.begins_with("169.254."):
			continue
		if s.begins_with("26."):
			if not radmin.has(s):
				radmin.append(s)
		elif not s.begins_with("0."):
			if not other.has(s):
				other.append(s)
	return radmin + other


func ip_line() -> String:
	var ips := get_local_ips()
	if ips.is_empty():
		return "IP не найден (проверьте Radmin VPN)"
	var picked: Array = []
	var has_radmin := false
	for ip in ips:
		if String(ip).begins_with("26."):
			picked.append(ip)
			has_radmin = true
			if picked.size() >= 2:
				break
	if picked.is_empty():
		picked.append(ips[0])
		if ips.size() > 1:
			picked.append(ips[1])
	var txt := ", ".join(picked)
	if has_radmin:
		txt += " (Radmin VPN)"
	else:
		txt += " — Radmin VPN не обнаружен, включите его"
	return txt


func status_text() -> String:
	if mode == "host":
		return "Хост · ваш IP: %s · порт %d UDP. Друзья в Radmin VPN вводят этот IP." % [ip_line(), PORT]
	if mode == "client":
		if connected_ok:
			return "Клиент · подключено к %s:%d · в лобби: %d" % [server_ip, PORT, roster.size()]
		return "Подключение к %s:%d…" % [server_ip, PORT]
	return last_status


func _set_status(t: String) -> void:
	last_status = t
	if mode == "host":
		t = status_text()
	status_changed.emit(t)


func _reset_state() -> void:
	mode = "offline"
	connected_ok = false
	game_started_net = false
	roster.clear()
	order.clear()
	vehicle_seats.clear()
	_pending.clear()
	_next_idx = 0
	my_id = 1


func host_game(hero_id: String) -> int:
	if mode != "offline":
		leave()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, MAX_CLIENTS)
	if err != OK:
		last_status = "Не удалось создать сервер (порт %d занят? код %d)" % [PORT, err]
		status_changed.emit(last_status)
		return err
	multiplayer.multiplayer_peer = peer
	_reset_state()
	mode = "host"
	my_id = 1
	local_hero = _valid_hero(hero_id)
	roster[1] = {"hero": local_hero, "name": _local_nickname(local_hero), "idx": 0}
	order = [1]
	_next_idx = 1
	status_changed.emit(status_text())
	roster_changed.emit()
	connection_changed.emit()
	return OK


func join_game(ip: String, hero_id: String) -> int:
	if mode != "offline":
		leave()
	var addr := ip.strip_edges()
	if addr == "":
		last_status = "Введите IP хоста из Radmin VPN"
		status_changed.emit(last_status)
		return ERR_INVALID_PARAMETER
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(addr, PORT)
	if err != OK:
		last_status = "Не удалось начать подключение (код %d)" % err
		status_changed.emit(last_status)
		return err
	multiplayer.multiplayer_peer = peer
	_reset_state()
	mode = "client"
	server_ip = addr
	GameSettings.set_val("last_ip", addr, true)
	local_hero = _valid_hero(hero_id)
	my_id = multiplayer.get_unique_id()
	status_changed.emit(status_text())
	connection_changed.emit()
	return OK


func leave() -> void:
	if mode == "offline":
		return
	game_started_net = false
	connected_ok = false
	var mp := multiplayer
	var p: MultiplayerPeer = mp.multiplayer_peer
	if p != null:
		p.close()
	mp.multiplayer_peer = OfflineMultiplayerPeer.new()
	_reset_state()
	last_status = "Сетевая игра выключена · хост: «Создать игру», клиенты: IP хоста (26.x.x.x) → «Подключиться»"
	status_changed.emit(last_status)
	roster_changed.emit()
	connection_changed.emit()


func set_local_hero(hero_id: String) -> void:
	local_hero = _valid_hero(hero_id)
	var nm := _local_nickname(local_hero)
	if mode == "host":
		if roster.has(1):
			roster[1]["hero"] = local_hero
			roster[1]["name"] = nm
		_net_roster.rpc(roster, order)
		roster_changed.emit()
	elif mode == "client" and connected_ok:
		_net_update_hero.rpc_id(1, local_hero, nm)


func host_start_game() -> void:
	if mode != "host":
		return
	game_started_net = true
	for pid in order:
		if int(pid) != 1:
			_net_start_game.rpc_id(int(pid), roster, order)
			_net_seats_update.rpc_id(int(pid), vehicle_seats)


func on_world_ready(m: Node) -> void:
	if mode == "offline":
		return
	if mode == "host":
		vehicle_seats.clear()
		if m != null and m.get("vehicles") != null:
			var vehs: Array = m.get("vehicles")
			for i in vehs.size():
				var v = vehs[i]
				if v is Vehicle and (v as Vehicle).accessible:
					vehicle_seats[i] = [-1, -1, -1, -1]
		_net_seats_update.rpc(vehicle_seats)
		seats_changed.emit(vehicle_seats.duplicate(true))


# ---------------- запросы мест ----------------

func request_vehicle_enter(vidx: int) -> void:
	if mode == "offline":
		return
	if mode == "host":
		_server_assign_seat(my_id, vidx)
	else:
		_net_seat_request.rpc_id(1, vidx)


func request_vehicle_exit(vidx: int) -> void:
	if mode == "offline":
		return
	if mode == "host":
		_server_release_seat(my_id, vidx)
	else:
		_net_seat_release.rpc_id(1, vidx)


func _server_assign_seat(pid: int, vidx: int) -> void:
	if mode != "host" or not game_started_net:
		return
	vidx = int(vidx)
	if not vehicle_seats.has(vidx):
		return
	for k in vehicle_seats.keys():
		if (vehicle_seats[k] as Array).has(pid):
			return
	var seats: Array = vehicle_seats[vidx]
	var seat := pick_seat(seats)
	if seat < 0:
		return
	seats[seat] = pid
	vehicle_seats[vidx] = seats
	_net_seats_update.rpc(vehicle_seats)
	seats_changed.emit(vehicle_seats.duplicate(true))


func _server_release_seat(pid: int, vidx: int) -> void:
	if mode != "host":
		return
	vidx = int(vidx)
	if not vehicle_seats.has(vidx):
		return
	var seats: Array = vehicle_seats[vidx]
	var pos := seats.find(pid)
	if pos < 0:
		# ищем в любой машине
		for k in vehicle_seats.keys():
			var st: Array = vehicle_seats[k]
			var p2 := st.find(pid)
			if p2 >= 0:
				st[p2] = -1
				vehicle_seats[k] = st
				_net_seats_update.rpc(vehicle_seats)
				seats_changed.emit(vehicle_seats.duplicate(true))
				return
		return
	seats[pos] = -1
	vehicle_seats[vidx] = seats
	_net_seats_update.rpc(vehicle_seats)
	seats_changed.emit(vehicle_seats.duplicate(true))


func _release_all_seats(pid: int) -> void:
	var changed := false
	for k in vehicle_seats.keys():
		var st: Array = vehicle_seats[k]
		var p := st.find(pid)
		if p >= 0:
			st[p] = -1
			vehicle_seats[k] = st
			changed = true
	if changed:
		_net_seats_update.rpc(vehicle_seats)
		seats_changed.emit(vehicle_seats.duplicate(true))


# ---------------- отправка частых состояний ----------------

func send_player_state(st: Dictionary) -> void:
	if mode == "offline":
		return
	_net_player_state.rpc(st)


func send_vehicle_state(st: Dictionary) -> void:
	if mode == "offline":
		return
	_net_vehicle_state.rpc(st)


func send_vehicle_horn(vidx: int) -> void:
	if mode == "offline" or (mode != "host" and not connected_ok):
		return
	_net_vehicle_horn.rpc(vidx)


func _process(delta: float) -> void:
	if mode == "client" and connected_ok:
		_ping_timer -= delta
		if _ping_timer <= 0.0:
			_ping_timer = 2.0
			_ping_sent_ms = Time.get_ticks_msec()
			_net_ping.rpc_id(1, _ping_sent_ms)


func send_env_state(t: float, rain: bool, spd: int) -> void:
	if mode != "host":
		return
	_net_env_state.rpc(t, rain, spd)


func send_npcs_snapshot(data: Array) -> void:
	if mode != "host":
		return
	_net_npcs_snapshot.rpc(data)


func send_npc_hit(idx: int, dmg: float, dir: Vector3, kind: String, from: Vector3) -> void:
	if mode == "offline":
		return
	_net_npc_hit.rpc(idx, dmg, dir, kind, from)


func send_door_state(idx: int, open: bool) -> void:
	if mode == "offline":
		return
	_net_door_state.rpc(idx, open)


# ---------------- RPC ----------------

@rpc("any_peer", "call_remote", "reliable")
func _net_hello(hero: String, nickname: String) -> void:
	if mode != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	_pending.erase(id)
	var nm := nickname if nickname != "" else _hero_name(hero)
	if not roster.has(id):
		var idx := _next_idx
		_next_idx += 1
		roster[id] = {"hero": _valid_hero(hero), "name": nm, "idx": idx}
		order.append(id)
	else:
		roster[id]["hero"] = _valid_hero(hero)
		roster[id]["name"] = nm
	_net_roster.rpc(roster, order)
	roster_changed.emit()
	if game_started_net:
		_net_start_game.rpc_id(id, roster, order)
		_net_seats_update.rpc_id(id, vehicle_seats)


@rpc("any_peer", "call_remote", "reliable")
func _net_update_hero(hero: String, nickname: String = "") -> void:
	if mode != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	if roster.has(id):
		roster[id]["hero"] = _valid_hero(hero)
		roster[id]["name"] = nickname.strip_edges() if nickname.strip_edges() != "" else _hero_name(hero)
		_net_roster.rpc(roster, order)
		roster_changed.emit()


@rpc("any_peer", "call_remote", "unreliable")
func _net_ping(sent_ms: int) -> void:
	if mode != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	_net_pong.rpc_id(id, sent_ms)


@rpc("authority", "call_remote", "unreliable")
func _net_pong(sent_ms: int) -> void:
	ping_ms = maxi(0, Time.get_ticks_msec() - sent_ms)


@rpc("authority", "call_remote", "reliable")
func _net_roster(roster_data: Dictionary, order_data: Array) -> void:
	roster = roster_data.duplicate(true)
	order = order_data.duplicate()
	roster_changed.emit()
	status_changed.emit(status_text())


@rpc("authority", "call_remote", "reliable")
func _net_start_game(roster_data: Dictionary, order_data: Array) -> void:
	roster = roster_data.duplicate(true)
	order = order_data.duplicate()
	my_id = multiplayer.get_unique_id()
	if not roster.has(my_id):
		return
	game_started_net = true
	roster_changed.emit()
	game_start_received.emit()


@rpc("authority", "call_remote", "reliable")
func _net_seats_update(seats_data: Dictionary) -> void:
	vehicle_seats = seats_data.duplicate(true)
	seats_changed.emit(vehicle_seats)


@rpc("any_peer", "call_remote", "reliable")
func _net_seat_request(vidx: int) -> void:
	if mode != "host":
		return
	_server_assign_seat(multiplayer.get_remote_sender_id(), vidx)


@rpc("any_peer", "call_remote", "reliable")
func _net_seat_release(vidx: int) -> void:
	if mode != "host":
		return
	_server_release_seat(multiplayer.get_remote_sender_id(), vidx)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _net_player_state(state: Dictionary) -> void:
	var pid := int(state.get("id", -1))
	if pid < 0 or pid == my_id:
		return
	player_state_received.emit(pid, state)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _net_vehicle_state(state: Dictionary) -> void:
	if int(state.get("id", -1)) == my_id:
		return
	vehicle_state_received.emit(state)


@rpc("any_peer", "call_remote", "reliable")
func _net_vehicle_horn(vidx: int) -> void:
	vehicle_horn_received.emit(vidx)


@rpc("authority", "call_remote", "unreliable_ordered")
func _net_env_state(t: float, rain: bool, spd: int) -> void:
	env_state_received.emit(t, rain, spd)


@rpc("any_peer", "call_remote", "reliable")
func _net_npc_hit(idx: int, dmg: float, dir: Vector3, kind: String, from: Vector3) -> void:
	npc_hit_received.emit(idx, dmg, dir, kind, from)


@rpc("authority", "call_remote", "unreliable_ordered")
func _net_npcs_snapshot(data: Array) -> void:
	npcs_snapshot_received.emit(data)


@rpc("any_peer", "call_remote", "reliable")
func _net_door_state(idx: int, open: bool) -> void:
	door_state_received.emit(idx, open)


# ---------------- события ENet ----------------

func _on_peer_connected(id: int) -> void:
	if mode == "host":
		if not _pending.has(id):
			_pending.append(id)
		status_changed.emit(status_text())
	elif mode == "client":
		status_changed.emit(status_text())


func _on_peer_disconnected(id: int) -> void:
	if mode == "offline":
		return
	if mode == "host":
		_pending.erase(id)
		if roster.has(id):
			order.erase(id)
			roster.erase(id)
			if game_started_net:
				_release_all_seats(id)
			_net_roster.rpc(roster, order)
			roster_changed.emit()
			peer_removed.emit(id)
		status_changed.emit(status_text())
	# клиент: отключение хоста обрабатывается в _on_server_disconnected


func _on_connected_to_server() -> void:
	if mode != "client":
		return
	connected_ok = true
	my_id = multiplayer.get_unique_id()
	_net_hello.rpc_id(1, local_hero, _local_nickname(local_hero))
	status_changed.emit(status_text())
	connection_changed.emit()


func _on_connection_failed() -> void:
	if mode != "client":
		return
	game_started_net = false
	connected_ok = false
	var mp := multiplayer
	var p: MultiplayerPeer = mp.multiplayer_peer
	if p != null:
		p.close()
	mp.multiplayer_peer = OfflineMultiplayerPeer.new()
	var ip := server_ip
	_reset_state()
	last_status = "Не удалось подключиться к %s:%d — проверьте Radmin VPN и IP хоста" % [ip, PORT]
	status_changed.emit(last_status)
	roster_changed.emit()
	connection_changed.emit()
	connection_failed_signal.emit()


func _on_server_disconnected() -> void:
	if mode != "client":
		return
	var mp := multiplayer
	var p: MultiplayerPeer = mp.multiplayer_peer
	if p != null:
		p.close()
	mp.multiplayer_peer = OfflineMultiplayerPeer.new()
	_reset_state()
	last_status = "Хост закрыл игру — вы в одиночном режиме"
	status_changed.emit(last_status)
	roster_changed.emit()
	connection_changed.emit()
	disconnected_from_server.emit()
