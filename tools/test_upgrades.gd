extends SceneTree
## Автотест улучшений: GameSettings, 8+1 танцев, DanceBeat, UiDanceMenu, UiSettingsPanel,
## CharacterRig/CharacterMeshBuilder (все 7 героев), NetManager и оптимизации.

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var errors := 0

	# 1. GameSettings & Audio buses
	GameSettings.ensure_loaded()
	GameSettings.apply_preset("high")
	GameSettings.apply_audio()
	for bus_name in ["Master", "SFX", "Ambience", "Music"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			push_error("FAIL: Missing audio bus: " + bus_name)
			errors += 1
	print("OK: GameSettings & audio buses (Master/SFX/Ambience/Music)")

	# 2. All 7 heroes + all 9 dances
	var heroes := ["igor", "eldar", "pgf", "dima", "spartak", "narych", "nikita"]
	var dances := EmoteOverlay.DANCE_ORDER.duplicate()
	dances.append("dance")
	for hid in heroes:
		var d: CharacterData = load("res://resources/characters/%s.tres" % hid)
		if d == null:
			push_error("FAIL: Missing hero resource: " + hid)
			errors += 1
			continue
		var rig := CharacterRig.new()
		root.add_child(rig)
		rig.setup(d, true)
		if not rig.is_ready_rig:
			push_error("FAIL: Rig not ready for " + hid)
			errors += 1
		if hid == "igor":
			for did in dances:
				var ok := rig.play_emotion(String(did))
				if not ok:
					push_error("FAIL: play_emotion failed for dance: " + String(did))
					errors += 1
				if rig.emote_overlay != null and EmoteOverlay.is_overlay_dance(String(did)):
					rig.emote_overlay._process(0.15)
				rig.cancel_emotion()
		rig.queue_free()
	print("OK: All 7 heroes built & all %d dances played cleanly" % dances.size())

	# 3. UiDanceMenu & UiSettingsPanel
	var dm := UiDanceMenu.new()
	root.add_child(dm)
	dm.open_menu()
	if not dm.is_open:
		push_error("FAIL: UiDanceMenu failed to open")
		errors += 1
	dm.close_menu(true)
	dm.queue_free()

	var sp := UiSettingsPanel.new()
	root.add_child(sp)
	sp.open_panel()
	if not sp.is_open:
		push_error("FAIL: UiSettingsPanel failed to open")
		errors += 1
	sp.close_panel()
	sp.queue_free()
	print("OK: UiDanceMenu & UiSettingsPanel open/close cleanly")

	# 4. DanceBeat
	var db := DanceBeat.new()
	root.add_child(db)
	db.start_beat("dance_lezginka")
	db.stop_beat()
	db.queue_free()
	print("OK: DanceBeat start/stop cleanly")

	# 5. NetManager API
	var nm := NetManager.new()
	root.add_child(nm)
	var ip := nm.get_primary_ip()
	if ip == "":
		push_error("FAIL: NetManager.get_primary_ip() returned empty")
		errors += 1
	print("OK: NetManager primary IP = %s, nickname = %s" % [ip, nm._local_nickname("igor")])
	nm.queue_free()

	await process_frame
	if errors == 0:
		print("=== ALL UPGRADE TESTS PASSED (0 errors) ===")
		quit(0)
	else:
		print("=== UPGRADE TESTS FAILED (%d errors) ===" % errors)
		quit(1)
