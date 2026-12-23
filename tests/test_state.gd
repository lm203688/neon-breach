extends SceneTree
## Run progression, determinism, persistence and meta-progression tests.

const Data = preload("res://scripts/data.gd")
const CombatEngine = preload("res://scripts/engine.gd")
const RunState = preload("res://scripts/run_state.gd")
const GameState = preload("res://scripts/game_state.gd")
const SAVE_TEST := "/tmp/neon_breach_test_state.json"

var passed := 0
var failed := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: " + msg)


func _fake_win(run, hp_left: int = 60) -> void:
	run.begin_combat()
	var e = CombatEngine.new()
	e.start_combat(run.current_enemy_id(), run.deck, run.hp, run.max_hp, run.operator_id, run.relics, run.threat, 4321)
	e.player["hp"] = hp_left
	e.phase = "won"
	run.finish_combat(e)


func _initialize() -> void:
	_test_run_start()
	_test_determinism()
	_test_full_route()
	_test_safehouse()
	_test_relic_credit_heal()
	_test_state_persistence()
	_test_daily_and_unlocks()
	print("STATE TESTS: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _test_run_start() -> void:
	for oid in Data.operators_list():
		var r = RunState.new()
		r.start(oid, "SEED-ALPHA", false, 0)
		_check(r.hp == int(Data.OPERATORS[oid]["hp"]), "start hp: " + oid)
		_check(r.max_hp == r.hp, "max hp equals hp: " + oid)
		_check(r.deck.size() == 10, "starter deck 10: " + oid)
		_check(r.status == "map" and r.act == 0 and r.node == 0, "fresh run map: " + oid)
		_check(r.encounters.size() == 3, "3 acts: " + oid)
		for a in range(3):
			var enc: Array = r.encounters[a]
			_check(enc.size() == 4, "4 encounters act %d" % a)
			_check(Data.ENEMIES[str(enc[2])]["tier"] == "elite", "node 3 elite act %d" % a)
			_check(Data.ENEMIES[str(enc[3])]["tier"] == "boss", "node 4 boss act %d" % a)
			_check(str(enc[0]) != str(enc[1]), "two normal fights differ act %d" % a)
			_check(Data.ENEMIES[str(enc[0])]["tier"] == "normal" and Data.ENEMIES[str(enc[1])]["tier"] == "normal", "nodes 1-2 normal")
		_check(r.current_enemy_id() == str(r.encounters[0][0]), "current enemy is act/node target")
		_check(r.final_score(false) > 0, "score positive")
	# Threat only applies to non-daily.
	var rd = RunState.new()
	rd.start("vex", "DAILY-X", true, 3)
	_check(rd.threat == 0 and rd.daily, "daily ignores threat")


func _test_determinism() -> void:
	var a = RunState.new()
	a.start("vex", "DETERMINISM-1", false, 0)
	var b = RunState.new()
	b.start("vex", "DETERMINISM-1", false, 0)
	_check(str(a.encounters) == str(b.encounters), "same seed -> same route")
	_fake_win(a, 50)
	_fake_win(b, 50)
	_check(str(a.pending_reward) == str(b.pending_reward), "same seed -> same first reward")
	_check((a.pending_reward["cards"] as Array).size() == 3, "three card choices")
	var cards: Array = a.pending_reward["cards"]
	_check(cards[0] != cards[1] and cards[1] != cards[2] and cards[0] != cards[2], "reward cards unique")
	for cid in cards:
		_check(Data.CARDS.has(str(cid)) and str(Data.CARDS[str(cid)]["rarity"]) != "starter", "reward card from pool: " + str(cid))
	_check(int(a.pending_reward["credits"]) == int(Data.ENEMIES[a.last_enemy]["credits"]), "base credits match enemy")
	# Different seeds produce different routes or rewards across enough draws.
	var variants: Dictionary = {}
	for i in range(8):
		var r = RunState.new()
		r.start("mira", "DIFF-%d" % i, false, 0)
		variants[str(r.encounters)] = true
	_check(variants.size() >= 2, "different seeds vary routes")


func _test_full_route() -> void:
	var r = RunState.new()
	r.start("vex", "FULL-ROUTE", false, 0)
	_check(r.status == "map", "fresh status map")
	# Encounter 1 normal.
	_fake_win(r, 62)
	_check(r.status == "reward", "win -> reward")
	_check(r.pending_relics.is_empty(), "normal fight no relic")
	var deck_before: int = r.deck.size()
	var taken: String = r.take_card(0)
	_check(taken != "" and r.deck.size() == deck_before + 1, "take card adds to deck")
	_check(r.status == "map" and r.node == 1, "normal reward advances node")
	_check(r.deck.back().has("uid") and r.deck.back().has("upgraded"), "deck entry shape")
	# Encounter 2 normal, skip card.
	_fake_win(r, 60)
	_check(r.pending_relics.is_empty(), "second normal no relic")
	r.skip_card()
	_check(r.status == "map" and r.node == 2, "skip card advances node")
	_check(r.deck.size() == deck_before + 1, "skip does not add card")
	# Encounter 3 elite: card then relic.
	_fake_win(r, 55)
	_check(r.status == "reward" and r.pending_relics.size() == 2, "elite offers 2 modules")
	for rid in r.pending_relics:
		_check(Data.RELICS.has(str(rid)), "relic choice valid")
	_check(not (r.pending_relics as Array).has(""), "relic ids non-empty")
	r.skip_card()
	_check(r.status == "relic", "after card reward -> relic screen")
	var rid_taken: String = r.take_relic(0)
	_check(rid_taken != "" and r.relics.has(rid_taken), "take relic equips")
	_check(r.status == "map" and r.node == 3, "elite relic advances node")
	# Encounter 4 boss: reward + relic -> safehouse.
	_fake_win(r, 50)
	_check(r.pending_relics.size() == 2, "boss offers modules")
	r.take_card(1)
	_check(r.status == "relic", "boss card -> relic")
	r.skip_relic()
	_check(r.status == "safehouse" and r.act == 0, "act boss -> safehouse act still 0")
	# Advance through safehouse.
	r.safehouse_repair()
	_check(r.status == "map" and r.act == 1 and r.node == 0, "safehouse repair advances act")
	# Act 2: 4 fights, using salvage at safehouse.
	for i in range(4):
		_fake_win(r, 55)
		r.skip_card()
		if r.status == "relic":
			r.take_relic(0)
	_check(r.status == "safehouse" and r.act == 1, "act 2 boss -> safehouse")
	var credits_before: int = r.credits
	r.safehouse_salvage()
	_check(r.credits == credits_before + 35, "salvage +35 credits")
	_check(r.status == "map" and r.act == 2 and r.node == 0, "salvage advances to act 3")
	# Act 3: 4 fights -> victory.
	for i in range(4):
		_fake_win(r, 50)
		r.skip_card()
		if r.status == "relic":
			r.take_relic(0)
	_check(r.status == "victory", "act 3 boss -> victory")
	_check(r.combats_won == 12, "12 combats won")
	_check(r.final_score(true) == r.credits + r.hp * 4 + 12 * 12 + 300, "victory score formula")
	# Can't continue actions after victory.
	var gold = r.credits
	r.safehouse_salvage()
	r.take_card(0)
	_check(r.credits == gold and r.status == "victory", "no actions after victory")
	# finish_combat guard: only processes while status == combat.
	var stub = CombatEngine.new()
	stub.phase = "won"
	stub.player = {"hp": 40}
	r.finish_combat(stub)
	_check(r.credits == gold and r.status == "victory", "status guard ignores finish_combat outside combat")


func _test_safehouse() -> void:
	# Upgrade option and heal cap.
	var r = RunState.new()
	r.start("vex", "SAFE-1", false, 0)
	for i in range(4):
		_fake_win(r, 40)
		r.skip_card()
		if r.status == "relic":
			r.skip_relic()
	_check(r.status == "safehouse", "reached safehouse")
	var target := -1
	for i in range(r.deck.size()):
		if not bool(r.deck[i]["upgraded"]):
			target = i
			break
	_check(target >= 0, "has upgradable card")
	var before_up: int = r.upgraded_count()
	_check(r.safehouse_upgrade(target), "upgrade succeeds")
	_check(r.upgraded_count() == before_up + 1, "upgrade count rises")
	_check(r.act == 1 and r.node == 0 and r.status == "map", "upgrade advances act")
	# Cannot upgrade same index again in new state check invalid.
	_check(not r.safehouse_upgrade(0), "upgrade rejected outside safehouse")
	# Repair caps at max HP.
	var r2 = RunState.new()
	r2.start("vex", "SAFE-2", false, 0)
	for i in range(4):
		_fake_win(r2, 40)
		r2.skip_card()
		if r2.status == "relic":
			r2.skip_relic()
	r2.hp = r2.max_hp - 5
	r2.safehouse_repair()
	_check(r2.hp == r2.max_hp, "repair caps at max HP")
	# Upgrading an already upgraded card fails and does not advance.
	var r3 = RunState.new()
	r3.start("vex", "SAFE-3", false, 0)
	for i in range(4):
		_fake_win(r3, 40)
		r3.skip_card()
		if r3.status == "relic":
			r3.skip_relic()
	r3.deck[0]["upgraded"] = true
	_check(not r3.safehouse_upgrade(0), "already upgraded rejected")
	_check(r3.status == "safehouse", "failed upgrade does not advance")
	_check(not r3.safehouse_upgrade(999), "bad index rejected")


func _test_relic_credit_heal() -> void:
	var r = RunState.new()
	r.start("vex", "RELIC-1", false, 0)
	r.hp = 50
	r.relics = ["credit_chip", "vital_core"]
	_fake_win(r, 50)
	_check(r.hp == 58, "Vital Core heals 8 after victory")
	_check(int(r.pending_reward["credits"]) == int(Data.ENEMIES[r.last_enemy]["credits"]) + 20, "Credit Chip adds 20 credits")
	_check(r.credits == int(r.pending_reward["credits"]), "credits added")
	# Healing still caps.
	r.hp = r.max_hp - 3
	# advance to node 1 then fight again
	r.skip_card()
	_fake_win(r, r.max_hp)
	_check(r.hp == r.max_hp, "Vital Core respects max HP")


func _test_state_persistence() -> void:
	if FileAccess.file_exists(SAVE_TEST):
		DirAccess.remove_absolute(SAVE_TEST)
	var g = GameState.new()
	g.save_path = SAVE_TEST
	g.load_state()
	_check(g.runs_completed == 0 and g.wins == 0 and g.unlocked == ["vex"], "defaults")
	g.sound_on = false
	g.reduce_motion = true
	g.high_contrast = true
	g.larger_text = true
	g.save_state()
	var g2 = GameState.new()
	g2.save_path = SAVE_TEST
	g2.load_state()
	_check(not g2.sound_on and g2.reduce_motion and g2.high_contrast and g2.larger_text, "settings persist")
	# Corrupt file falls back safely.
	var f = FileAccess.open(SAVE_TEST, FileAccess.WRITE)
	f.store_string("{not valid json")
	f.close()
	var g3 = GameState.new()
	g3.save_path = SAVE_TEST
	g3.load_state()
	_check(g3.runs_completed == 0 and g3.sound_on, "corrupt save falls back to defaults")
	DirAccess.remove_absolute(SAVE_TEST)


func _test_daily_and_unlocks() -> void:
	if FileAccess.file_exists(SAVE_TEST):
		DirAccess.remove_absolute(SAVE_TEST)
	var g = GameState.new()
	g.save_path = SAVE_TEST
	g.load_state()
	# First completed run (loss) unlocks Mira only.
	var r = RunState.new()
	r.start("vex", "META-1", false, 0)
	r.hp = 0
	r.act = 0
	r.node = 1
	var meta: Dictionary = g.record_run(r, false, "2026-12-23")
	_check(meta["newly_unlocked"] == ["mira"], "first run unlocks Mira")
	_check(g.runs_completed == 1 and g.wins == 0, "loss counted")
	_check(g.is_operator_unlocked("mira") and not g.is_operator_unlocked("hex"), "hex still locked")
	_check(g.threat_max() == 0, "threat locked before first win")
	_check(g.best_act == 0 and meta["score"] == r.final_score(false), "best act and score recorded")
	# Duplicate record ignored.
	var meta2: Dictionary = g.record_run(r, true, "2026-12-23")
	_check(meta2.is_empty() and g.wins == 0, "duplicate record_run ignored")
	# First win unlocks Hex and threat.
	var r2 = RunState.new()
	r2.start("vex", "META-2", false, 0)
	r2.act = 2
	r2.node = 3
	r2.combats_won = 12
	r2.credits = 600
	r2.hp = 40
	var meta3: Dictionary = g.record_run(r2, true, "2026-12-23")
	_check(meta3["newly_unlocked"] == ["hex"], "first win unlocks Hex")
	_check(g.wins == 1 and g.threat_max() == 1, "win unlocks Threat 1")
	_check(g.is_operator_unlocked("hex"), "hex unlocked")
	_check(g.best_score == r2.final_score(true), "best score updated")
	# Daily streak on consecutive days.
	var d1 = RunState.new()
	d1.start("vex", "DAILY-2026-12-22", true, 0)
	d1.credits = 100
	d1.act = 1
	g.record_run(d1, false, "2026-12-22")
	_check(g.daily_streak == 1 and g.daily_last == "2026-12-22", "daily streak starts at 1")
	var d2 = RunState.new()
	d2.start("vex", "DAILY-2026-12-23", true, 0)
	d2.credits = 200
	d2.act = 2
	g.record_run(d2, false, "2026-12-23")
	_check(g.daily_streak == 2, "daily streak increments next day")
	_check(g.daily_best_date == "2026-12-23" and g.daily_best_score == d2.final_score(false), "daily best updated")
	var d3 = RunState.new()
	d3.start("vex", "DAILY-2026-12-25", true, 0)
	d3.credits = 50
	g.record_run(d3, false, "2026-12-25")
	_check(g.daily_streak == 1, "daily streak resets after gap")
	# Threat cap.
	g.wins = 10
	_check(g.threat_max() == 4, "threat max capped at 4")
	g.save_state()
	# Reload keeps unlocks.
	var g2 = GameState.new()
	g2.save_path = SAVE_TEST
	g2.load_state()
	_check(g2.wins == 10 and g2.is_operator_unlocked("hex") and g2.daily_last == "2026-12-25", "meta persists")
	# Reset wipes all.
	g2.reset_all()
	_check(g2.wins == 0 and g2.runs_completed == 0 and g2.unlocked == ["vex"] and not g2.is_operator_unlocked("mira"), "reset wipes progress")
	DirAccess.remove_absolute(SAVE_TEST)