extends SceneTree
## Сетевой тест (сторона хоста): лобби, старт, синхронизация бега, машина на 4 места (водитель + пассажир).
## Запуск: --headless --path . --script res://tools/net_test_host.gd

var _fails: int = 0


func _check(title: String, ok: bool, info: String = "") -> void:
	print(("HOST OK " if ok else "HOST FAIL ") + title + (" " + info if info != "" else ""))
	if not ok:
		_fails += 1


func _init() -> void:
	call_deferred("_run")


func _wait_until(cond: Callable, timeout: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(timeout * 1000.0):
		if bool(cond.call()):
			return true
		await process_frame
	return bool(cond.call())


func _sleep(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await physics_frame


func _run() -> void:
	print("NET HOST start")
	# проверка выбора мест (4 места: 0 водитель, 1–3 пассажиры)
	_check("seat pick empty", NetManager.pick_seat([-1, -1, -1, -1]) == 0)
	_check("seat pick 2nd", NetManager.pick_seat([1, -1, -1, -1]) == 1)
	_check("seat pick 3rd", NetManager.pick_seat([1, 2, -1, -1]) == 2)
	_check("seat pick 4th", NetManager.pick_seat([1, 2, 3, -1]) == 3)
	_check("seat pick full", NetManager.pick_seat([1, 2, 3, 4]) == -1)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	await create_timer(0.5).timeout
	main._on_net_host_requested("igor")
	_check("host mode", main.net.mode == "host", "status=" + main.net.status_text())
	var got_client := await _wait_until(func(): return main.net.roster.size() >= 2, 20.0)
	_check("client joined roster", got_client, "roster=" + str(main.net.roster.size()) + " ids=" + str(main.net.roster.keys()))
	main._on_start_requested("igor")
	var started := await _wait_until(func(): return main.game_started, 170.0)
	_check("world started", started, "starting=" + str(main.starting))
	if not started:
		quit(1)
		return
	var client_id := -1
	for pid in main.net.roster.keys():
		if int(pid) != main.net.my_id:
			client_id = int(pid)
	_check("has remote peer id", client_id > 0)
	var rp: RemotePlayer = null
	var got_rp := await _wait_until(func(): return main.remote_players.has(client_id) and main.remote_players[client_id] != null and (main.remote_players[client_id] as RemotePlayer)._inited, 40.0)
	_check("client avatar synced", got_rp, "remote_players=" + str(main.remote_players.size()))
	if main.remote_players.has(client_id):
		rp = main.remote_players[client_id]

	# --- бег: хост бежит, клиент видит перемещение и анимацию ---
	var p0: Vector3 = main.player.global_position
	Input.action_press("run")
	Input.action_press("move_forward")
	await _sleep(1.8)
	Input.action_release("move_forward")
	Input.action_release("run")
	await _sleep(0.3)
	var moved := Vector2(main.player.global_position.x - p0.x, main.player.global_position.z - p0.z).length()
	_check("host ran on foot", moved > 4.0, "moved=" + str(snappedf(moved, 0.1)) + " m")
	await _sleep(2.2)

	# --- машина: хост занимает место водителя ---
	var v: Vehicle = null
	for av in main.accessible_vehicles:
		if av is Vehicle and (av as Vehicle).has_free_seat():
			v = av
			break
	_check("found accessible vehicle", v != null)
	if v == null:
		quit(1)
		return
	main.player.global_position = v.global_position + Vector3(-2.2, 0.4, 0.0)
	main.player.velocity = Vector3.ZERO
	await _sleep(0.3)
	main.net.request_vehicle_enter(v.net_id)
	var seated := await _wait_until(func(): return int(v.seats[0]) == main.net.my_id, 5.0)
	_check("host in driver seat", seated and v.driver == main.player and main.active_vehicle == v, "seats=" + str(v.seats) + " driver=" + str(v.driver == main.player))
	# ждём, пока клиент сядет пассажиром
	var boarded := await _wait_until(func(): return int(v.seats[1]) != -1, 30.0)
	_check("passenger boarded", boarded, "seats=" + str(v.seats))

	# --- везём пассажира: машина едет, клиент должен двигаться вместе с ней ---
	var c0: Vector3 = v.global_position
	Input.action_press("move_forward")
	await _sleep(2.2)
	Input.action_release("move_forward")
	await _sleep(0.4)
	var cmoved := Vector2(v.global_position.x - c0.x, v.global_position.z - c0.z).length()
	_check("host drove with passenger", cmoved > 3.0, "moved=" + str(snappedf(cmoved, 0.1)) + " m speed=" + str(snappedf(v.get_speed_kmh(), 0.1)))
	# ждём выхода пассажира
	var left := await _wait_until(func(): return int(v.seats[1]) == -1, 15.0)
	_check("passenger left seat", left, "seats=" + str(v.seats))
	await _sleep(1.5)
	# выходим из машины (водитель)
	main.net.request_vehicle_exit(v.net_id)
	var out_ok := await _wait_until(func(): return int(v.seats[0]) == -1 and main.active_vehicle == null, 5.0)
	_check("host left driver seat", out_ok, "seats=" + str(v.seats) + " active=" + str(main.player.active))
	# --- синхронизация окружения, дверей и ударов по NPC ---
	await _sleep(0.3)
	main.env.set_time(20.0)
	main.env.toggle_rain()
	main.env.cycle_speed()
	var doors := get_nodes_in_group("doors")
	if doors.size() > 0:
		var d = doors[0]
		d.toggle()
		main.net.send_door_state(0, d.is_open)
		_check("host opened door", d.is_open)
	if main.npcs.size() > 0:
		var npc0 = main.npcs[0]
		main.net.send_npc_hit(0, 14.0, Vector3(0, 0, -1), "punch_jab", npc0.global_position + Vector3(0, 0, 1.5))
	await _sleep(3.5)
	if main.npcs.size() > 1:
		var n1 = main.npcs[1]
		_check("received client npc hit", n1.hits_taken > 0 or n1.hp < 100.0, "hits=" + str(n1.hits_taken) + " hp=" + str(n1.hp))
	print("NET HOST done fails=", _fails)
	quit(1 if _fails > 0 else 0)
