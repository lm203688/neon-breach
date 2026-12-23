extends RefCounted
## Deterministic, UI-independent combat rules for NEON BREACH.

const Data = preload("res://scripts/data.gd")

var rng := RandomNumberGenerator.new()
var player: Dictionary = {}
var enemy: Dictionary = {}
var draw_pile: Array = []
var hand: Array = []
var discard_pile: Array = []
var exhaust_pile: Array = []
var powers: Array = []
var relic_ids: Array = []
var operator_id := "vex"
var op_passive_id := ""
var op_passive_value := 0
var threat := 0
var turn := 0
var phase := "player"  # player | won | lost
var events: Array = []
var last_link_gain := 0
var last_multiplier := 1.0
var last_card_name := ""
var last_card_color := ""


func start_combat(enemy_id: String, deck: Array, hp: int, max_hp: int, p_operator_id: String, p_relics: Array, p_threat: int, seed_value: int = 0) -> void:
	assert(Data.ENEMIES.has(enemy_id), "Unknown enemy: " + enemy_id)
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	threat = p_threat
	relic_ids = p_relics.duplicate()
	operator_id = p_operator_id
	var op_def: Dictionary = Data.OPERATORS[operator_id]
	op_passive_id = str(op_def.get("passive_id", ""))
	op_passive_value = int(op_def.get("passive_value", 0))

	var edef: Dictionary = Data.ENEMIES[enemy_id]
	var scaled_hp: int = int(round(float(edef["hp"]) * (1.0 + 0.16 * float(threat))))
	enemy = {
		"id": enemy_id,
		"name": str(edef["name"]),
		"hp": scaled_hp,
		"max_hp": scaled_hp,
		"block": 0,
		"str": 0,
		"weak": 0,
		"vuln": 0,
		"burn_dmg": 0,
		"burn_turns": 0,
		"move_index": 0,
		"glyph": str(edef["glyph"]),
		"tint": edef["tint"],
		"tier": str(edef["tier"]),
		"moves": edef["moves"],
	}
	player = {
		"hp": hp,
		"max_hp": max_hp,
		"block": 0,
		"energy": 0,
		"max_energy": 3,
		"str": 0,
		"weak": 0,
		"vuln": 0,
		"burn_dmg": 0,
		"burn_turns": 0,
		"power_amp": 0,
		"power_draw": 0,
		"power_block": 0,
		"power_energy": 0,
		"power_link_bonus": 0,
		"link_color": "",
		"link_count": 0,
	}
	if op_passive_id == "start_str":
		player["str"] += op_passive_value
	elif op_passive_id == "start_burn":
		enemy["burn_dmg"] = max(int(enemy["burn_dmg"]), op_passive_value)
		enemy["burn_turns"] = max(int(enemy["burn_turns"]), 3)

	draw_pile = []
	for c in deck:
		if c.has("color"):
			draw_pile.append(c.duplicate(true))
		else:
			draw_pile.append(Data.card(str(c["id"]), bool(c.get("upgraded", false))))
	discard_pile = []
	exhaust_pile = []
	powers = []
	hand = []
	turn = 0
	phase = "player"
	events = []
	last_link_gain = 0
	last_multiplier = 1.0
	last_card_name = ""
	last_card_color = ""
	_shuffle(draw_pile)
	_log("BREACH STARTED: %s" % enemy["name"])
	start_turn()


func _shuffle(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func _log(text: String) -> void:
	events.append(text)
	if events.size() > 80:
		events = events.slice(events.size() - 60, events.size())


func _relic_sum(key: String) -> int:
	var total := 0
	for rid in relic_ids:
		if Data.RELICS.has(rid):
			total += int(Data.RELICS[rid].get(key, 0))
	return total


func link_multiplier() -> float:
	var count: int = clampi(int(player.get("link_count", 0)), 1, 4)
	var base_table := [0.0, 1.0, 1.25, 1.5, 2.0]
	var mult: float = float(base_table[count])
	mult += 0.25 * float(player.get("power_link_bonus", 0))
	mult += 0.25 * float(_relic_sum("link_mult_bonus"))
	return mult


func link_max_multiplier() -> float:
	var mult: float = 2.0
	mult += 0.25 * float(player.get("power_link_bonus", 0))
	mult += 0.25 * float(_relic_sum("link_mult_bonus"))
	return mult


func link_next_multiplier() -> float:
	var count: int = clampi(int(player.get("link_count", 0)), 1, 4)
	if count >= 4:
		return link_max_multiplier()
	var base_table := [0.0, 1.0, 1.25, 1.5, 2.0]
	var mult: float = float(base_table[count + 1])
	mult += 0.25 * float(player.get("power_link_bonus", 0))
	mult += 0.25 * float(_relic_sum("link_mult_bonus"))
	return mult


func link_label() -> String:
	if int(player.get("link_count", 0)) <= 0:
		return "LINK —"
	return "LINK x%.2f" % link_multiplier()


func draw_cards(n: int) -> int:
	var drawn := 0
	for i in range(n):
		if hand.size() >= 10:
			break
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				break
			draw_pile = discard_pile
			discard_pile = []
			_shuffle(draw_pile)
			_log("Reshuffled discard into deck.")
		if draw_pile.is_empty():
			break
		hand.append(draw_pile.pop_back())
		drawn += 1
	return drawn


func start_turn() -> void:
	if phase != "player":
		return
	turn += 1
	player["block"] = 0
	player["energy"] = int(player["max_energy"]) + int(player["power_energy"]) + _relic_sum("max_energy_bonus")
	if turn == 1:
		player["energy"] += _relic_sum("first_turn_energy")
		player["block"] += _relic_sum("start_block")
	if int(player["power_block"]) > 0:
		player["block"] += int(player["power_block"])
	var n: int = 5 + int(player["power_draw"])
	if turn == 1:
		n += _relic_sum("start_draw")
		if op_passive_id == "first_draw":
			n += op_passive_value
	draw_cards(n)
	_log("— Turn %d —" % turn)


func card_cost_for_hand(card: Dictionary) -> int:
	return int(card.get("cost", 0))


func play_card(hand_index: int) -> Dictionary:
	if phase != "player":
		return {"ok": false, "reason": "not_player_turn"}
	if hand_index < 0 or hand_index >= hand.size():
		return {"ok": false, "reason": "bad_index"}
	var c: Dictionary = hand[hand_index]
	var cost: int = int(c.get("cost", 0))
	if cost > int(player["energy"]):
		return {"ok": false, "reason": "not_enough_energy"}
	hand.remove_at(hand_index)
	player["energy"] = int(player["energy"]) - cost
	last_card_name = Data.card_name(c)
	last_card_color = str(c["color"])

	# ── Link chain update ────────────────────────────────────────────────────
	var prev_color: String = str(player["link_color"])
	var prev_count: int = int(player["link_count"])
	var c_color: String = str(c["color"])
	if prev_count == 0:
		player["link_color"] = c_color
		player["link_count"] = 1 + _relic_sum("link_headstart")
	elif c_color == prev_color and prev_count < 4:
		player["link_count"] = mini(4, prev_count + 1)
	elif c_color == prev_color:
		player["link_count"] = 4
	else:
		player["link_color"] = c_color
		player["link_count"] = 1
	last_link_gain = int(player["link_count"]) - prev_count
	var link_count: int = int(player["link_count"])
	var mult: float = link_multiplier()
	last_multiplier = mult

	# ── Damage ───────────────────────────────────────────────────────────────
	var base_dmg: int = int(c.get("dmg", 0))
	if base_dmg > 0:
		base_dmg += int(c.get("bonus_per_link", 0)) * max(0, link_count - 1)
		if int(c.get("bonus_vuln", 0)) > 0 and int(enemy["vuln"]) > 0:
			base_dmg += int(c["bonus_vuln"])
		base_dmg += int(player["str"]) + int(player["power_amp"]) + _relic_sum("attack_bonus")
		if int(player["weak"]) > 0:
			base_dmg = int(round(float(base_dmg) * 0.75))
		var per_hit: int = int(round(float(base_dmg) * mult))
		if int(enemy["vuln"]) > 0:
			per_hit = int(round(float(per_hit) * 1.5))
		var hits: int = int(c.get("hits", 1))
		for i in range(hits):
			_damage_enemy(max(0, per_hit))
			if phase == "won":
				break
		_log("%s hits for %d%s." % [last_card_name, max(0, per_hit), (" x%d" % hits) if hits > 1 else ""])

	# ── Block ────────────────────────────────────────────────────────────────
	var base_block: int = int(c.get("block", 0))
	if base_block > 0 or int(c.get("block_per_link", 0)) > 0:
		base_block += int(c.get("block_per_link", 0)) * max(0, link_count - 1)
		if int(c.get("block", 0)) > 0:
			base_block += _relic_sum("block_bonus")
		var gained_block: int = int(round(float(base_block) * mult))
		player["block"] = int(player["block"]) + gained_block
		_log("%s grants %d Block." % [last_card_name, gained_block])

	if phase == "player":
		# ── Status effects on enemy ──────────────────────────────────────────
		if int(c.get("vuln", 0)) > 0:
			enemy["vuln"] = int(enemy["vuln"]) + int(c["vuln"])
		if int(c.get("weak", 0)) > 0:
			enemy["weak"] = int(enemy["weak"]) + int(c["weak"])
		if int(c.get("burn", 0)) > 0:
			enemy["burn_dmg"] = max(int(enemy["burn_dmg"]), int(c["burn"]))
			enemy["burn_turns"] = max(int(enemy["burn_turns"]), int(c.get("burn_turns", 3)))
		# ── Draw / energy / self effects ─────────────────────────────────────
		if int(c.get("draw", 0)) > 0:
			draw_cards(int(c["draw"]))
		if int(c.get("energy", 0)) > 0:
			player["energy"] = int(player["energy"]) + int(c["energy"])
		if int(c.get("if_link_energy", 0)) > 0 and link_count >= int(c.get("if_link_energy_at", 2)):
			player["energy"] = int(player["energy"]) + int(c["if_link_energy"])
		if int(c.get("heal", 0)) > 0:
			player["hp"] = mini(int(player["max_hp"]), int(player["hp"]) + int(c["heal"]))
		if int(c.get("str", 0)) > 0:
			player["str"] = int(player["str"]) + int(c["str"])
		if int(c.get("self_dmg", 0)) > 0:
			_damage_player_direct(int(c["self_dmg"]), "Blood Code")
		# ── Powers ───────────────────────────────────────────────────────────
		for pk in ["power_amp", "power_draw", "power_block", "power_energy", "power_link_bonus"]:
			if int(c.get(pk, 0)) > 0:
				player[pk] = int(player[pk]) + int(c[pk])
				_log("%s installs: %s +%d." % [last_card_name, pk.trim_prefix("power_"), int(c[pk])])

	# ── Card destination ─────────────────────────────────────────────────────
	if str(c["type"]) == "POWER":
		powers.append(c)
	elif bool(c.get("exhaust", false)):
		exhaust_pile.append(c)
	else:
		discard_pile.append(c)

	if phase == "player" and int(enemy["hp"]) <= 0:
		phase = "won"
	if phase == "player" and int(player["hp"]) <= 0:
		phase = "lost"
	return {"ok": true, "card": c, "mult": mult, "link": link_count}


func _damage_enemy(amount: int) -> void:
	if amount <= 0:
		return
	var remaining: int = amount
	if int(enemy["block"]) > 0:
		var absorbed: int = mini(int(enemy["block"]), remaining)
		enemy["block"] = int(enemy["block"]) - absorbed
		remaining -= absorbed
	if remaining > 0:
		enemy["hp"] = max(0, int(enemy["hp"]) - remaining)
	if int(enemy["hp"]) <= 0 and phase == "player":
		phase = "won"
		_log("%s is purged!" % enemy["name"])


func _damage_enemy_direct(amount: int, label: String) -> void:
	if amount <= 0 or phase != "player":
		return
	enemy["hp"] = max(0, int(enemy["hp"]) - amount)
	_log("%s: %s takes %d." % [label, enemy["name"], amount])
	if int(enemy["hp"]) <= 0:
		phase = "won"
		_log("%s is purged!" % enemy["name"])


func _damage_player(amount: int, label: String) -> void:
	if amount <= 0 or phase != "player":
		return
	var remaining: int = amount
	if int(player["block"]) > 0:
		var absorbed: int = mini(int(player["block"]), remaining)
		player["block"] = int(player["block"]) - absorbed
		remaining -= absorbed
	if remaining > 0:
		player["hp"] = max(0, int(player["hp"]) - remaining)
	if int(player["hp"]) <= 0:
		phase = "lost"
		_log("CONNECTION SEVERED.")


func _damage_player_direct(amount: int, label: String) -> void:
	if amount <= 0 or phase != "player":
		return
	player["hp"] = max(0, int(player["hp"]) - amount)
	_log("%s: you lose %d HP." % [label, amount])
	if int(player["hp"]) <= 0:
		phase = "lost"
		_log("CONNECTION SEVERED.")


func current_enemy_move() -> Dictionary:
	var moves: Array = enemy["moves"]
	if moves.is_empty():
		return {}
	return moves[int(enemy["move_index"]) % moves.size()]


func intent_preview() -> Dictionary:
	var mv: Dictionary = current_enemy_move()
	var txt: String = Data.intent_text(mv, threat, int(enemy["str"]), int(enemy["weak"]) > 0, int(player["vuln"]) > 0)
	return {"move": mv, "name": str(mv.get("name", "")), "text": txt}


func end_turn() -> void:
	if phase != "player":
		return
	for c in hand:
		discard_pile.append(c)
	hand.clear()
	# Burn on player ticks at end of player's turn.
	if int(player["burn_turns"]) > 0:
		_damage_player_direct(int(player["burn_dmg"]), "Burn")
		player["burn_turns"] = int(player["burn_turns"]) - 1
		if int(player["burn_turns"]) <= 0:
			player["burn_dmg"] = 0
		if phase != "player":
			return
	_enemy_turn()


func _enemy_turn() -> void:
	if phase != "player":
		return
	# Enemy block expires at the start of its own turn.
	enemy["block"] = 0
	# Burn on enemy ticks before it acts.
	if int(enemy["burn_turns"]) > 0:
		_damage_enemy_direct(int(enemy["burn_dmg"]), "Burn")
		enemy["burn_turns"] = int(enemy["burn_turns"]) - 1
		if int(enemy["burn_turns"]) <= 0:
			enemy["burn_dmg"] = 0
		if phase != "player":
			return

	var mv: Dictionary = current_enemy_move()
	_log("%s uses %s." % [enemy["name"], str(mv.get("name", "Glitch"))])
	if int(mv.get("str", 0)) > 0:
		enemy["str"] = int(enemy["str"]) + int(mv["str"])
	if int(mv.get("block", 0)) > 0:
		enemy["block"] = int(enemy["block"]) + int(mv["block"])
	if int(mv.get("heal", 0)) > 0:
		enemy["hp"] = mini(int(enemy["max_hp"]), int(enemy["hp"]) + int(mv["heal"]))

	if int(mv.get("dmg", 0)) > 0:
		var raw: int = int(mv["dmg"]) + int(enemy["str"]) + threat
		if int(enemy["weak"]) > 0:
			raw = int(round(float(raw) * 0.75))
		if int(player["vuln"]) > 0:
			raw = int(round(float(raw) * 1.5))
		var hits: int = int(mv.get("hits", 1))
		for i in range(hits):
			_damage_player(max(0, raw), "hit")
			if phase == "lost":
				break
		if phase == "lost":
			return
		var thorns: int = _relic_sum("thorns")
		if thorns > 0:
			_damage_enemy(thorns)
			_log("Thorn Protocol strikes back for %d." % thorns)
			if phase == "won":
				return

	if int(mv.get("weak", 0)) > 0:
		player["weak"] = int(player["weak"]) + int(mv["weak"])
	if int(mv.get("vuln", 0)) > 0:
		player["vuln"] = int(player["vuln"]) + int(mv["vuln"])
	if int(mv.get("burn", 0)) > 0:
		player["burn_dmg"] = max(int(player["burn_dmg"]), int(mv["burn"]))
		player["burn_turns"] = max(int(player["burn_turns"]), 3)

	enemy["move_index"] = int(enemy["move_index"]) + 1
	# Debuffs tick down at the end of the round (after the enemy acts).
	enemy["weak"] = max(0, int(enemy["weak"]) - 1)
	enemy["vuln"] = max(0, int(enemy["vuln"]) - 1)
	player["weak"] = max(0, int(player["weak"]) - 1)
	player["vuln"] = max(0, int(player["vuln"]) - 1)

	start_turn()


func total_cards() -> int:
	return draw_pile.size() + hand.size() + discard_pile.size() + exhaust_pile.size() + powers.size()