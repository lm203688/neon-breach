extends SceneTree
## Deterministic screenshot driver for NEON BREACH.
## Set NEON_SHOT_DIR and run under xvfb at 360x640, 1320x2868 or 2064x2752.

const Data = preload("res://scripts/data.gd")
const RunState = preload("res://scripts/run_state.gd")

var main: Control
var out_dir := ""
var shot_count := 0
var save_path := "/tmp/neon_breach_capture_save.json"
var _uid := 900


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame


func _shot(filename: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_texture().get_image()
	var path: String = out_dir.path_join(filename)
	var err: int = img.save_png(path)
	if err != OK:
		push_error("failed to save " + path)
	else:
		shot_count += 1
		print("shot ", filename, " ", img.get_width(), "x", img.get_height())


func _rich_deck(run) -> void:
	var extras: Array = [
		["breach", false], ["chain_blade", true], ["ghost_strike", false],
		["razor", false], ["double_tap", false], ["execution", true],
		["flow", false], ["relay", true], ["capacitor", true],
		["zero_trust", false], ["ghost_wall", false], ["cold_storage", true],
		["short_circuit", false], ["sync_spike", true], ["omega_burst", false],
		["red_room", false], ["zero_latency", true], ["infinite_loop", false],
		["combust", true], ["anchor_missing_guard", false],
	]
	for e in extras:
		if not Data.CARDS.has(str(e[0])):
			continue
		run.deck.append({"uid": _uid, "id": str(e[0]), "upgraded": bool(e[1])})
		_uid += 1


func _make_run(op: String, seed_str: String, act: int, node: int, hp: int, credits: int, relics: Array, daily: bool = false, threat: int = 0, rich: bool = true, status: String = "map"):
	var r = RunState.new()
	r.start(op, seed_str, daily, threat)
	r.act = act
	r.node = node
	r.hp = hp
	r.credits = credits
	r.relics = relics.duplicate()
	r.status = status
	if rich:
		_rich_deck(r)
	return r


func _set_hand(main_ref, ids: Array, upgraded_flags: Array = []) -> void:
	var hand: Array = []
	for i in range(ids.size()):
		var up: bool = bool(upgraded_flags[i]) if i < upgraded_flags.size() else false
		hand.append(Data.card(str(ids[i]), up))
	main_ref.eng.hand = hand
	main_ref._update_combat_view(true)


func _run() -> void:
	out_dir = OS.get_environment("NEON_SHOT_DIR")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)

	var scene: PackedScene = load("res://scenes/NeonBreach.tscn")
	main = scene.instantiate()
	main.save_path_override = save_path
	root.add_child(main)
	await _frames(4)
	main.set_forced_date("2026-12-23")

	# Rich meta fixture so the title and operator select feel alive.
	main.state.runs_completed = 6
	main.state.wins = 2
	main.state.best_score = 2140
	main.state.best_act = 2
	main.state.best_threat = 1
	main.state.unlocked = ["vex", "mira", "hex"]
	main.state.daily_best_score = 1880
	main.state.daily_best_date = "2026-12-22"
	main.state.daily_streak = 4

	# 01 — title
	main._show_title()
	await _shot("01_title.png")

	# 02 — operator select (Mira selected, Threat 1)
	main._selected_operator = "mira"
	main._selected_threat = 1
	main._show_operator_select()
	await _shot("02_operator_select.png")

	# 03 — route map, Act I node 3 (elite) with modules
	var r_map = _make_run("vex", "CAPTURE-MAP", 0, 2, 54, 131, ["surge_cell", "red_lens", "vital_core"], false, 1, true)
	main.run = r_map
	main.eng = null
	main._show_map()
	await _shot("03_map.png")

	# 04 — combat start, Act I, 6-card opening hand
	var r_c1 = _make_run("vex", "CAPTURE-COMBAT-1", 0, 0, 66, 0, ["surge_cell"], false, 0, false)
	main.run = r_c1
	main._begin_combat()
	main.eng.player["energy"] = 4
	main.eng.player["max_energy"] = 4
	_set_hand(main, ["spike", "spike", "guardian", "guardian", "veil", "overclock"])
	await _shot("04_combat_start.png")

	# 05 — mid-combat colour chain (Link x1.50, enemy debuffed)
	var r_c2 = _make_run("vex", "CAPTURE-COMBAT-2", 0, 1, 52, 28, ["surge_cell", "red_lens"], false, 0, true)
	main.run = r_c2
	main._begin_combat()
	main.eng.enemy["hp"] = 21
	main.eng.enemy["block"] = 4
	main.eng.enemy["vuln"] = 2
	main.eng.enemy["weak"] = 2
	main.eng.enemy["burn_dmg"] = 5
	main.eng.enemy["burn_turns"] = 3
	main.eng.enemy["move_index"] = 2
	main.eng.player["hp"] = 52
	main.eng.player["block"] = 12
	main.eng.player["energy"] = 1
	main.eng.player["max_energy"] = 4
	main.eng.player["link_color"] = "R"
	main.eng.player["link_count"] = 3
	main.eng.player["power_amp"] = 2
	main.eng.player["power_block"] = 3
	main.eng.events = ["Breach applies Vulnerable.", "Chain Blade hits for 16.", "Razor grants 10 Block."]
	_set_hand(main, ["ghost_strike", "spike", "guardian", "overclock"], [false, true, false, true])
	await _shot("05_combat_link.png")

	# 06 — Act I boss WARDEN // LATCH, max link x2.00
	var r_b1 = _make_run("vex", "CAPTURE-BOSS-1", 0, 3, 41, 182, ["surge_cell", "red_lens", "battery_core", "echo_shard"], false, 1, true)
	main.run = r_b1
	main._begin_combat()
	main.eng.enemy["hp"] = 47
	main.eng.enemy["block"] = 12
	main.eng.enemy["vuln"] = 1
	main.eng.enemy["burn_dmg"] = 6
	main.eng.enemy["burn_turns"] = 2
	main.eng.enemy["str"] = 2
	main.eng.enemy["move_index"] = 2
	main.eng.player["hp"] = 41
	main.eng.player["block"] = 18
	main.eng.player["energy"] = 2
	main.eng.player["max_energy"] = 4
	main.eng.player["link_color"] = "R"
	main.eng.player["link_count"] = 4
	main.eng.player["power_amp"] = 3
	main.eng.player["power_block"] = 3
	main.eng.player["power_link_bonus"] = 1
	main.eng.events = ["Warden uses Gate Slam.", "Your chain is at MAXIMUM SYNC.", "Ghost Strike hits for 46."]
	_set_hand(main, ["core_overload", "ghost_strike", "execution", "spike", "blood_code"], [true, true, true, true, false])
	await _shot("06_combat_boss.png")

	# 07 — Act III final boss ARCHON // NULL
	var r_b3 = _make_run("mira", "CAPTURE-BOSS-3", 2, 3, 37, 520, ["surge_cell", "red_lens", "battery_core", "echo_shard", "vital_core"], false, 2, true)
	main.run = r_b3
	main._begin_combat()
	main.eng.enemy["hp"] = 96
	main.eng.enemy["block"] = 20
	main.eng.enemy["str"] = 4
	main.eng.enemy["vuln"] = 2
	main.eng.enemy["weak"] = 1
	main.eng.enemy["burn_dmg"] = 8
	main.eng.enemy["burn_turns"] = 3
	main.eng.enemy["move_index"] = 2
	main.eng.player["hp"] = 37
	main.eng.player["block"] = 22
	main.eng.player["energy"] = 1
	main.eng.player["max_energy"] = 4
	main.eng.player["link_color"] = "A"
	main.eng.player["link_count"] = 4
	main.eng.player["power_amp"] = 4
	main.eng.player["power_block"] = 4
	main.eng.player["power_energy"] = 1
	main.eng.player["power_link_bonus"] = 1
	main.eng.events = ["Archon casts Firewall.", "Overclock: gain 1 Energy.", "Omega Burst is ready."]
	_set_hand(main, ["omega_burst", "sync_spike", "chain_react", "capacitor", "relay", "feedback"], [false, true, false, true, true, false])
	await _shot("07_combat_act3.png")

	# 08 — card reward screen
	var r_rew = _make_run("vex", "CAPTURE-REWARD", 1, 2, 48, 215, ["surge_cell", "red_lens", "vital_core"], false, 1, true, "reward")
	r_rew.last_enemy = "censor"
	r_rew.pending_reward = {"credits": 56, "cards": ["ghost_strike", "zero_trust", "omega_burst"]}
	r_rew.pending_relics = ["battery_core", "echo_shard"]
	main.run = r_rew
	main.eng = null
	main._show_reward()
	await _shot("08_reward.png")

	# 09 — boss module drop
	var r_rel = _make_run("vex", "CAPTURE-RELIC", 1, 3, 48, 271, ["surge_cell", "red_lens", "vital_core"], false, 1, true, "relic")
	r_rel.last_enemy = "oracle"
	r_rel.pending_relics = ["battery_core", "echo_shard"]
	main.run = r_rel
	main._show_relic()
	await _shot("09_relic.png")

	# 10 — safehouse between Acts II and III
	var r_safe = _make_run("mira", "CAPTURE-SAFE", 1, 4, 44, 318, ["surge_cell", "red_lens", "vital_core", "battery_core"], false, 1, true, "safehouse")
	main.run = r_safe
	main._safehouse_upgrade_mode = false
	main._show_safehouse()
	await _shot("10_safehouse.png")

	# 11 — safehouse card upgrade picker
	main._safehouse_upgrade_mode = true
	main._show_safehouse_upgrade()
	await _shot("11_safehouse_upgrade.png")

	# 12 — victory
	var r_win = _make_run("mira", "CAPTURE-WIN", 2, 3, 46, 641, ["surge_cell", "red_lens", "vital_core", "battery_core", "echo_shard"], false, 1, true, "victory")
	r_win.combats_won = 12
	r_win.recorded = true
	main.run = r_win
	main._last_meta = {"newly_unlocked": [], "score": r_win.final_score(true)}
	main._show_victory()
	await _shot("12_victory.png")

	# 13 — defeat
	var r_lose = _make_run("hex", "CAPTURE-LOSE", 1, 2, 0, 147, ["surge_cell", "credit_chip"], false, 0, true, "defeat")
	r_lose.combats_won = 5
	r_lose.defeated_by = "censor"
	r_lose.recorded = true
	main.run = r_lose
	main._last_meta = {"newly_unlocked": [], "score": r_lose.final_score(false)}
	main._show_defeat()
	await _shot("13_defeat.png")

	# 14 — how to play
	main._show_howto("title")
	await _shot("14_howto.png")

	# 15 — settings
	main._show_settings()
	await _shot("15_settings.png")

	# 16 — daily breach route map
	var r_daily = _make_run("vex", "DAILY-2026-12-23", 1, 0, 61, 174, ["surge_cell", "mirror_cache"], true, 0, true, "map")
	r_daily.daily = true
	main.run = r_daily
	main._show_map()
	await _shot("16_daily_map.png")

	# 17 — deck overlay on map
	var r_deck = _make_run("mira", "CAPTURE-DECK", 1, 1, 52, 236, ["surge_cell", "red_lens", "echo_shard"], false, 1, true, "map")
	main.run = r_deck
	main._show_map()
	await _frames(2)
	main._show_deck("map")
	await _shot("17_deck_overlay.png")

	print("CAPTURE DONE: ", shot_count, " shots -> ", out_dir)
	quit(0)