extends SceneTree
## Full real-button UI playthrough for NEON BREACH:
## title, how-to, settings, operator locks, deck overlay, 12-combat run with
## card/relic rewards, both safehouse choices, victory, daily, defeat, unlocks, reset.

const SAVE_TEST := "/tmp/neon_breach_test_play.json"

var main: Control
var passed := 0
var failed := 0
var _checked_safehouses: Array = []


func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: " + msg)


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _find_button(node: Node, text_part: String) -> Button:
	for c in node.get_children():
		if c is Button and str((c as Button).text).to_upper().find(text_part.to_upper()) >= 0:
			return c
		var r = _find_button(c, text_part)
		if r != null:
			return r
	return null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if FileAccess.file_exists(SAVE_TEST):
		DirAccess.remove_absolute(SAVE_TEST)
	var scene: PackedScene = load("res://scenes/NeonBreach.tscn")
	main = scene.instantiate()
	main.save_path_override = SAVE_TEST
	root.add_child(main)
	await _frames(4)
	main.set_forced_date("2026-12-23")

	# ── Title + How to play + Settings + back buttons ───────────────────────
	_check(main.screen == "title", "boots to title")
	_check(main._buttons.has("breach_in") and main._buttons.has("daily") and main._buttons.has("howto") and main._buttons.has("settings"), "title buttons exist")
	_check(main.state.runs_completed == 0 and main.state.unlocked == ["vex"], "fresh meta state")
	main._buttons["howto"].pressed.emit()
	await _frames(2)
	_check(main.screen == "howto", "how-to button opens howto")
	var how_back = _find_button(main, "BACK")
	_check(how_back != null, "howto has back button")
	how_back.pressed.emit()
	await _frames(2)
	_check(main.screen == "title", "howto back returns to title")

	main._buttons["settings"].pressed.emit()
	await _frames(2)
	_check(main.screen == "settings", "settings opens")
	for key in ["sound_on", "reduce_motion", "high_contrast", "larger_text"]:
		_check(main._buttons.has("toggle_" + key), "toggle exists: " + key)
	main._buttons["toggle_reduce_motion"].pressed.emit()
	await _frames(2)
	_check(main.state.reduce_motion == true, "reduce motion toggle on")
	main._buttons["toggle_high_contrast"].pressed.emit()
	await _frames(2)
	_check(main.state.high_contrast == true and main._backdrop.high_contrast == true, "high contrast toggle on")
	main._buttons["toggle_larger_text"].pressed.emit()
	await _frames(2)
	_check(main.state.larger_text == true, "larger text toggle on")
	main._buttons["toggle_sound_on"].pressed.emit()
	await _frames(2)
	_check(main.state.sound_on == false and main._audio.enabled == false, "sound toggle off")
	# Toggle everything back.
	main._buttons["toggle_reduce_motion"].pressed.emit()
	await _frames(1)
	main._buttons["toggle_high_contrast"].pressed.emit()
	await _frames(1)
	main._buttons["toggle_larger_text"].pressed.emit()
	await _frames(1)
	main._buttons["toggle_sound_on"].pressed.emit()
	await _frames(2)
	_check(main.state.reduce_motion == false and main.state.high_contrast == false and main.state.larger_text == false and main.state.sound_on == true, "settings toggles restored")
	var set_back = _find_button(main, "BACK")
	set_back.pressed.emit()
	await _frames(2)
	_check(main.screen == "title", "settings back returns to title")

	# ── Operator select: locked states, threat locked, jack-in ──────────────
	main._buttons["breach_in"].pressed.emit()
	await _frames(2)
	_check(main.screen == "operator_select", "breach in opens operator select")
	_check(main._operator_buttons.size() == 3, "three operators listed")
	_check(main._selected_operator == "vex", "vex preselected")
	main._operator_buttons["mira"].pressed.emit()
	await _frames(2)
	_check(main._selected_operator == "vex", "locked Mira cannot be selected")
	main._operator_buttons["hex"].pressed.emit()
	await _frames(2)
	_check(main._selected_operator == "vex", "locked Hex cannot be selected")
	main._buttons["threat_plus"].pressed.emit()
	await _frames(2)
	_check(main._selected_threat == 0, "threat locked before win")
	main._buttons["jack_in"].pressed.emit()
	await _frames(3)
	_check(main.screen == "map" and main.run != null, "jack in starts run and opens map")
	_check(main.run.seed_text.begins_with("RUN-"), "normal run seeded")
	main._show_title()
	await _frames(2)

	# ── Deterministic full 12-combat run ────────────────────────────────────
	main._start_new_run("vex", "UITEST-FULL-RUN", false, 0)
	await _frames(3)
	_check(main.screen == "map", "fixed run opens map")
	_check(main.run.act == 0 and main.run.node == 0, "starts act 1 node 1")
	_check(main._buttons.has("engage"), "engage button present")

	# Deck overlay from map.
	main._buttons["hud_deck"].pressed.emit()
	await _frames(2)
	_check(main._overlay != null and is_instance_valid(main._overlay), "deck overlay opens")
	var deck_close = main._overlay.find_child("DeckCloseButton", true, false)
	_check(deck_close != null, "deck close button")
	deck_close.pressed.emit()
	await _frames(2)
	_check(main._overlay == null, "deck overlay closes")

	var safety := 0
	while main.screen != "victory" and safety < 140:
		safety += 1
		if main.screen == "map":
			var map_deck = main._buttons.get("hud_deck", null)
			if map_deck != null and safety == 2:
				map_deck.pressed.emit()
				await _frames(2)
				var dcb = main._overlay.find_child("DeckCloseButton", true, false)
				if dcb != null:
					dcb.pressed.emit()
				await _frames(2)
			main._buttons["engage"].pressed.emit()
			await _frames(3)
			_check(main.screen == "combat", "engage enters combat #%d" % (main.run.combats_won + 1))
			# Test-only safety buff so the UI driver can reach all 12 nodes.
			if main.eng != null and int(main.eng.player["power_amp"]) == 0:
				main.eng.player["max_hp"] = 500
				main.eng.player["hp"] = 500
				main.eng.player["power_amp"] = 30
				main.eng.player["max_energy"] = 12
				main.eng.player["energy"] = 12
				main.eng.player["block"] = 40
				main._update_combat_view(true)
			await _drive_combat()
		elif main.screen == "reward":
			_check(main._reward_buttons.size() == 3, "reward screen offers 3 cards")
			var deck_before: int = main.run.deck.size()
			main._reward_buttons[0].pressed.emit()
			await _frames(3)
			_check(main.run.deck.size() == deck_before + 1, "reward button adds card")
		elif main.screen == "relic":
			_check(main._reward_buttons.size() == 2, "relic screen offers 2 modules")
			var rel_before: int = main.run.relics.size()
			main._reward_buttons[0].pressed.emit()
			await _frames(3)
			_check(main.run.relics.size() == rel_before + 1, "relic button equips module")
		elif main.screen == "safehouse":
			await _drive_safehouse()
		else:
			await _frames(2)

	_check(main.screen == "victory", "full run reaches victory screen (safety=%d)" % safety)
	_check(main.run.combats_won == 12, "12 combats cleared via UI")
	_check(main.run.act == 2 and main.run.status == "victory", "final act and status victory")
	_check(main.state.wins == 1 and main.state.runs_completed == 1, "meta records one win")
	_check(main.state.is_operator_unlocked("mira") and main.state.is_operator_unlocked("hex"), "victory unlocks Mira and Hex")
	_check(main.state.best_score == main.run.final_score(true), "best score recorded")
	_check(main.state.threat_max() == 1, "threat 1 unlocked after win")
	_check(_checked_safehouses.size() == 2, "both safehouses visited via UI")
	_check(main.run.relics.size() >= 2, "elite/boss relics collected")
	_check(main.run.upgraded_count() >= 1, "safehouse upgrade applied")

	# Victory -> run again -> unlocked operators selectable + threat selectable.
	var again = main.find_child("VictoryAgainButton", true, false)
	_check(again != null, "victory has run again button")
	if again != null:
		again.pressed.emit()
	await _frames(3)
	_check(main.screen == "operator_select", "victory run again opens operator select")
	main._operator_buttons["mira"].pressed.emit()
	await _frames(2)
	_check(main._selected_operator == "mira", "unlocked Mira selectable")
	main._operator_buttons["hex"].pressed.emit()
	await _frames(2)
	_check(main._selected_operator == "hex", "unlocked Hex selectable")
	main._buttons["threat_plus"].pressed.emit()
	await _frames(2)
	_check(main._selected_threat == 1, "threat level selectable after win")
	# Back to title.
	var back_btn = _find_button(main, "BACK")
	back_btn.pressed.emit()
	await _frames(2)

	# ── Daily Breach: fixed Vex, daily seed, abandon confirm ────────────────
	main._buttons["daily"].pressed.emit()
	await _frames(3)
	_check(main.screen == "map" and main.run.daily, "daily button starts daily run")
	_check(main.run.operator_id == "vex" and main.run.seed_text == "DAILY-2026-12-23", "daily uses date seed and Vex")
	_check(main.run.threat == 0, "daily threat 0")
	main._buttons["hud_exit"].pressed.emit()
	await _frames(2)
	_check(main._overlay != null, "abandon confirm opens")
	var abandon_btn = _find_button(main._overlay, "ABANDON")
	_check(abandon_btn != null, "abandon confirm button exists")
	if abandon_btn != null:
		abandon_btn.pressed.emit()
	await _frames(3)
	_check(main.screen == "title", "abandon returns to title")
	_check(main.state.daily_streak == 1 and main.state.daily_last == "2026-12-23", "daily run recorded for the date")

	# ── Defeat path with real buttons ──────────────────────────────────────
	main._start_new_run("mira", "UITEST-DEFEAT", false, 0)
	await _frames(3)
	main._buttons["engage"].pressed.emit()
	await _frames(3)
	_check(main.screen == "combat", "defeat test enters combat")
	main.eng.player["hp"] = 1
	main.eng.player["block"] = 0
	main.eng.player["max_energy"] = 0
	main.eng.player["energy"] = 0
	main.eng.hand.clear()
	main._update_combat_view(true)
	main._end_turn_btn.pressed.emit()
	await _frames(3)
	_check(main._overlay != null, "lethal enemy turn shows defeat overlay")
	var reboot_btn = main._overlay.find_child("CombatConfirmButton", true, false)
	_check(reboot_btn != null, "defeat overlay confirm exists")
	if reboot_btn != null:
		reboot_btn.pressed.emit()
	await _frames(3)
	_check(main.screen == "defeat", "defeat overlay leads to defeat screen")
	_check(main.state.runs_completed == 3, "defeat run recorded")
	var reenter = main.find_child("DefeatAgainButton", true, false)
	_check(reenter != null, "defeat has re-enter button")
	if reenter != null:
		reenter.pressed.emit()
	await _frames(2)
	_check(main.screen == "operator_select", "re-enter opens operator select")
	main._selected_operator = "vex"
	main._show_title()
	await _frames(2)

	# ── Reset progress through settings confirmation overlay ───────────────
	main._buttons["settings"].pressed.emit()
	await _frames(2)
	var reset_b = main.find_child("ResetProgressButton", true, false)
	_check(reset_b != null, "reset progress button exists")
	if reset_b != null:
		reset_b.pressed.emit()
	await _frames(2)
	var erase = main.find_child("ResetConfirmButton", true, false)
	_check(erase != null, "reset confirm exists")
	if erase != null:
		erase.pressed.emit()
	await _frames(3)
	_check(main.screen == "settings", "reset returns to settings")
	_check(main.state.wins == 0 and main.state.runs_completed == 0 and main.state.unlocked == ["vex"], "reset wipes meta")
	_check(main.state.daily_streak == 0 and main.state.best_score == 0, "reset wipes daily and score")
	_check(main.state.sound_on and not main.state.reduce_motion, "reset restores default settings")

	print("PLAYTHROUGH TESTS: %d passed, %d failed" % [passed, failed])
	DirAccess.remove_absolute(SAVE_TEST)
	main.queue_free()
	await _frames(2)
	quit(0 if failed == 0 else 1)


func _drive_combat() -> void:
	var guard := 0
	while main.screen == "combat" and guard < 260:
		guard += 1
		if main._overlay != null and is_instance_valid(main._overlay):
			var cb = main._overlay.find_child("CombatConfirmButton", true, false)
			if cb != null:
				# Keep post-combat HP within the real run's max before collecting.
				if main.eng != null:
					main.eng.player["hp"] = mini(int(main.eng.player["hp"]), main.run.max_hp)
				cb.pressed.emit()
				await _frames(3)
				continue
		if main.eng == null or str(main.eng.phase) != "player":
			await _frames(2)
			continue
		var played := false
		for i in range(main._card_buttons.size()):
			var btn = main._card_buttons[i]
			if btn.playable and not btn.disabled:
				btn.pressed.emit()
				await _frames(2)
				played = true
				break
		if played:
			continue
		if main._end_turn_btn != null and is_instance_valid(main._end_turn_btn) and not main._end_turn_btn.disabled:
			main._end_turn_btn.pressed.emit()
			await _frames(2)
		else:
			await _frames(2)
	_check(guard < 260, "combat UI driver terminates")


func _drive_safehouse() -> void:
	await _frames(2)
	_check(main.screen == "safehouse", "safehouse screen active")
	_check(main._buttons.has("safehouse_repair") and main._buttons.has("safehouse_salvage") and main._buttons.has("safehouse_upgrade"), "safehouse offers three options")
	if _checked_safehouses.is_empty():
		# First safehouse: exercise the upgrade-card flow with real card buttons.
		_checked_safehouses.append("upgrade")
		var up_before: int = main.run.upgraded_count()
		main._buttons["safehouse_upgrade"].pressed.emit()
		await _frames(3)
		_check(main.screen == "safehouse_upgrade", "upgrade option opens card picker")
		_check(main._card_buttons.size() == main.run.deck.size(), "card picker lists every deck card")
		var target := -1
		for i in range(main.run.deck.size()):
			if not bool(main.run.deck[i].get("upgraded", false)):
				target = i
				break
		_check(target >= 0, "an upgradable card exists")
		if target >= 0:
			main._card_buttons[target].pressed.emit()
		await _frames(3)
		_check(main.run.upgraded_count() == up_before + 1, "card picker upgrades selected card")
		_check(main.screen == "map" and main.run.act == 1, "upgrade advances to Act II")
	else:
		# Second safehouse: salvage credits.
		_checked_safehouses.append("salvage")
		var credits_before: int = main.run.credits
		main._buttons["safehouse_salvage"].pressed.emit()
		await _frames(3)
		_check(main.run.credits == credits_before + 35, "salvage adds 35 credits")
		_check(main.screen == "map" and main.run.act == 2, "salvage advances to Act III")