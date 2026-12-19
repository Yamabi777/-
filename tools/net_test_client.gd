extends SceneTree
## Сетевой тест (сторона клиента): подключение к хосту по 127.0.0.1, бег хоста, посадка пассажиром и поездка.
## Запуск: --headless --path . --script res://tools/net_test_client.gd

var _fails: int = 0


func _check(title: String, ok: bool, info: String = "") -> void:
	print(("CLIENT OK " if ok else "CLIENT FAIL ") + title + (" " + info if info != "" else ""))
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
	print("NET CLIENT start")
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	main._on_net_join_requested("127.0.0.1", "dima")
	var conn := await _wait_until(func(): return main.net.connected_ok, 10.0)
	_check("connected to host", conn, "mode=" + str(main.net.mode) + " my_id=" + str(main.net.my_id))
	var roster_ok := await _wait_until(func(): return main.net.roster.size() >= 2, 10.0)
	_check("roster received", roster_ok, "roster=" + str(main.net.roster.keys()))
	var got_start := await _wait_until(func(): return main.starting or main.game_started, 25.0)
	_check("start received from host", got_start, "mode=" + str(main.net.mode))
	var started := await _wait_until(func(): return main.game_started, 170.0)
	_check("world started", started, "hero=" + str(main.selected_hero))
	if not started:
		quit(1)
		return
	_check("client hero applied", main.selected_hero == "dima", "hero=" + str(main.selected_hero))
	var host_id := 1
	var host_rp: RemotePlayer = null
	var rp_ok := await _wait_until(func(): return main.remote_players.has(host_id) and main.remote_players[host_id] != null and (main.remote_players[host_id] as RemotePlayer)._inited, 15.0)
	_check("host avatar synced", rp_ok, "remote_players=" + str(main.remote_players.size()))
	if main.remote_players.has(host_id):
		host_rp = main.remote_players[host_id]

	# --- бег хоста: ждём перемещения удалённого аватара и анимации walk/run ---
	await _sleep(0.7)
	var p0: Vector3 = host_rp.global_position if host_rp != null else Vector3.ZERO
	var moved := 0.0
	var saw_walk := false
	var saw_run := false
	var saw_state := ""
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3000:
		await process_frame
		if host_rp != null and host_rp.rig != null:
			moved = maxf(moved, Vector2(host_rp.global_position.x - p0.x, host_rp.global_position.z - p0.z).length())
			var st := host_rp.rig.state
			if st == "walk":
				saw_walk = true
				saw_state = st
			elif st == "run":
				saw_run = true
				saw_state = st
	_check("remote host ran", moved > 3.0, "moved=" + str(snappedf(moved, 0.1)) + " m saw=" + saw_state + " walk=" + str(saw_walk) + " run=" + str(saw_run))
	_check("remote run animation synced", saw_walk or saw_run)
	await _sleep(2.8)

	# --- ждём, пока хост сядет за руль, и садимся пассажиром ---
	var v: Vehicle = null
	var t_v := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_v < 30000 and v == null:
		for av in main.accessible_vehicles:
			if av is Vehicle and int((av as Vehicle).seats[0]) == host_id:
				v = av as Vehicle
				break
		if v == null:
			await process_frame
	_check("host driver seat visible on client", v != null, "vehicle=" + (v.title if v != null else "none"))
	if v == null:
		quit(1)
		return
	_check("vehicle frozen on client (remote driven)", v.freeze and int(v.seats[0]) == host_id, "freeze=" + str(v.freeze) + " seats=" + str(v.seats))
	main.net.request_vehicle_enter(v.net_id)
	var seat_ok := await _wait_until(func(): return int(v.seats[1]) == main.net.my_id, 5.0)
	_check("client got passenger seat 2", seat_ok, "seats=" + str(v.seats))
	var riding := await _wait_until(func(): return main.player.riding_vehicle == v, 5.0)
	_check("client passenger mode", riding and main.player.ride_seat == 1 and not main.player.active and v.cam.current, "ride_seat=" + str(main.player.ride_seat) + " cam=" + str(v.cam.current) + " frozen=" + str(v.freeze))
	# поездка: машина хоста движется, клиентская копия повторяет движение, камера пассажира активна
	var c0: Vector3 = v.global_position
	var moved_car := 0.0
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000:
		await process_frame
		moved_car = maxf(moved_car, Vector2(v.global_position.x - c0.x, v.global_position.z - c0.z).length())
		if moved_car > 3.0:
			break
	_check("synced car moved with passenger", moved_car > 3.0, "moved=" + str(snappedf(moved_car, 0.1)) + " m seats=" + str(v.seats))
	_check("passenger camera on car", v.cam.current and main.player.riding_vehicle == v)
	_check("remote host avatar in car", main.remote_players.has(host_id) and (main.remote_players[host_id] as RemotePlayer).is_in_vehicle())
	await _sleep(0.6)
	# выходим из машины
	main.net.request_vehicle_exit(v.net_id)
	var exited := await _wait_until(func(): return int(v.seats[1]) == -1 and main.player.riding_vehicle == null, 5.0)
	_check("client left passenger seat", exited and main.player.active and main.player.camera.current, "seats=" + str(v.seats) + " active=" + str(main.player.active) + " pos=" + str(main.player.global_position))
	# --- окружение, двери и NPC-удары (от хоста) ---
	var env_ok := await _wait_until(func(): return main.env.raining and absf(main.env.time_of_day - 20.0) < 0.25 and main.env.speed_idx == 1, 8.0)
	_check("env synced (rain/time/speed)", env_ok, "rain=" + str(main.env.raining) + " t=" + str(snappedf(main.env.time_of_day, 0.01)) + " spd=" + str(main.env.speed_idx))
	var doors := get_nodes_in_group("doors")
	var door_ok := await _wait_until(func(): return doors.size() > 0 and (doors[0] as HouseDoor).is_open, 5.0)
	_check("door state synced", door_ok)
	var npc_ok := await _wait_until(func(): return main.npcs.size() > 0 and (main.npcs[0] as NpcWalker).hits_taken > 0, 5.0)
	_check("npc hit synced", npc_ok, "hits=" + str((main.npcs[0] as NpcWalker).hits_taken) if main.npcs.size() > 0 else "no npc")
	if main.npcs.size() > 1:
		main.net.send_npc_hit(1, 18.0, Vector3(0, 0, -1), "punch_cross", main.npcs[1].global_position + Vector3(0, 0, 1.5))
	await _sleep(0.6)
	print("NET CLIENT done fails=", _fails)
	main.net.leave()
	await _sleep(0.4)
	quit(1 if _fails > 0 else 0)
