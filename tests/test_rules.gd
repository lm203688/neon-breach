extends SceneTree
## Rules, content integrity and determinism tests for NEON BREACH.

const Data = preload("res://scripts/data.gd")
const CombatEngine = preload("res://scripts/engine.gd")

var passed := 0
var failed := 0


func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		print("FAIL: " + msg)


func _deck(entries: Array) -> Array:
	var out: Array = []
	var uid := 1
	for pair in entries:
		for i in range(int(pair[1])):
			out.append({"uid": uid, "id": str(pair[0]), "upgraded": false})
			uid += 1
	return out


func _find(eng, card_id: String) -> int:
	for i in range(eng.hand.size()):
		if str(eng.hand[i]["id"]) == card_id:
			return i
	return -1


func _play(eng, card_id: String) -> Dictionary:
	var idx: int = _find(eng, card_id)
	if idx < 0:
		return {"ok": false, "reason": "not_in_hand"}
	return eng.play_card(idx)


func _new_engine(deck: Array, enemy_id: String = "probe", operator_id: String = "vex", relics: Array = [], threat: int = 0, seed_val: int = 12345):
	var e = CombatEngine.new()
	e.start_combat(enemy_id, deck, int(Data.OPERATORS[operator_id]["hp"]), int(Data.OPERATORS[operator_id]["hp"]), operator_id, relics, threat, seed_val)
	return e


func _initialize() -> void:
	_test_data()
	_test_link_and_damage()
	_test_statuses_and_block()
	_test_cards_powers()
	_test_relics_and_operators()
	_test_enemy_cycle_and_escape()
	_test_random_soak()
	print("RULES TESTS: %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)


func _test_data() -> void:
	_check(Data.CARDS.size() >= 36, "at least 36 cards")
	_check(Data.ENEMIES.size() >= 15, "at least 15 enemies")
	_check(Data.RELICS.size() >= 10, "at least 10 modules")
	_check(Data.OPERATORS.size() == 3, "3 operators")
	var seen_names: Dictionary = {}
	for cid in Data.CARDS.keys():
		var c: Dictionary = Data.card(str(cid), false)
		_check(Data.COLORS.has(str(c["color"])), "card color valid: " + str(cid))
		_check(str(c["type"]) in ["ATTACK", "SKILL", "POWER"], "card type valid: " + str(cid))
		_check(str(c["rarity"]) in ["starter", "common", "uncommon", "rare"], "rarity valid: " + str(cid))
		_check(Data.card_description(str(cid), false) != "", "description non-empty: " + str(cid))
		_check(Data.card_description(str(cid), true).contains("Upgraded"), "upgrade description: " + str(cid))
		_check(not seen_names.has(str(c["name"])), "unique card name: " + str(c["name"]))
		seen_names[str(c["name"])] = true
		# Upgraded should differ somewhere.
		var up: Dictionary = Data.card(str(cid), true)
		var changed := false
		for k in up.keys():
			if k in ["upgraded"]:
				continue
			if not c.has(k) or str(up[k]) != str(c[k]):
				changed = true
				break
		_check(changed, "card has a real upgrade: " + str(cid))
	for oid in Data.operators_list():
		var o: Dictionary = Data.OPERATORS[oid]
		var total := 0
		for pair in o["deck"]:
			_check(Data.CARDS.has(str(pair[0])), "starter card exists: " + str(pair[0]))
			total += int(pair[1])
		_check(total == 10, "starter deck has 10 cards: " + oid)
		_check(int(o["hp"]) >= 60, "operator hp sane: " + oid)
	for eid in Data.ENEMIES.keys():
		var e: Dictionary = Data.ENEMIES[eid]
		_check(int(e["hp"]) > 0, "enemy hp > 0: " + str(eid))
		_check(int(e["credits"]) > 0, "enemy credits > 0: " + str(eid))
		_check((e["moves"] as Array).size() >= 1, "enemy has moves: " + str(eid))
		for mv in e["moves"]:
			_check(Data.intent_text(mv).strip_edges() != "", "intent text: " + str(eid))
	for rid in Data.RELICS.keys():
		_check(str(Data.RELICS[rid]["desc"]) != "", "relic desc: " + str(rid))
	# Route content for each act: 3 normal, 1 elite, 1 boss.
	for a in range(3):
		var ad: Dictionary = Data.ACTS[a]
		_check((ad["normals"] as Array).size() >= 3, "act has normal pool: %d" % a)
		for eid in ad["normals"] + [ad["elite"], ad["boss"]]:
			_check(Data.ENEMIES.has(str(eid)), "route enemy exists: " + str(eid))
	_check(Data.ENEMIES["warden"]["tier"] == "boss" and Data.ENEMIES["oracle"]["tier"] == "boss" and Data.ENEMIES["archon"]["tier"] == "boss", "three act bosses")


func _test_link_and_damage() -> void:
	# Starter: Vex draws 6 on turn 1 and starts with 3 energy.
	var e = _new_engine(_deck([["spike", 10]]))
	_check(e.hand.size() == 6, "Vex first turn draws 6")
	_check(int(e.player["energy"]) == 3, "start energy 3")
	var r = _play(e, "spike")
	_check(bool(r.get("ok", false)), "spike playable")
	_check(int(e.enemy["hp"]) == 18, "spike deals 6 at Link 1")
	_check(int(e.player["link_count"]) == 1 and str(e.player["link_color"]) == "R", "link set R1")
	_check(int(e.player["energy"]) == 2, "energy spent")
	r = _play(e, "spike")
	_check(int(e.enemy["hp"]) == 10, "second spike at Link 2 deals 8")
	_check(int(e.player["link_count"]) == 2, "link 2")
	_check(abs(e.link_multiplier() - 1.25) < 0.001, "mult 1.25 at link 2")
	_check(int(e.enemy["hp"]) == 10, "enemy hp 10")
	# Energy cannot go negative.
	e.player["energy"] = 0
	var blocked = _play(e, "spike")
	_check(not bool(blocked.get("ok", true)) and str(blocked.get("reason", "")) == "not_enough_energy", "cannot play without energy")
	# Cap at Link 4 and x2.00.
	var e2 = _new_engine(_deck([["spike", 10]]))
	e2.player["energy"] = 10
	for i in range(4):
		_play(e2, "spike")
	_check(int(e2.player["link_count"]) == 4, "link caps at 4")
	_check(abs(e2.link_multiplier() - 2.0) < 0.001, "link x2.00")
	# Damage totals: 6 + 8 (7.5->8) + 9 + 12 (24*0.5) = 35 -> probe 24 dies at some point; use tanky archon for exact.
	e2 = _new_engine(_deck([["spike", 10]]), "archon")
	e2.player["energy"] = 10
	_play(e2, "spike")
	_play(e2, "spike")
	_play(e2, "spike")
	_play(e2, "spike")
	var expected_dmg: int = 6 + int(round(6.0 * 1.25)) + int(round(6.0 * 1.5)) + int(round(6.0 * 2.0))
	_check(int(e2.enemy["hp"]) == int(e2.enemy["max_hp"]) - expected_dmg, "link damage ramp 6+8+9+12")
	# Different colour resets link and multiplier.
	var e3 = _new_engine(_deck([["spike", 6], ["guardian", 4]]))
	_check(_find(e3, "spike") >= 0 and _find(e3, "guardian") >= 0, "mixed hand has both colours")
	_play(e3, "spike")
	_check(int(e3.player["link_count"]) == 1, "R1")
	_play(e3, "guardian")
	_check(str(e3.player["link_color"]) == "C" and int(e3.player["link_count"]) == 1, "colour switch resets link")
	_check(int(e3.player["block"]) == 5, "guardian gives 5 block at x1.00")
	# Vulnerable + amplification + round order.
	var e4 = _new_engine(_deck([["breach", 5], ["spike", 5]]))
	_check(_find(e4, "breach") >= 0, "hand has breach")
	_play(e4, "breach")
	_check(int(e4.enemy["vuln"]) == 2, "breach applies vuln 2")
	_play(e4, "spike")
	_check(int(e4.enemy["hp"]) == 12, "spike vs vuln at link2 = 12")
	var e5 = _new_engine(_deck([["red_room", 5], ["spike", 5]]))
	_play(e5, "red_room")
	_check(int(e5.player["power_amp"]) == 2, "red room power amp 2")
	_play(e5, "spike")
	_check(int(e5.enemy["hp"]) == 14, "amp +2 at link2: (6+2)*1.25=10")
	# Multi-hit card and block interaction.
	var e6 = _new_engine(_deck([["double_tap", 10]]))
	_play(e6, "double_tap")
	_check(int(e6.enemy["hp"]) == 16, "double tap 4x2 = 8")
	# Energy refund and draw cards.
	var e7 = _new_engine(_deck([["overclock", 5], ["flow", 5]]))
	var before_hand: int = e7.hand.size()
	_play(e7, "overclock")
	_check(int(e7.player["energy"]) == 4, "overclock 0-cost gains 1 energy")
	_play(e7, "flow")
	_check(int(e7.player["energy"]) == 3, "flow costs 1")
	_check(e7.hand.size() == before_hand - 2 + 2, "flow draws 2")


func _test_statuses_and_block() -> void:
	# Block absorbs enemy attack and resets next turn.
	var e = _new_engine(_deck([["guardian", 5], ["spike", 5]]))
	_play(e, "guardian")
	_check(int(e.player["block"]) == 5, "guardian block 5")
	e.end_turn()
	_check(int(e.player["hp"]) == 72, "block absorbs probe's 5 damage")
	_check(int(e.player["block"]) == 0, "block resets at start of turn")
	_check(int(e.turn) == 2, "turn increments")
	# Weak reduces enemy attack by 25%.
	var e2 = _new_engine(_deck([["decoy", 5], ["spike", 5]]))
	_play(e2, "decoy")
	_check(int(e2.enemy["weak"]) == 2, "decoy applies weak 2")
	e2.player["block"] = 0
	e2.end_turn()
	_check(int(e2.player["hp"]) == 68, "weak probe deals round(5*0.75)=4")
	_check(int(e2.enemy["weak"]) == 1, "weak decrements at round end")
	# Burn ticks on enemy turn ignoring block, then decrements.
	var e3 = _new_engine(_deck([["combust", 5], ["spike", 5]]))
	_play(e3, "combust")
	_check(int(e3.enemy["burn_dmg"]) == 5 and int(e3.enemy["burn_turns"]) == 3, "combust applies burn 5/3")
	e3.end_turn()
	_check(int(e3.enemy["hp"]) == 19, "burn 5 ticks before enemy acts")
	_check(int(e3.enemy["burn_turns"]) == 2, "burn duration decreases")
	_check(int(e3.player["hp"]) == 67, "probe still attacks for 5")
	# Enemy Vulnerable expires at end of its turn.
	var e4 = _new_engine(_deck([["breach", 5], ["spike", 5]]))
	_play(e4, "breach")
	_check(int(e4.enemy["vuln"]) == 2, "vuln 2 applied")
	e4.end_turn()
	_check(int(e4.enemy["vuln"]) == 1, "vuln ticks to 1")
	_check(int(e4.player["hp"]) == 67, "enemy attack")
	e4.end_turn()
	_check(int(e4.enemy["vuln"]) == 0, "vuln expires")
	# Self damage cannot be blocked and can end a run.
	var e5 = _new_engine(_deck([["blood_code", 10]]))
	e5.player["hp"] = 3
	_play(e5, "blood_code")
	_check(str(e5.phase) == "lost", "self damage can lose the fight")
	# Enemy block persists through player turn then clears at enemy turn start.
	var e6 = _new_engine(_deck([["spike", 10]]))
	e6.end_turn()  # probe uses Taser -> turn 2
	e6.end_turn()  # probe uses Patch, gains 4 block -> turn 3
	_check(int(e6.enemy["block"]) == 4, "probe gained 4 block on Patch")
	_play(e6, "spike")
	_check(int(e6.enemy["hp"]) == 22 and int(e6.enemy["block"]) == 0, "player attack burns enemy block first (6-4=2 hp dmg)")
	e6.end_turn()  # enemy block reset at start of its turn then Taser
	_check(int(e6.enemy["block"]) == 0, "enemy block clears at its turn")
	# Burn kills before enemy attacks.
	var e7 = _new_engine(_deck([["spike", 10]]))
	e7.enemy["hp"] = 4
	e7.enemy["burn_dmg"] = 5
	e7.enemy["burn_turns"] = 1
	e7.end_turn()
	_check(str(e7.phase) == "won" and int(e7.player["hp"]) == 72, "burn kill prevents enemy attack")


func _test_cards_powers() -> void:
	# Power cards stay active and repeat each turn.
	var e = _new_engine(_deck([["capacitor", 5], ["guardian", 5]]))
	_play(e, "capacitor")
	_check(int(e.player["power_energy"]) == 1, "capacitor installs power_energy")
	e.end_turn()
	_check(int(e.player["energy"]) == 4, "capacitor gives 4 energy on turn 2")
	# Packet Sniffer draws extra.
	var e2 = _new_engine(_deck([["sniffer", 5], ["guardian", 5]]))
	_play(e2, "sniffer")
	var hand_before: int = e2.hand.size()
	e2.end_turn()
	_check(e2.hand.size() == hand_before + 1, "sniffer draws +1 at next turn")
	# Zero Trust gives block at turn start.
	var e3 = _new_engine(_deck([["zero_trust", 5], ["guardian", 5]]))
	e3.player["energy"] = 5
	_play(e3, "zero_trust")
	_check(int(e3.player["power_block"]) == 3, "zero trust power block")
	e3.end_turn()
	# probe attacks 5, block 3 from start-of-turn -> 2 through to hp 70; new turn start adds 3 block.
	_check(int(e3.player["hp"]) == 67, "power block only starts on next turn")
	_check(int(e3.player["block"]) == 3, "power block refreshed at turn start")
	# Exhaust removes card from cycle.
	var e4 = _new_engine(_deck([["feedback", 5], ["spike", 5]]))
	_play(e4, "feedback")
	_check(int(e4.player["energy"]) == 4, "feedback net +1 energy")
	_check(e4.exhaust_pile.size() == 1, "feedback exhausts")
	_check(e4.total_cards() == 10, "cards conserved in exhaust")
	# Zero Latency boosts multiplier.
	var e5 = _new_engine(_deck([["zero_latency", 5], ["spike", 5]]))
	e5.player["energy"] = 5
	_play(e5, "zero_latency")
	_play(e5, "spike")
	_check(abs(e5.link_multiplier() - 1.25) < 0.001, "zero latency adds +0.25 at link1 (1.25)")
	# Cold Storage refund at Veil link 3 (it is a C-card payoff for C chains).
	var e6 = _new_engine(_deck([["guardian", 6], ["cold_storage", 4]]))
	e6.player["energy"] = 10
	_play(e6, "guardian")
	_play(e6, "guardian")
	_check(int(e6.player["link_count"]) == 2, "two guardians link 2")
	var en_before: int = int(e6.player["energy"])
	_play(e6, "cold_storage")
	_check(int(e6.player["link_count"]) == 3, "link 3 on third Veil card")
	_check(int(e6.player["energy"]) == en_before - 1 + 1, "cold storage refunds 1 energy at link 3")
	# Relay refunds at Flux link 2.
	var e6b = _new_engine(_deck([["arc", 5], ["relay", 5]]))
	e6b.player["energy"] = 5
	_play(e6b, "arc")
	en_before = int(e6b.player["energy"])
	_play(e6b, "relay")
	_check(int(e6b.player["energy"]) == en_before - 1 + 1, "relay refunds 1 energy at link 2")
	# Upgrade changes numbers.
	var up_card: Dictionary = Data.card("spike", true)
	_check(int(up_card["dmg"]) == 9, "spike+ dmg 9")
	# Input validation.
	var e7 = _new_engine(_deck([["spike", 10]]))
	_check(not bool(e7.play_card(99).get("ok", true)), "bad hand index rejected")
	_check(not bool(e7.play_card(-1).get("ok", true)), "negative hand index rejected")


func _test_relics_and_operators() -> void:
	var d: Array = _deck([["spike", 10]])
	var e = _new_engine(d, "probe", "vex", ["mirror_cache"])
	_check(int(e.player["block"]) == 6, "Mirror Cache start block 6")
	e.end_turn()
	_check(int(e.player["hp"]) == 72, "Mirror Cache absorbs probe hit")
	var e2 = _new_engine(d, "probe", "vex", ["surge_cell"])
	_check(int(e2.player["energy"]) == 4, "Surge Cell +1 turn-1 energy")
	var e3 = _new_engine(d, "probe", "vex", ["amber_lens"])
	_check(e3.hand.size() == 7, "Amber Lens +1 first-turn draw")
	var e4 = _new_engine(d, "probe", "vex", ["red_lens"])
	_play(e4, "spike")
	_check(int(e4.enemy["hp"]) == 16, "Red Lens attack +2")
	var e5 = _new_engine(_deck([["guardian", 5], ["spike", 5]]), "probe", "vex", ["cyan_lens"])
	_play(e5, "guardian")
	_check(int(e5.player["block"]) == 7, "Cyan Lens block +2")
	var e6 = _new_engine(d, "probe", "vex", ["link_stabilizer"])
	_play(e6, "spike")
	_check(int(e6.player["link_count"]) == 2, "Link Stabilizer first card +1 link")
	_check(int(e6.enemy["hp"]) == 16, "Link Stabilizer boosts first spike to 8")
	var e7 = _new_engine(d, "probe", "vex", ["thorn_protocol"])
	e7.end_turn()
	_check(int(e7.enemy["hp"]) == 21, "Thorn Protocol deals 3 back")
	_check(int(e7.player["hp"]) == 67, "Thorn Protocol player still hit")
	var e8 = _new_engine(d, "probe", "vex", ["battery_core"])
	e8.end_turn()
	_check(int(e8.player["energy"]) == 4, "Battery Core +1 every turn")
	var e9 = _new_engine(d, "probe", "vex", ["echo_shard"])
	_play(e9, "spike")
	_check(abs(e9.link_multiplier() - 1.25) < 0.001, "Echo Shard +25% multiplier")
	_check(int(e9.enemy["hp"]) == 16, "Echo Shard boosts spike to 8")
	# Operators.
	var m = _new_engine(d, "probe", "mira", [])
	_play(m, "spike")
	_check(int(m.enemy["hp"]) == 16, "Mira start +2 Amplify")
	var h = _new_engine(_deck([["arc", 10]]), "probe", "hex", [])
	_check(int(h.enemy["burn_dmg"]) == 4 and int(h.enemy["burn_turns"]) == 3, "Hex applies opening burn")
	h.end_turn()
	_check(int(h.enemy["hp"]) == 20, "Hex burn ticks 4")
	# Threat scaling.
	var t = _new_engine(d, "probe", "vex", [], 2)
	_check(int(t.enemy["max_hp"]) == int(round(24.0 * 1.32)), "Threat 2 scales HP +32%")
	t.end_turn()
	_check(int(t.player["hp"]) == 65, "Threat 2 adds +2 enemy damage (5+2=7)")


func _test_enemy_cycle_and_escape() -> void:
	var e = _new_engine(_deck([["spike", 10]]))
	_check(e.intent_preview()["name"] == "Taser", "probe opens Taser")
	e.end_turn()
	_check(e.intent_preview()["name"] == "Patch", "probe second move Patch")
	e.end_turn()
	_check(int(e.enemy["block"]) == 4, "Patch granted 4 block")
	# Boss patterns and preview text.
	for eid in ["warden", "oracle", "archon"]:
		var b = _new_engine(_deck([["spike", 10]]), eid)
		_check(str(b.intent_preview()["text"]).begins_with("Attack"), "boss intent readable: " + eid)
		for i in range(6):
			b.player["hp"] = 999
			b.player["max_hp"] = 999
			b.end_turn()
		_check(str(b.phase) == "player" or str(b.phase) == "lost", "boss survives cycles without crash: " + eid)
	# Hand limit 10 and reshuffle.
	var small: Array = _deck([["spike", 3]])
	var e2 = _new_engine(small)
	_check(e2.hand.size() == 3, "small deck draws all 3")
	_play(e2, "spike")
	e2.end_turn()
	# After end turn, discard should be reshuffled next turn (3 cards in deck cycle).
	_check(e2.hand.size() == 3, "discard reshuffles into next hand")
	_check(e2.total_cards() == 3, "cards never duplicated")
	# Enemy death marks won.
	var e3 = _new_engine(_deck([["spike", 10]]))
	e3.enemy["hp"] = 3
	_play(e3, "spike")
	_check(str(e3.phase) == "won", "lethal marks phase won")
	var after = e3.play_card(0)
	_check(not bool(after.get("ok", true)), "no actions after victory")


func _test_random_soak() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var all_enemies: Array = Data.ENEMIES.keys()
	all_enemies.sort()
	for run_i in range(30):
		var eid: String = str(all_enemies[run_i % all_enemies.size()])
		var pool: Array = Data.card_pool()
		var deck: Array = []
		for i in range(14):
			deck.append({"uid": i + 1, "id": str(pool[rng.randi_range(0, pool.size() - 1)]), "upgraded": rng.randf() < 0.25})
		var op: String = Data.operators_list()[run_i % 3]
		var e = CombatEngine.new()
		e.start_combat(eid, deck, 999, 999, op, [], 0, 1000 + run_i)
		var steps := 0
		while str(e.phase) == "player" and steps < 80:
			steps += 1
			var played := false
			for i in range(e.hand.size()):
				var c: Dictionary = e.hand[i]
				if int(c.get("cost", 0)) <= int(e.player["energy"]):
					# Avoid self-kill in soak; random plays otherwise.
					if int(c.get("self_dmg", 0)) > 0 and int(e.player["hp"]) <= int(c["self_dmg"]):
						continue
					var r: Dictionary = e.play_card(i)
					if bool(r.get("ok", false)):
						played = true
						break
			if str(e.phase) != "player":
				break
			if not played:
				e.end_turn()
		_check(steps < 80, "soak terminates: %s (%d steps)" % [eid, steps])
		_check(e.total_cards() == 14, "soak card conservation: %s" % eid)