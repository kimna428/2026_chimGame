extends RefCounted

const Registry = preload("res://scripts/tools/registry.gd")
const TABLES := {"tools":"spells","equipment":"equipment","upgrades":"upgrades","enemies":"enemies","stages":"stages","recipes":"recipes","skill_tree":"nodes"}
const STATS := ["rerolls", "physical_attack", "max_hp", "hp_regen", "extra_charges", "defense", "duration", "magic_attack", "max_mana", "mana_regen", "cost_reduction", "initial_xp", "cooldown_reduction", "move_speed", "xp_gain", "haste", "banish", "enchant", "luck", "crit_chance", "crit_multiplier"]
const RULES := {
	"spells":{"name_key":"text","behavior":"text","category":["active_magic","active_physical","passive_magic","passive_physical"],"cooldown":"positive","mana_cost":"number","damage_ratio":"number","level_step":"number","max_level":"count","variants":"ids"},
	"equipment":{"stat":STATS,"amount":"positive","shape":"array","group":["moon","sun"],"link":["moon","sun"],"rarity":["common","rare","epic","legendary","mythic"]},
	"upgrades":{"step":"positive"},
	"milestone":{"stat":STATS,"amount":"positive","every":"count"},
	"enemies":{"tint":"text","mode":["chase","rush","shoot","boss"],"radius":"positive","hp":"positive","speed":"number","damage":"number","xp":"integer"},
	"stages":{"clear_xp":"count","waves":"array"},
	"recipes":{"required":"count","inputs":"array","result":"text"},
	"nodes":{"branch":["strength","magic","dexterity"],"requires":"ids","stat":STATS,"step":"number","max_rank":"count"},
	"balance":{"practice_enemy":"text","base_loot":"ids","boss_loot":"ids","practice_spells":"ids","starters":"ids","dash_wait":"positive","dash_time":"positive","dash_speed":"positive","magnet":"positive","rerolls":"integer","rare_xp":"count","epic_xp":"count","banish":"integer","enchant":"integer","luck":"number","move_speed":"positive","mana_regen":"number","reach":"positive","blink_distance":"positive","shield_time":"positive","beam_length":"positive","physical_attack":"number","magic_attack":"number","max_hp":"positive","max_mana":"positive","starter":"text","power_xp":"array","license_xp":"array","weights":"array","point_cap":"count","min_interval":"positive","reduction_cap":"number"},
	"wave":{"start":"number","enemy":"text","count":"count","interval":"positive"}
}
var index: Dictionary = {}
var balance: Dictionary
var labels: Dictionary

static func accepts(value: Variant, rule: Variant) -> bool:
	if rule is Array:
		return value is String and value in rule
	match rule:
		"string": return value is String
		"text": return value is String and not value.strip_edges().is_empty()
		"array": return value is Array
		"ids":
			if not value is Array:
				return false
			var seen := {}
			for key in value:
				if not accepts(key,"text") or key in seen:
					return false
				seen[key] = true
			return true
	if not (value is float or value is int) or not is_finite(value) or value < 0:
		return false
	match rule:
		"positive": return value > 0
		"integer": return value == floor(value)
		"count": return value > 0 and value == floor(value)
	return rule == "number"

func check(row: Variant, kind: String, path: String) -> String:
	if not row is Dictionary:
		return path + " 객체 필요"
	for key in RULES[kind]:
		if not accepts(row.get(key),RULES[kind][key]):
			return "%s.%s 형식 오류 %s" % [path,key,RULES[kind][key]]
	return ""

func load_all(folder: String = "res://data") -> String:
	var files := {}
	for key in TABLES.keys() + ["balance","localization"]:
		var path := folder.path_join(str(key)+".json")
		var file := FileAccess.open(path,FileAccess.READ)
		if not file:
			return path + " 읽기 실패"
		var parser := JSON.new()
		if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
			return "%s 줄 %d JSON 오류" % [path,parser.get_error_line()]
		files[key] = parser.data
	return validate(files)

func validate(files: Dictionary) -> String:
	index = {}
	for file in TABLES:
		var kind: String = TABLES[file]
		if not files[file].get(kind) is Array:
			return file+".json 배열 필요"
		index[kind] = {}
		var i := 0
		for row in files[file][kind]:
			var path := "%s.json[%d]" % [file,i]
			var issue := check(row,kind,path)
			if issue: return issue
			if not accepts(row.get("id"),"text") or not row.id.is_valid_ascii_identifier() or row.id in index[kind]:
				return path+".id 누락, 형식 오류 또는 중복"
			index[kind][row.id] = row
			i += 1
	balance = files.balance
	var error := check(balance,"balance","balance.json")
	if error: return error
	for stat in STATS:
		if not accepts(balance.get(stat),"number"): return "balance.json "+stat
	if balance.starter not in balance.starters or balance.reduction_cap >= 1 or balance.point_cap > 170:
		return "balance.json starter / reduction_cap / point_cap 오류"
	for key in ["power_xp","license_xp","weights"]:
		var previous := 0
		var total := 0.0
		for n in balance[key]:
			if not accepts(n,"number" if key=="weights" else "count") or (key=="license_xp" and n<=previous):
				return "balance.json "+key
			previous = int(n)
			total += n
		if total <= 0 or (key=="weights" and balance[key].size()!=5):
			return "balance.json "+key
	if not files.localization.get("ko") is Dictionary: return "localization.json ko"
	labels = files.localization.ko
	for key in labels.keys()+["ui.tree","ui.lab","ui.play","ui.title","ui.start","ui.back","ui.pack"]:
		if not accepts(labels.get(key),"text"): return "localization.json "+key
	return references()

func references() -> String:
	for spell in index.spells.values():
		var path: String = "tools.json "+spell.id
		if spell.behavior not in Registry.ACTIONS: return path+".behavior"
		if spell.name_key not in labels or "desc."+spell.id not in labels: return path+".name_key"
		if spell.variants.size()!=3: return path+".variants"
		for key in spell.variants:
			if key not in index.upgrades: return path+".variants"
	for key in index.upgrades:
		if "mod."+key not in labels or "effect."+key not in labels: return "upgrades.json "+key
	for key in ["common","rare","epic","legendary","mythic"]:
		if "rarity."+key not in labels: return "rarity."+key
	for item in index.equipment.values():
		var path: String = "equipment.json "+item.id
		if "gear."+item.id not in labels or item.shape.is_empty(): return path
		var seen := {}
		for xy in item.shape:
			if not xy is Array or xy.size()!=2: return path+".shape"
			if not accepts(xy[0],"integer") or not accepts(xy[1],"integer"): return path+".shape"
			var point := Vector2i(int(xy[0]),int(xy[1]))
			if point in seen or point.x>=6 or point.y>=4: return path+".shape"
			seen[point] = true
	if not balance.base_loot or not balance.boss_loot or not balance.practice_spells: return "balance.json 보상과 실습 목록"
	if balance.practice_enemy not in index.enemies: return "balance.json practice_enemy"
	for id in balance.base_loot+balance.boss_loot:
		if id not in index.equipment: return "equipment.json "+id
	for mob in index.enemies.values():
		if not Color.html_is_valid(mob.tint) or "enemy."+mob.id not in labels: return "enemies.json "+mob.id
	for tool_id in balance.starters+balance.practice_spells:
		if tool_id not in index.spells: return "tools.json 실습 도구 누락 "+tool_id
	if "yard" not in index.stages: return "stages.json yard"
	for stage in index.stages.values():
		if "stage."+stage.id not in labels: return "stages.json "+stage.id
		var start := -1.0
		if stage.waves.is_empty(): return "stages.json waves"
		for wave in stage.waves:
			var issue := check(wave,"wave","stages.json "+stage.id)
			if issue: return issue
			if wave.enemy not in index.enemies or wave.start < start: return "stages.json enemy / start"
			start = wave.start
	var pairs := {}
	for recipe in index.recipes.values():
		var pair: Array = recipe.inputs.duplicate()
		if pair.size()!=2 or recipe.result not in index.equipment: return "recipes.json inputs / result"
		for key in pair:
			if not key is String or key not in index.equipment: return "recipes.json inputs"
		pair.sort()
		if pair in pairs: return "recipes.json 재료 중복"
		pairs[pair] = true
	for node in index.nodes.values():
		if node.has("milestone") and check(node.milestone,"milestone",node.id): return "skill_tree.json "+node.id
		if "node."+node.id not in labels or "branch."+node.branch not in labels:
			return "skill_tree.json "+node.id+" 번역 누락"
	var pending: Array = index.nodes.keys()
	while pending:
		var before := pending.size()
		for key in pending.duplicate():
			var ready := true
			for dependency in index.nodes[key].requires:
				if dependency not in index.nodes: return "skill_tree.json requires"
				if dependency in pending: ready = false
			if ready: pending.erase(key)
		if before == pending.size(): return "skill_tree.json 순환 참조"
	return ""
