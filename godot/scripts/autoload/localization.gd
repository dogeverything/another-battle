extends Node

signal language_changed(lang: String)

const SETTINGS_PATH := "user://settings.cfg"
const LANG_VI := "vi"
const LANG_EN := "en"

var current_lang: String = LANG_VI

const EN_COMMANDERS := {
	"SPLITTER": {
		"title": "Fleet Architect",
		"faction": "Atlantic Alliance",
		"skillName": "Split Formation",
		"phaseLabel": "Deploy Skill",
		"quote": "\"Divide the fleet, double the tactical surprise!\"",
		"description": "Split 1 large unit (> 1 cell) into 2 smaller independent units during deployment.",
		"story": "Once the chief naval architect of the Atlantic Alliance, Kael Vance watched an entire armored armada get wiped out because its hulls were too rigid. From the wreckage, he engineered modular interlocking hulls that split apart mid-sea. To Kael, a warship is never a static target — it is a shifting puzzle that renders enemy radar charts useless.",
		"difficulty": "Medium"
	},
	"PHANTOM": {
		"title": "Deep-Sea Phantom",
		"faction": "Shadow Fleet",
		"skillName": "Phantom Ship",
		"phaseLabel": "Deploy Skill",
		"quote": "\"What they see on radar is only the shadow of death.\"",
		"description": "Adds a 3-cell Phantom decoy ship. Hits register as real hits, and destroying all 3 cells forces the opponent to LOSE THEIR TURN.",
		"story": "No one knows the origin of Vespera Noctis or her unmarked vessel that haunts stormy nights. Renowned for deep-sea mirage emitters, she projects phantom warships with eerily real radar signatures. Enemies pour fire into sinking the illusion, only to find their targeting scrambled and their momentum broken before the true fleet strikes.",
		"difficulty": "Easy"
	},
	"TRAPPER": {
		"name": "Tran Dai Nghia",
		"title": "Ordnance Master",
		"faction": "Vietnam",
		"skillName": "Sensor Traps",
		"phaseLabel": "Deploy Skill",
		"quote": "\"Every enemy sea lane is already caught in our net.\"",
		"description": "Place up to 6 1x1 sensor traps on the enemy board during deployment. Any trap overlapping an enemy unit lights up immediately (including units relocated via Evacuate).",
		"story": "Embodying relentless ordnance ingenuity, Tran Dai Nghia turns every nautical mile of enemy waters into a dense hydro-acoustic sensor web. Rather than relying on brute firepower, he reads enemy deployment habits and lays an inescapable snare from turn zero. Neither stealth nor emergency evacuation can slip past his grid.",
		"difficulty": "Medium"
	},
	"EVACUATOR": {
		"title": "Master of Mobility",
		"faction": "Pacific Navy",
		"skillName": "Evacuate",
		"phaseLabel": "Active Battle Skill",
		"quote": "\"No enemy will ever lock onto our coordinates!\"",
		"description": "Relocate 1 unsunk unit (even if damaged) to unshot cells, clearing old shot traces and concealing prior hits until struck again.",
		"story": "Forged in lightning-fast Pacific engagements amid treacherous currents, Akira Sato believes standing still means defeat. He drills his crews to cut anchor, erase thermal wakes, and vanish silently even with battle damage. Just when enemy gunners think victory is sealed, their shells strike empty water.",
		"difficulty": "Hard"
	},
	"SONAR": {
		"name": "Zi Feiling",
		"title": "Sonar Oracle",
		"faction": "Far East Recon Division",
		"skillName": "Sonar Scan",
		"phaseLabel": "Active Battle Skill",
		"quote": "\"Acoustic lock confirmed. Fire for effect!\"",
		"description": "Call an AWACS flyby to scan a 3x3 area and pinpoint every unshot enemy unit cell without spending your shot.",
		"story": "As the premier hydro-acoustics specialist of the Far East Recon Division, Zi Feiling can distinguish propeller signatures of every ship class across dozens of miles. Paired with high-altitude AWACS patrols, she turns the vast ocean into a transparent board under acoustic waves. One sweep exposes every hidden hull.",
		"difficulty": "Easy"
	},
	"FOG": {
		"title": "Arctic Night",
		"faction": "Arctic Ocean Fleet",
		"skillName": "Arctic Fog",
		"phaseLabel": "Active Battle Skill",
		"quote": "\"In the Arctic fog, their gunners are blind.\"",
		"description": "Shroud enemy radar for 2 turns (blocking Flare Recon and deflecting shots) while wiping shot and recon traces inside a chosen 4x4 zone on your board.",
		"story": "Years guarding frozen polar shipping lanes forged Viktor Krane into a master of extreme-weather warfare. He developed thermal-chaff fog banks laced with electromagnetic interference that swallow sonar pings and recon flares alike. Inside Viktor's blizzard shroud, even the deadliest barrage falls harmlessly into empty sea.",
		"difficulty": "Medium"
	}
}

const EN_UNITS := {
	"command_base": {"name": "Command Base", "shortName": "Base (+)"},
	"carrier": {"name": "Aircraft Carrier", "shortName": "Carrier"},
	"battleship": {"name": "Battleship", "shortName": "Battleship"},
	"cruiser_1": {"name": "Cruiser Alpha", "shortName": "Cruiser α"},
	"cruiser_2": {"name": "Cruiser Bravo", "shortName": "Cruiser β"},
	"scout": {"name": "Scout Ship", "shortName": "Scout"},
	"phantom_decoy": {"name": "Phantom Ship (Decoy)", "shortName": "Phantom"}
}

const EN_AMMO := {
	"STANDARD": {"name": "1x1 Cannon", "shortName": "1x1 Cannon", "description": "Fires at 1 target cell. Unlimited charges."},
	"CLUSTER": {"name": "3x3 Missile", "shortName": "3x3 Missile", "description": "Launches a 3x3 area missile barrage (up to 9 cells). 1 use per match."},
	"RICOCHET": {"name": "Torpedo (+2)", "shortName": "Torpedo +2", "description": "Fires a splitting torpedo hitting the target plus 2 random unshot cells. 1 use per match."}
}

const QUICK_CHAT_VI: Array[String] = [
	"🫡 Hay lắm!",
	"🔥 Căng đấy!",
	"😅 Hú hồn!",
	"🎯 Trúng phóc!",
	"😎 Quá dễ!",
	"🏆 GG!",
	"😤 Không phụt!",
	"😏 Yếu vậy sao?",
	"😱 Ôi bạn ơi!"
]

const QUICK_CHAT_EN: Array[String] = [
	"🫡 Nice shot!",
	"🔥 Getting intense!",
	"😅 Close call!",
	"🎯 Bullseye!",
	"😎 Too easy!",
	"🏆 GG!",
	"😤 Not a scratch!",
	"😏 Is that all?",
	"😱 Watch out!"
]

func _ready() -> void:
	_load_saved_language()

func is_en() -> bool:
	return current_lang == LANG_EN

func pick(vi_text: String, en_text: String) -> String:
	return en_text if current_lang == LANG_EN else vi_text

func set_language(lang: String) -> void:
	var target := LANG_EN if lang == LANG_EN else LANG_VI
	if current_lang == target:
		return
	current_lang = target
	_save_language()
	language_changed.emit(current_lang)

func toggle_language() -> String:
	set_language(LANG_EN if current_lang == LANG_VI else LANG_VI)
	return current_lang

func _load_saved_language() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		var saved := String(cfg.get_value("preferences", "language", LANG_VI))
		if saved == LANG_EN or saved == LANG_VI:
			current_lang = saved

func _save_language() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("preferences", "language", current_lang)
	cfg.save(SETTINGS_PATH)

func commander_field(cmd_id: String, field: String) -> String:
	var cmd := GameConstants.get_commander(cmd_id)
	if current_lang == LANG_EN and EN_COMMANDERS.has(cmd_id):
		var en_cmd: Dictionary = EN_COMMANDERS[cmd_id]
		if en_cmd.has(field):
			return String(en_cmd[field])
	if field == "difficulty":
		var st: Dictionary = cmd.get("stats", {})
		return String(st.get("difficulty", "Trung bình"))
	return String(cmd.get(field, ""))

func unit_name(unit_id: String, short_ver: bool = false, fallback: String = "") -> String:
	if current_lang != LANG_EN:
		return fallback if fallback != "" else unit_id
	var suffix := ""
	var base_id := unit_id
	if unit_id.ends_with("_split_a"):
		base_id = unit_id.trim_suffix("_split_a")
		suffix = " [A]"
	elif unit_id.ends_with("_split_b"):
		base_id = unit_id.trim_suffix("_split_b")
		suffix = " [B]"
	if EN_UNITS.has(base_id):
		var key := "shortName" if short_ver else "name"
		return String(EN_UNITS[base_id][key]) + suffix
	return fallback if fallback != "" else unit_id

func ammo_short_name(ammo_id: String) -> String:
	if current_lang == LANG_EN and EN_AMMO.has(ammo_id):
		return String(EN_AMMO[ammo_id]["shortName"])
	return String(GameConstants.AMMO_TYPES.get(ammo_id, {}).get("shortName", ammo_id))

func skill_restore_label(skill_id: String, fallback: String = "", commander_id: String = "") -> String:
	if current_lang == LANG_EN:
		if skill_id == "CLUSTER":
			return "3x3 Missile"
		if skill_id == "RICOCHET":
			return "Torpedo +2"
		if skill_id == "FLARE":
			return "Recon Flare 3x3"
		if skill_id == "COMMANDER_SKILL":
			if commander_id != "":
				return commander_field(commander_id, "skillName") + " Skill"
			return "Commander Skill"
	return fallback if fallback != "" else skill_id

func quick_chat_lines() -> Array[String]:
	return QUICK_CHAT_EN if current_lang == LANG_EN else QUICK_CHAT_VI
