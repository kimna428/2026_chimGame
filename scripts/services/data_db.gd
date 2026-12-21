extends RefCounted

const TABLES := {"tools":"tools","enemies":"enemies","stages":"stages","recipes":"recipes","skill_tree":"nodes"}
const RULES := {
	"tools":{"name_key":"text","sprite":"string","behavior":["thrust"],"category":["active_magic","active_physical","passive_magic","passive_physical"],"rarity":["common","rare","epic","legendary","mythic"],"tags":"ids","cooldown":"positive","mana_cost":"number","damage_ratio":"number","level_step":"number","max_level":"count","connections":"array"},
	"enemies":{"hp":"positive","speed":"number","damage":"number","xp":"integer"},
	"stages":{"waves":"array"},
	"recipes":{"inputs":"array","result":"text"},
	"nodes":{"branch":["strength","magic","dexterity"],"requires":"ids","stat":["physical_attack","magic_attack","max_hp","max_mana"],"step":"number","max_rank":"count"},
	"balance":{"physical_attack":"number","magic_attack":"number","max_hp":"positive","max_mana":"positive","starter":"text","power_xp":"array","license_xp":"array","weights":"array","point_cap":"count","min_interval":"positive","reduction_cap":"number"},
	"wave":{"start":"number","enemy":"text","count":"count","interval":"positive"},
	"connection":{"type":["if_connected_to_tag","for_each_connected","for_each_empty_slot"],"stat":["damage_ratio"],"bonus":"number"}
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
	if balance.starter not in index.tools or balance.reduction_cap >= 1 or balance.point_cap > 170:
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
	for key in labels.keys()+["ui.title","ui.start","ui.back","ui.up","ui.save","ui.reset"]:
		if not accepts(labels.get(key),"text"): return "localization.json "+key
	return references()

func references() -> String:
	var tags := {}
	for tool in index.tools.values():
		for tag in tool.tags: tags[tag] = true
	for tool in index.tools.values():
		var path: String = "tools.json "+tool.id
		if tool.name_key not in labels: return path+".name_key"
		if tool.sprite != "" and not tool.sprite.begins_with("res://"): return path+".sprite"
		for link in tool.connections:
			var issue := check(link,"connection",path+".connections")
			if issue: return issue
			if link.type=="if_connected_to_tag" and (not accepts(link.get("tag"),"text") or link.tag not in tags):
				return path+".connections.tag"
	for stage in index.stages.values():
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
		if pair.size()!=2 or recipe.result not in index.tools: return "recipes.json inputs / result"
		for key in pair:
			if not key is String or key not in index.tools: return "recipes.json inputs"
		pair.sort()
		if pair in pairs: return "recipes.json 재료 중복"
		pairs[pair] = true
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
