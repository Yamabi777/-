extends SceneTree
## Сетевой тест (сторона хоста): позднее подключение клиента ПОСЛЕ старта мира.
## Хост стартует мир, ждёт 12 с после game_started, затем клиент подключается.
## Запуск: --headless --path . --script res://tools/net_late_host.gd
## В паре с net_late_client.gd (запускать клиент через ~55 с).

var _fails: int = 0

func _check(title: String, ok: bool, info: String = "") -> void:
	print(("LATEHOST OK " if ok else "LATEHOST FAIL ") + title + (" " + info if info != "" else ""))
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
	print("LATEHOST start")
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	main._on_net_host_requested("igor")
	_check("host mode", main.net.mode == "host")
	main._on_start_requested("igor")
	var started := await _wait_until(func(): return main.game_started, 180.0)
	_check("world started", started)
	if not started:
		quit(1)
		return
	print("LATEHOST world_ready ms=", Time.get_ticks_msec())
	# ждём клиента (должен подключиться через ~55-60 с от старта процесса)
	var got_roster := await _wait_until(func(): return main.net.roster.size() >= 2, 90.0)
	_check("late client joined roster", got_roster, "roster=" + str(main.net.roster.keys()))
	var client_id := -1
	for pid in main.net.roster.keys():
		if int(pid) != main.net.my_id:
			client_id = int(pid)
			break
	_check("late client id found", client_id > 0)
	var rp_ok := await _wait_until(func():
		return main.remote_players.has(client_id) and main.remote_players[client_id] != null and (main.remote_players[client_id] as RemotePlayer)._inited, 40.0)
	_check("late client avatar synced host", rp_ok, "remote_players=" + str(main.remote_players.keys()))
	# проверим, что клиент шлёт state: его позиция меняется или rig готов
	var saw_state := false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 6000:
		await process_frame
		if main.remote_players.has(client_id):
			var rp := main.remote_players[client_id] as RemotePlayer
			if rp != null and rp.rig != null and rp.rig.is_ready_rig and rp._inited:
				saw_state = true
				break
	_check("late client rig ready", saw_state)
	var moved := 0.0
	var p0: Vector3 = main.remote_players[client_id].global_position if main.remote_players.has(client_id) else Vector3.ZERO
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000:
		await process_frame
		if main.remote_players.has(client_id):
			var rp := main.remote_players[client_id] as RemotePlayer
			moved = maxf(moved, Vector2(rp.global_position.x - p0.x, rp.global_position.z - p0.z).length())
	print("LATEHOST done fails=", _fails)
	quit(1 if _fails > 0 else 0)