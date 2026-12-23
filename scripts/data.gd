extends RefCounted
## NEON BREACH — static rules data: colours, cards, operators, modules, enemies.

const TITLE := "NEON BREACH"
const SUBTITLE := "A CYBER-DECK ROGUELIKE"

const COLORS := {
	"R": {"name": "BREACH", "short": "BR", "hex": "ff3b81", "rgb": Color(1.0, 0.231, 0.506), "dark": Color(0.36, 0.06, 0.17), "role": "Damage & Vulnerable"},
	"C": {"name": "VEIL", "short": "VE", "hex": "2ee6ff", "rgb": Color(0.180, 0.902, 1.0), "dark": Color(0.04, 0.25, 0.32), "role": "Block, Draw & Weaken"},
	"A": {"name": "FLUX", "short": "FL", "hex": "ffd23f", "rgb": Color(1.0, 0.824, 0.247), "dark": Color(0.34, 0.25, 0.04), "role": "Energy & Link tempo"},
}

const RARITY_COLORS := {
	"starter": Color(0.66, 0.71, 0.80),
	"common": Color(0.84, 0.88, 0.94),
	"uncommon": Color(0.31, 0.94, 0.78),
	"rare": Color(1.0, 0.81, 0.30),
}

# Card effect keys understood by engine.gd:
# cost, dmg, hits, block, draw, energy, heal, self_dmg, str, vuln, weak, burn, burn_turns,
# power_amp, power_draw, power_block, power_energy, power_link_bonus,
# bonus_per_link (damage), block_per_link, bonus_vuln, if_link_energy_at, if_link_energy,
# exhaust, type, color, rarity.
const CARDS := {
	# ── BREACH (R) ────────────────────────────────────────────────────────────
	"spike": {
		"name": "Spike", "color": "R", "type": "ATTACK", "rarity": "starter", "cost": 1,
		"dmg": 6, "upgrade": {"dmg": 9},
	},
	"razor": {
		"name": "Razor", "color": "R", "type": "ATTACK", "rarity": "common", "cost": 1,
		"dmg": 5, "bonus_per_link": 2, "upgrade": {"dmg": 7},
	},
	"double_tap": {
		"name": "Double Tap", "color": "R", "type": "ATTACK", "rarity": "common", "cost": 1,
		"dmg": 4, "hits": 2, "upgrade": {"dmg": 5},
	},
	"breach": {
		"name": "Breach", "color": "R", "type": "SKILL", "rarity": "common", "cost": 1,
		"vuln": 2, "draw": 1, "upgrade": {"vuln": 3},
	},
	"spark": {
		"name": "Spark", "color": "R", "type": "ATTACK", "rarity": "common", "cost": 0,
		"dmg": 3, "upgrade": {"dmg": 5},
	},
	"chain_blade": {
		"name": "Chain Blade", "color": "R", "type": "ATTACK", "rarity": "uncommon", "cost": 1,
		"dmg": 7, "bonus_per_link": 3, "upgrade": {"dmg": 9},
	},
	"fracture": {
		"name": "Fracture", "color": "R", "type": "ATTACK", "rarity": "uncommon", "cost": 2,
		"dmg": 10, "bonus_vuln": 8, "upgrade": {"dmg": 14},
	},
	"execution": {
		"name": "Execution", "color": "R", "type": "ATTACK", "rarity": "uncommon", "cost": 2,
		"dmg": 16, "upgrade": {"dmg": 22},
	},
	"blood_code": {
		"name": "Blood Code", "color": "R", "type": "SKILL", "rarity": "uncommon", "cost": 0,
		"self_dmg": 3, "energy": 1, "draw": 2, "upgrade": {"self_dmg": 1},
	},
	"combust": {
		"name": "Combust", "color": "R", "type": "SKILL", "rarity": "uncommon", "cost": 1,
		"burn": 5, "burn_turns": 3, "upgrade": {"burn": 8},
	},
	"core_overload": {
		"name": "Core Overload", "color": "R", "type": "ATTACK", "rarity": "rare", "cost": 3,
		"dmg": 28, "exhaust": true, "upgrade": {"dmg": 38},
	},
	"ghost_strike": {
		"name": "Ghost Strike", "color": "R", "type": "ATTACK", "rarity": "rare", "cost": 2,
		"dmg": 16, "bonus_per_link": 6, "upgrade": {"dmg": 20},
	},
	"red_room": {
		"name": "Red Room", "color": "R", "type": "POWER", "rarity": "rare", "cost": 1,
		"power_amp": 2, "upgrade": {"power_amp": 3},
	},
	# ── VEIL (C) ──────────────────────────────────────────────────────────────
	"guardian": {
		"name": "Firewall", "color": "C", "type": "SKILL", "rarity": "starter", "cost": 1,
		"block": 5, "upgrade": {"block": 8},
	},
	"veil": {
		"name": "Veil", "color": "C", "type": "SKILL", "rarity": "common", "cost": 1,
		"block": 4, "draw": 1, "upgrade": {"block": 6},
	},
	"pulse": {
		"name": "Pulse", "color": "C", "type": "SKILL", "rarity": "common", "cost": 1,
		"block": 4, "weak": 1, "upgrade": {"block": 7},
	},
	"mirror": {
		"name": "Mirror", "color": "C", "type": "SKILL", "rarity": "common", "cost": 1,
		"block": 4, "block_per_link": 2, "upgrade": {"block": 6},
	},
	"encrypt": {
		"name": "Encrypt", "color": "C", "type": "SKILL", "rarity": "common", "cost": 1,
		"block": 7, "upgrade": {"block": 10},
	},
	"ghost_wall": {
		"name": "Ghost Wall", "color": "C", "type": "SKILL", "rarity": "uncommon", "cost": 2,
		"block": 13, "upgrade": {"block": 18},
	},
	"icebreak": {
		"name": "Icebreak", "color": "C", "type": "ATTACK", "rarity": "uncommon", "cost": 1,
		"dmg": 6, "block": 6, "upgrade": {"dmg": 9, "block": 9},
	},
	"decoy": {
		"name": "Decoy", "color": "C", "type": "SKILL", "rarity": "uncommon", "cost": 1,
		"block": 4, "weak": 2, "upgrade": {"block": 7},
	},
	"sniffer": {
		"name": "Packet Sniffer", "color": "C", "type": "POWER", "rarity": "uncommon", "cost": 1,
		"power_draw": 1, "upgrade": {"power_draw": 2},
	},
	"reverse_trace": {
		"name": "Reverse Trace", "color": "C", "type": "SKILL", "rarity": "uncommon", "cost": 2,
		"weak": 2, "vuln": 2, "upgrade": {"weak": 3, "vuln": 3},
	},
	"zero_trust": {
		"name": "Zero Trust", "color": "C", "type": "POWER", "rarity": "rare", "cost": 2,
		"power_block": 3, "upgrade": {"power_block": 4},
	},
	"cold_storage": {
		"name": "Cold Storage", "color": "C", "type": "SKILL", "rarity": "rare", "cost": 1,
		"block": 8, "if_link_energy_at": 3, "if_link_energy": 1, "upgrade": {"block": 12},
	},
	"ghost_echo": {
		"name": "Ghost Echo", "color": "C", "type": "SKILL", "rarity": "rare", "cost": 1,
		"block": 5, "block_per_link": 3, "upgrade": {"block": 7},
	},
	# ── FLUX (A) ──────────────────────────────────────────────────────────────
	"overclock": {
		"name": "Overclock", "color": "A", "type": "SKILL", "rarity": "starter", "cost": 0,
		"energy": 1, "upgrade": {"draw": 1},
	},
	"surge": {
		"name": "Surge", "color": "A", "type": "ATTACK", "rarity": "common", "cost": 1,
		"dmg": 5, "draw": 1, "upgrade": {"dmg": 7},
	},
	"flow": {
		"name": "Flow", "color": "A", "type": "SKILL", "rarity": "common", "cost": 1,
		"draw": 2, "upgrade": {"draw": 3},
	},
	"arc": {
		"name": "Arc", "color": "A", "type": "ATTACK", "rarity": "common", "cost": 0,
		"dmg": 4, "upgrade": {"dmg": 6},
	},
	"charge": {
		"name": "Charge", "color": "A", "type": "SKILL", "rarity": "common", "cost": 1,
		"energy": 1, "draw": 1, "upgrade": {"draw": 2},
	},
	"relay": {
		"name": "Relay", "color": "A", "type": "SKILL", "rarity": "common", "cost": 1,
		"draw": 1, "if_link_energy_at": 2, "if_link_energy": 1, "upgrade": {"draw": 2},
	},
	"capacitor": {
		"name": "Capacitor", "color": "A", "type": "POWER", "rarity": "uncommon", "cost": 1,
		"power_energy": 1, "upgrade": {"cost": 0},
	},
	"short_circuit": {
		"name": "Short Circuit", "color": "A", "type": "ATTACK", "rarity": "uncommon", "cost": 1,
		"dmg": 7, "burn": 4, "burn_turns": 3, "upgrade": {"dmg": 10},
	},
	"feedback": {
		"name": "Feedback", "color": "A", "type": "SKILL", "rarity": "uncommon", "cost": 1,
		"energy": 2, "exhaust": true, "upgrade": {"energy": 3},
	},
	"chain_react": {
		"name": "Chain React", "color": "A", "type": "ATTACK", "rarity": "uncommon", "cost": 2,
		"dmg": 8, "hits": 2, "upgrade": {"dmg": 11},
	},
	"sync_spike": {
		"name": "Sync Spike", "color": "A", "type": "ATTACK", "rarity": "uncommon", "cost": 1,
		"dmg": 5, "bonus_per_link": 4, "upgrade": {"dmg": 7},
	},
	"infinite_loop": {
		"name": "Infinite Loop", "color": "A", "type": "SKILL", "rarity": "rare", "cost": 2,
		"draw": 3, "energy": 1, "upgrade": {"draw": 4},
	},
	"zero_latency": {
		"name": "Zero Latency", "color": "A", "type": "POWER", "rarity": "rare", "cost": 2,
		"power_link_bonus": 1, "upgrade": {"cost": 1},
	},
	"omega_burst": {
		"name": "Omega Burst", "color": "A", "type": "ATTACK", "rarity": "rare", "cost": 3,
		"dmg": 22, "draw": 2, "energy": 1, "exhaust": true, "upgrade": {"dmg": 30},
	},
}

const OPERATORS := {
	"vex": {
		"name": "VEX", "role": "SWITCHBLADE", "hp": 72,
		"deck": [["spike", 5], ["guardian", 4], ["overclock", 1]],
		"passive_id": "first_draw", "passive_value": 1,
		"passive": "First turn: draw +1 card.",
		"bio": "Freelance edge-runner. Balanced Breach and Veil kit for any route through Aurora-9.",
		"unlock": "default", "color": "C",
	},
	"mira": {
		"name": "MIRA", "role": "CHAIN ARTIST", "hp": 64,
		"deck": [["spike", 4], ["guardian", 4], ["overclock", 1], ["flow", 1]],
		"passive_id": "start_str", "passive_value": 2,
		"passive": "Start each combat with +2 Amplify.",
		"bio": "Ex-security architect who turned the arcology's own protocols against it. Rewards clean colour chains.",
		"unlock": "run", "color": "R",
	},
	"hex": {
		"name": "HEX", "role": "FIREWALL SAINT", "hp": 62,
		"deck": [["arc", 4], ["guardian", 3], ["spark", 2], ["overclock", 1]],
		"passive_id": "start_burn", "passive_value": 4,
		"passive": "Enemies start combat with Burn 4 (3 turns).",
		"bio": "A rogue process in a borrowed body. Flux-heavy deck that ignites targets and never stops moving.",
		"unlock": "win", "color": "A",
	},
}

const RELICS := {
	"mirror_cache": {"name": "Mirror Cache", "rarity": "common", "start_block": 6,
		"desc": "Start each combat with 6 Block.", "glyph": "shield"},
	"surge_cell": {"name": "Surge Cell", "rarity": "common", "first_turn_energy": 1,
		"desc": "Gain +1 Energy on turn 1.", "glyph": "bolt"},
	"red_lens": {"name": "Red Lens", "rarity": "common", "attack_bonus": 2,
		"desc": "Attacks deal +2 damage.", "glyph": "blade"},
	"cyan_lens": {"name": "Cyan Lens", "rarity": "common", "block_bonus": 2,
		"desc": "Cards that grant Block grant +2 Block.", "glyph": "shield"},
	"amber_lens": {"name": "Amber Lens", "rarity": "common", "start_draw": 1,
		"desc": "Draw +1 card on turn 1.", "glyph": "card"},
	"link_stabilizer": {"name": "Link Stabilizer", "rarity": "uncommon", "link_headstart": 1,
		"desc": "Your first card each combat gains +1 Link.", "glyph": "link"},
	"thorn_protocol": {"name": "Thorn Protocol", "rarity": "uncommon", "thorns": 3,
		"desc": "When an enemy attacks, deal 3 damage back.", "glyph": "thorn"},
	"vital_core": {"name": "Vital Core", "rarity": "common", "post_heal": 8,
		"desc": "Heal 8 HP after each victory.", "glyph": "heart"},
	"credit_chip": {"name": "Credit Chip", "rarity": "common", "post_credits": 20,
		"desc": "Gain +20 extra credits after each victory.", "glyph": "chip"},
	"battery_core": {"name": "Battery Core", "rarity": "rare", "max_energy_bonus": 1,
		"desc": "Gain +1 Energy every turn.", "glyph": "battery"},
	"echo_shard": {"name": "Echo Shard", "rarity": "rare", "link_mult_bonus": 1,
		"desc": "Link multiplier +25%.", "glyph": "echo"},
}

const ENEMIES := {
	# ── ACT I — THE EDGE ──────────────────────────────────────────────────────
	"probe": {
		"name": "PATROL PROBE", "act": 0, "tier": "normal", "hp": 24, "credits": 14, "glyph": "probe",
		"tint": Color(0.18, 0.90, 1.0),
		"moves": [
			{"name": "Taser", "dmg": 5},
			{"name": "Patch", "block": 4},
		],
	},
	"drone": {
		"name": "SENTRY DRONE", "act": 0, "tier": "normal", "hp": 30, "credits": 16, "glyph": "drone",
		"tint": Color(0.18, 0.90, 1.0),
		"moves": [
			{"name": "Needle", "dmg": 4, "hits": 2},
			{"name": "Harden", "block": 6},
			{"name": "Burst", "dmg": 8},
		],
	},
	"runner": {
		"name": "RIVAL RUNNER", "act": 0, "tier": "normal", "hp": 34, "credits": 18, "glyph": "runner",
		"tint": Color(1.0, 0.23, 0.51),
		"moves": [
			{"name": "Backslash", "dmg": 7},
			{"name": "Cloak", "block": 5, "weak": 1},
			{"name": "Execute", "dmg": 10},
		],
	},
	"turret": {
		"name": "RELAY TURRET", "act": 0, "tier": "normal", "hp": 38, "credits": 18, "glyph": "turret",
		"tint": Color(1.0, 0.82, 0.25),
		"moves": [
			{"name": "Volley", "dmg": 5, "hits": 2},
			{"name": "Lock", "block": 7},
			{"name": "Overheat", "dmg": 11},
		],
	},
	"riot_frame": {
		"name": "RIOT FRAME", "act": 0, "tier": "elite", "hp": 64, "credits": 36, "glyph": "frame",
		"tint": Color(1.0, 0.55, 0.18),
		"moves": [
			{"name": "Slam", "dmg": 10},
			{"name": "Brace", "block": 8, "str": 2},
			{"name": "Sweep", "dmg": 8},
		],
	},
	"warden": {
		"name": "WARDEN // LATCH", "act": 0, "tier": "boss", "hp": 104, "credits": 62, "glyph": "warden",
		"tint": Color(1.0, 0.23, 0.51),
		"moves": [
			{"name": "Gate Slam", "dmg": 12},
			{"name": "Lockdown", "block": 10, "weak": 1},
			{"name": "Overrun", "dmg": 6, "hits": 2},
			{"name": "Suppress", "dmg": 9, "vuln": 1},
		],
	},
	# ── ACT II — THE SPIRE ────────────────────────────────────────────────────
	"hunter": {
		"name": "PACKET HUNTER", "act": 1, "tier": "normal", "hp": 50, "credits": 24, "glyph": "hunter",
		"tint": Color(0.18, 0.90, 1.0),
		"moves": [
			{"name": "Pierce", "dmg": 9},
			{"name": "Mark", "dmg": 5, "vuln": 1},
			{"name": "Double Shot", "dmg": 6, "hits": 2},
		],
	},
	"mimic": {
		"name": "BLACK ICE", "act": 1, "tier": "normal", "hp": 46, "credits": 26, "glyph": "mimic",
		"tint": Color(0.65, 0.45, 1.0),
		"moves": [
			{"name": "Mirror Edge", "dmg": 8},
			{"name": "Shell", "block": 10},
			{"name": "Glitch", "dmg": 5, "weak": 1},
		],
	},
	"weaver": {
		"name": "TRACE WEAVER", "act": 1, "tier": "normal", "hp": 54, "credits": 26, "glyph": "weaver",
		"tint": Color(1.0, 0.82, 0.25),
		"moves": [
			{"name": "Thread", "dmg": 7, "burn": 4},
			{"name": "Weave", "block": 8, "str": 2},
			{"name": "Snare", "dmg": 9, "weak": 1},
		],
	},
	"censor": {
		"name": "CENSOR ENGINE", "act": 1, "tier": "elite", "hp": 88, "credits": 56, "glyph": "censor",
		"tint": Color(1.0, 0.55, 0.18),
		"moves": [
			{"name": "Audit", "dmg": 12},
			{"name": "Redact", "block": 12, "vuln": 1},
			{"name": "Purge", "dmg": 7, "hits": 2},
		],
	},
	"oracle": {
		"name": "ORACLE // MIRAGE", "act": 1, "tier": "boss", "hp": 154, "credits": 86, "glyph": "oracle",
		"tint": Color(0.65, 0.45, 1.0),
		"moves": [
			{"name": "Future Sight", "dmg": 14},
			{"name": "Fork", "dmg": 8, "hits": 2},
			{"name": "Veil", "block": 14, "str": 2},
			{"name": "Hex", "dmg": 6, "weak": 2, "vuln": 2},
		],
	},
	# ── ACT III — THE CORE ────────────────────────────────────────────────────
	"shade": {
		"name": "NULL SHADE", "act": 2, "tier": "normal", "hp": 62, "credits": 32, "glyph": "shade",
		"tint": Color(0.65, 0.45, 1.0),
		"moves": [
			{"name": "Null Blade", "dmg": 11},
			{"name": "Fade", "block": 14},
			{"name": "Eclipse", "dmg": 8, "weak": 2},
		],
	},
	"seraph": {
		"name": "SERAPH WARDEN", "act": 2, "tier": "normal", "hp": 70, "credits": 34, "glyph": "seraph",
		"tint": Color(0.18, 0.90, 1.0),
		"moves": [
			{"name": "Judgement", "dmg": 15},
			{"name": "Halo", "block": 12, "str": 2},
			{"name": "Storm", "dmg": 6, "hits": 3},
		],
	},
	"executor": {
		"name": "EXECUTOR", "act": 2, "tier": "normal", "hp": 76, "credits": 34, "glyph": "executor",
		"tint": Color(1.0, 0.23, 0.51),
		"moves": [
			{"name": "Sentencing", "dmg": 14},
			{"name": "Chain", "dmg": 9, "weak": 2},
			{"name": "Overkill", "dmg": 20},
		],
	},
	"herald": {
		"name": "HERALD OF NULL", "act": 2, "tier": "elite", "hp": 114, "credits": 80, "glyph": "herald",
		"tint": Color(1.0, 0.55, 0.18),
		"moves": [
			{"name": "Proclamation", "dmg": 18},
			{"name": "Shroud", "block": 16, "str": 2},
			{"name": "Toll", "dmg": 8, "hits": 2, "burn": 4},
		],
	},
	"archon": {
		"name": "ARCHON // NULL", "act": 2, "tier": "boss", "hp": 214, "credits": 120, "glyph": "archon",
		"tint": Color(1.0, 0.23, 0.51),
		"moves": [
			{"name": "Zero Day", "dmg": 18},
			{"name": "Firewall", "block": 20, "str": 3},
			{"name": "Flood", "dmg": 9, "hits": 3},
			{"name": "Entropy", "dmg": 12, "vuln": 2, "weak": 2},
		],
	},
}

const ACTS := [
	{
		"name": "ACT I", "title": "THE EDGE", "tag": "LOWER ARCORLOGY · SLUMS GRID",
		"normals": ["probe", "drone", "runner", "turret"], "elite": "riot_frame", "boss": "warden",
		"bg": ["#090a1a", "#14112e", "#2a0d2f"],
	},
	{
		"name": "ACT II", "title": "THE SPIRE", "tag": "MID ARCORLOGY · DATA TENEMENTS",
		"normals": ["hunter", "mimic", "weaver"], "elite": "censor", "boss": "oracle",
		"bg": ["#06101f", "#0b2030", "#1a1b45"],
	},
	{
		"name": "ACT III", "title": "THE CORE", "tag": "ROOT ARCORLOGY · ZERO FLOOR",
		"normals": ["shade", "seraph", "executor"], "elite": "herald", "boss": "archon",
		"bg": ["#0a0414", "#1c0626", "#3a0a24"],
	},
]


static func card(id: String, upgraded: bool = false) -> Dictionary:
	assert(CARDS.has(id), "Unknown card: " + id)
	var c: Dictionary = CARDS[id].duplicate(true)
	if upgraded and c.has("upgrade"):
		var up: Dictionary = c["upgrade"]
		for k in up.keys():
			c[k] = up[k]
	c["id"] = id
	c["upgraded"] = upgraded
	if not c.has("hits"):
		c["hits"] = 1
	return c


static func card_name(c: Dictionary) -> String:
	return str(c["name"]) + ("+" if bool(c.get("upgraded", false)) else "")


static func card_short_type(c: Dictionary) -> String:
	match str(c["type"]):
		"ATTACK":
			return "ATK"
		"SKILL":
			return "SKL"
		"POWER":
			return "PWR"
	return str(c["type"])


static func card_description(id: String, upgraded: bool = false) -> String:
	var c := card(id, upgraded)
	var parts: Array = []
	var t: String = str(c["type"])
	if int(c.get("dmg", 0)) > 0:
		var hits: int = int(c.get("hits", 1))
		var d: int = int(c["dmg"])
		if hits > 1:
			parts.append("Deal %d damage %d times." % [d, hits])
		else:
			parts.append("Deal %d damage." % d)
	if int(c.get("bonus_per_link", 0)) > 0:
		parts.append("+%d damage per extra Link." % int(c["bonus_per_link"]))
	if int(c.get("bonus_vuln", 0)) > 0:
		parts.append("+%d damage if Vulnerable." % int(c["bonus_vuln"]))
	if int(c.get("block", 0)) > 0:
		parts.append("Gain %d Block." % int(c["block"]))
	if int(c.get("block_per_link", 0)) > 0:
		parts.append("+%d Block per extra Link." % int(c["block_per_link"]))
	if int(c.get("vuln", 0)) > 0:
		parts.append("Apply %d Vulnerable." % int(c["vuln"]))
	if int(c.get("weak", 0)) > 0:
		parts.append("Apply %d Weaken." % int(c["weak"]))
	if int(c.get("burn", 0)) > 0:
		parts.append("Apply Burn %d for %d turns." % [int(c["burn"]), int(c.get("burn_turns", 3))])
	if int(c.get("draw", 0)) > 0:
		parts.append("Draw %d." % int(c["draw"]))
	if int(c.get("energy", 0)) > 0:
		parts.append("Gain %d Energy." % int(c["energy"]))
	if int(c.get("heal", 0)) > 0:
		parts.append("Heal %d HP." % int(c["heal"]))
	if int(c.get("str", 0)) > 0:
		parts.append("Gain +%d Amplify." % int(c["str"]))
	if int(c.get("self_dmg", 0)) > 0:
		parts.append("Lose %d HP." % int(c["self_dmg"]))
	if int(c.get("if_link_energy", 0)) > 0:
		parts.append("At Link %d+: gain %d Energy." % [int(c.get("if_link_energy_at", 2)), int(c["if_link_energy"])])
	if int(c.get("power_amp", 0)) > 0:
		parts.append("Attacks deal +%d damage." % int(c["power_amp"]))
	if int(c.get("power_draw", 0)) > 0:
		parts.append("Draw +%d at turn start." % int(c["power_draw"]))
	if int(c.get("power_block", 0)) > 0:
		parts.append("Gain %d Block at turn start." % int(c["power_block"]))
	if int(c.get("power_energy", 0)) > 0:
		parts.append("Gain +%d Energy each turn." % int(c["power_energy"]))
	if int(c.get("power_link_bonus", 0)) > 0:
		parts.append("Link multiplier +%d%s." % [int(c["power_link_bonus"]) * 25, "%"])
	if bool(c.get("exhaust", false)):
		parts.append("Exhaust.")
	var txt: String = " ".join(parts)
	if bool(c.get("upgraded", false)):
		txt += " [Upgraded]"
	return txt


static func intent_text(move: Dictionary, dmg_bonus: int = 0, strength: int = 0, weaken: bool = false, player_vuln: bool = false) -> String:
	var parts: Array = []
	if int(move.get("dmg", 0)) > 0:
		var base: int = int(move["dmg"]) + int(strength) + dmg_bonus
		if weaken:
			base = int(round(float(base) * 0.75))
		if player_vuln:
			base = int(round(float(base) * 1.5))
		var hits: int = int(move.get("hits", 1))
		if hits > 1:
			parts.append("Attack %d x%d" % [base, hits])
		else:
			parts.append("Attack %d" % base)
	if int(move.get("block", 0)) > 0:
		parts.append("Block %d" % int(move["block"]))
	if int(move.get("str", 0)) > 0:
		parts.append("Amplify +%d" % int(move["str"]))
	if int(move.get("weak", 0)) > 0:
		parts.append("Weaken %d" % int(move["weak"]))
	if int(move.get("vuln", 0)) > 0:
		parts.append("Vulnerable %d" % int(move["vuln"]))
	if int(move.get("burn", 0)) > 0:
		parts.append("Burn %d" % int(move["burn"]))
	if int(move.get("heal", 0)) > 0:
		parts.append("Repair %d" % int(move["heal"]))
	return " / ".join(parts)


static func operators_list() -> Array:
	return ["vex", "mira", "hex"]


static func card_pool() -> Array:
	var out: Array = []
	for k in CARDS.keys():
		if str(CARDS[k]["rarity"]) != "starter":
			out.append(k)
	out.sort()
	return out


static func cards_by_rarity(rarity: String) -> Array:
	var out: Array = []
	for k in CARDS.keys():
		if str(CARDS[k]["rarity"]) == rarity:
			out.append(k)
	out.sort()
	return out


static func relic_ids() -> Array:
	var out: Array = RELICS.keys()
	out.sort()
	return out


static func starter_deck(operator_id: String) -> Array:
	var deck: Array = []
	var defn: Dictionary = OPERATORS[operator_id]
	var uid := 1
	for pair in defn["deck"]:
		for i in range(int(pair[1])):
			deck.append({"uid": uid, "id": str(pair[0]), "upgraded": false})
			uid += 1
	return deck


static func operator_deck_size(operator_id: String) -> int:
	var n := 0
	for pair in OPERATORS[operator_id]["deck"]:
		n += int(pair[1])
	return n