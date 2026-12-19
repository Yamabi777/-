extends SceneTree
## Сетевой тест (сторона клиента): позднее подключение к хосту, который уже в игре.
## Запуск: --headless --path . --script res://tools/net_late_client.gd (через ~55 с после хоста)

var _fails: int = 0

func _check(title: String, ok: bool, info: String = "") -> void:
	print(("LATECLIENT OK " if ok else "LATECLIENT FAIL ") + title + (" " + info if info != "" else ""))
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
	print("LATECLIENT start")
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	await create_timer(0.4).timeout
	main._on_net_join_requested("127.0.0.1", "dima")
	var conn := await _wait_until(func(): return main.net.connected_ok, 10.0)
	_check("connected late", conn, "my_id=" + str(main.net.my_id))
	var started := await _wait_until(func(): return main.game_started, 180.0)
	_check("late client world started", started, "hero=" + str(main.selected_hero))
	if not started:
		quit(1)
		return
	var host_rp: RemotePlayer = null
	var rp_ok := await _wait_until(func():
		if main.remote_players.has(1) and main.remote_players[1] != null and (main.remote_players[1] as RemotePlayer)._inited:
			host_rp = main.remote_players[1] as RemotePlayer
			return true
		return false, 20.0)
	_check("host avatar synced client", rp_ok, "remote_players=" + str(main.remote_players.keys()))
	# клиент сам шлёт state — проверим, что rig готов и шлются снимки
	await _sleep(1.0)
	_check("client rig ready", main.player != null and main.player.rig != null and main.player.rig.is_ready_rig)
	if main.net.roster.has(main.net.my_id):
		_check("client in roster", true, "hero=" + str(main.net.roster[main.net.my_id].get("hero", "?")))
	else:
		_check("client in roster", false)
	print("LATECLIENT done fails=", _fails)
	quit(1 if _fails > 0 else 0)