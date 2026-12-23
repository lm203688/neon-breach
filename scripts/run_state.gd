extends RefCounted
## Run/meta progression state for NEON BREACH. All randomness is derived from
## seed_text + rng_counter so Daily Breach runs replay identically.

const Data = preload("res://scripts/data.gd")

var operator_id := "vex"
var seed_text := "seed"
var daily := false
var threat := 0
var act := 0
var node := 0
var hp := 72
var max_hp := 72
var credits := 0
var deck: Array = []
var next_uid := 1
var relics: Array = []
var encounters: Array = []
var rng_counter := 0
var status := "map"  # map | combat | reward | relic | safehouse | victory | defeat
var pending_reward: Dictionary = {}
var pending_relics: Array = []
var last_enemy := ""
var recorded := false
var combats_won := 0
var defeated_by := ""
var safehouse_note := ""


func start(p_operator: String, p_seed: String, p_daily: bool = false, p_threat: int = 0) -> void:
	operator_id = p_operator
	seed_text = p_seed
	daily = p_daily
	threat = 0 if p_daily else max(0, p_threat)
	rng_counter = 0
	var defn: Dictionary = Data.OPERATORS[operator_id]
	max_hp = int(defn["hp"])
	hp = max_hp
	credits = 0
	deck = Data.starter_deck(operator_id)
	next_uid = deck.size() + 1
	relics = []
	act = 0
	node = 0
	status = "map"
	pending_reward = {}
	pending_relics = []
	last_enemy = ""
	recorded = false
	combats_won = 0
	defeated_by = ""
	safehouse_note = ""
	encounters = []
	for a in range(3):
		var pool: Array = Data.ACTS[a]["normals"].duplicate()
		var first: String = _take_random(pool)
		var second: String = _take_random(pool)
		encounters.append([first, second, str(Data.ACTS[a]["elite"]), str(Data.ACTS[a]["boss"])])


func _next_rand() -> float:
	var r := RandomNumberGenerator.new()
	r.seed = int(hash(seed_text + "|" + str(rng_counter)))
	rng_counter += 1
	return r.randf()


func _randi_range(a: int, b: int) -> int:
	return a + int(floor(_next_rand() * float(b - a + 1)))


func _take_random(arr: Array) -> String:
	if arr.is_empty():
		return ""
	var i: int = _randi_range(0, arr.size() - 1)
	var v: String = str(arr[i])
	arr.remove_at(i)
	return v


func _pick(arr: Array) -> String:
	if arr.is_empty():
		return ""
	return str(arr[_randi_range(0, arr.size() - 1)])


func current_enemy_id() -> String:
	if act < 0 or act >= encounters.size():
		return "probe"
	var list: Array = encounters[act]
	return str(list[clampi(node, 0, list.size() - 1)])


func current_enemy_defn() -> Dictionary:
	return Data.ENEMIES[current_enemy_id()]


func current_act_defn() -> Dictionary:
	return Data.ACTS[clampi(act, 0, Data.ACTS.size() - 1)]


func path_progress() -> float:
	return float(act * 4 + mini(node, 4)) / 12.0


func begin_combat() -> void:
	status = "combat"
	last_enemy = current_enemy_id()
	pending_reward = {}
	pending_relics = []


func finish_combat(eng) -> void:
	if status != "combat":
		return
	if str(eng.phase) == "lost":
		hp = 0
		status = "defeat"
		defeated_by = last_enemy
		return
	if str(eng.phase) != "won":
		return
	hp = max(1, int(eng.player["hp"]))
	combats_won += 1
	var edef: Dictionary = Data.ENEMIES[last_enemy]
	var gained: int = int(edef["credits"])
	for rid in relics:
		if Data.RELICS.has(rid):
			gained += int(Data.RELICS[rid].get("post_credits", 0))
			var heal_amt: int = int(Data.RELICS[rid].get("post_heal", 0))
			if heal_amt > 0:
				hp = mini(max_hp, hp + heal_amt)
	credits += gained
	var tier: String = str(edef["tier"])
	pending_reward = {"credits": gained, "cards": _roll_card_rewards(tier)}
	pending_relics = []
	if tier == "elite" or tier == "boss":
		pending_relics = _roll_relic_choices(2)
	status = "reward"


func _roll_rarity(tier: String) -> String:
	var r: float = _next_rand()
	var rare_chance: float = min(0.34, 0.07 + 0.055 * float(act))
	var uncommon_chance: float = 0.28 + 0.025 * float(act)
	if tier == "elite":
		rare_chance += 0.09
		uncommon_chance += 0.04
	elif tier == "boss":
		rare_chance += 0.13
		uncommon_chance += 0.02
	if r < rare_chance:
		return "rare"
	if r < rare_chance + uncommon_chance:
		return "uncommon"
	return "common"


func _roll_card_rewards(tier: String) -> Array:
	var out: Array = []
	var all_pool: Array = Data.card_pool()
	var guard := 0
	while out.size() < 3 and guard < 60:
		guard += 1
		var rarity: String = _roll_rarity(tier)
		var pool: Array = Data.cards_by_rarity(rarity).duplicate()
		# Remove already offered cards.
		for cid in out:
			pool.erase(cid)
		if pool.is_empty():
			pool = all_pool.duplicate()
			for cid in out:
				pool.erase(cid)
		if pool.is_empty():
			break
		out.append(_pick(pool))
	return out


func _roll_relic_choices(n: int) -> Array:
	var pool: Array = []
	for rid in Data.relic_ids():
		if not relics.has(rid):
			pool.append(rid)
	var out: Array = []
	while out.size() < n and not pool.is_empty():
		out.append(_take_random(pool))
	return out


func _maybe_upgraded() -> bool:
	var chance: float = clamp(0.10 + 0.10 * float(act), 0.0, 0.4)
	return _next_rand() < chance


func take_card(index: int) -> String:
	if status != "reward":
		return ""
	var cards: Array = pending_reward.get("cards", [])
	if index < 0 or index >= cards.size():
		return ""
	var cid: String = str(cards[index])
	deck.append({"uid": next_uid, "id": cid, "upgraded": _maybe_upgraded()})
	next_uid += 1
	pending_reward = {}
	if pending_relics.size() > 0:
		status = "relic"
	else:
		_finish_node()
	return cid


func skip_card() -> void:
	if status != "reward":
		return
	pending_reward = {}
	if pending_relics.size() > 0:
		status = "relic"
	else:
		_finish_node()


func take_relic(index: int) -> String:
	if status != "relic":
		return ""
	if index < 0 or index >= pending_relics.size():
		return ""
	var rid: String = str(pending_relics[index])
	relics.append(rid)
	pending_relics = []
	_finish_node()
	return rid


func skip_relic() -> void:
	if status != "relic":
		return
	pending_relics = []
	_finish_node()


func _finish_node() -> void:
	node += 1
	if node >= 4:
		if act < 2:
			status = "safehouse"
			safehouse_note = ""
		else:
			status = "victory"
	else:
		status = "map"


func safehouse_repair() -> void:
	if status != "safehouse":
		return
	var amount: int = int(round(float(max_hp) * 0.25))
	hp = mini(max_hp, hp + amount)
	safehouse_note = "Patched %d HP." % amount
	advance_act()


func safehouse_salvage() -> void:
	if status != "safehouse":
		return
	credits += 35
	safehouse_note = "Salvaged 35 credits."
	advance_act()


func safehouse_upgrade(deck_index: int) -> bool:
	if status != "safehouse":
		return false
	if deck_index < 0 or deck_index >= deck.size():
		return false
	if bool(deck[deck_index].get("upgraded", false)):
		return false
	deck[deck_index]["upgraded"] = true
	safehouse_note = "%s upgraded." % str(Data.CARDS[str(deck[deck_index]["id"])]["name"])
	advance_act()
	return true


func advance_act() -> void:
	if act < 2:
		act += 1
		node = 0
		status = "map"


func upgraded_count() -> int:
	var n := 0
	for c in deck:
		if bool(c.get("upgraded", false)):
			n += 1
	return n


func final_score(won: bool) -> int:
	return credits + hp * 4 + combats_won * 12 + (300 if won else 0)


func deck_as_cards() -> Array:
	var out: Array = []
	for c in deck:
		out.append(Data.card(str(c["id"]), bool(c.get("upgraded", false))))
	return out