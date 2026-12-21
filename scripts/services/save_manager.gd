extends RefCounted
const DB = preload("res://scripts/services/data_db.gd")
const Bag = preload("res://scripts/inventory/bag.gd")
const DEFAULT := {"version":2,"license_level":1,"total_xp":0,"ranks":{},"first_results":[],"unlocks":[],"gear":[],"clears":[],"work":{}}
var db: DB
var path: String
var status := ""
var blocked := false

func _init(source: DB, location: String = "user://save.json") -> void:
	db = source
	path = location

func fresh() -> Dictionary:
	var data := DEFAULT.duplicate(true)
	for key in db.balance.base_loot:
		data.gear.append(Bag.piece(key))
	return data

func migrate(data: Dictionary) -> Dictionary:
	if data.get("version")!=1 or data.size()!=6: return data
	var updated := fresh()
	for field in ["total_xp","license_level","ranks","first_results","unlocks"]:
		if not data.has(field): return {}
		updated[field] = data[field]
	return updated

func valid(data: Dictionary) -> bool:
	if data.size()!=DEFAULT.size() or not DB.accepts(data.get("version"),"count") or data.version!=2:
		return false
	if not DB.accepts(data.get("total_xp"),"integer") or not DB.accepts(data.get("license_level"),"count"):
		return false
	var level := 1
	for threshold in db.balance.license_xp:
		if data.total_xp >= threshold: level += 1
	if level!=data.license_level or not data.get("ranks") is Dictionary: return false
	var spent := 0
	for key in data.ranks:
		if key not in db.index.nodes or not DB.accepts(data.ranks[key],"count"): return false
		var node: Dictionary = db.index.nodes[key]
		if data.ranks[key]>node.max_rank: return false
		for required in node.requires:
			if required not in data.ranks: return false
		spent += int(data.ranks[key])
	if spent>mini(level-1,int(db.balance.point_cap)): return false
	for field in ["first_results","unlocks"]:
		if not DB.accepts(data.get(field),"ids"): return false
		for key in data[field]:
			if key not in db.index.spells and key not in db.index.equipment: return false
	if not DB.accepts(data.get("clears"),"ids") or not data.get("gear") is Array or not data.get("work") is Dictionary: return false
	for id in data.clears:
		if id not in db.index.stages: return false
	for id in data.work:
		if id not in db.index.recipes or not DB.accepts(data.work[id],"integer"): return false
	for item in data.gear:
		if not item is Dictionary or not item.get("id") is String or item.id not in db.index.equipment: return false
		for axis in ["x","y"]:
			if not DB.accepts(item.get(axis),"integer") and item.get(axis)!=-1: return false
			if item[axis]>=6: return false
		if not DB.accepts(item.get("turn"),"integer") or item.turn>=4: return false
	if not Bag.new(db,data).rebuild(): return false
	return true

func read_file(location: String) -> Dictionary:
	var file := FileAccess.open(location,FileAccess.READ)
	if not file: return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text())!=OK or not parser.data is Dictionary: return {}
	return parser.data

func restore() -> Dictionary:
	blocked = false
	status = "새 프로필"
	for location in [path,path+".bak"]:
		if not FileAccess.file_exists(location): continue
		var data := migrate(read_file(location))
		if data.has("version") and data.version!=1 and data.version!=2:
			status = "지원하지 않는 저장 버전"
			blocked = true
			return {}
		if valid(data):
			status = "불러오기 완료" if location==path else "백업 복구"
			if location!=path and not write(data):
				status = "백업 사용 중 · 복구 쓰기 실패"
			return data
		blocked = true
		status = "저장 파일 손상"
		# 다음 후보가 유효하면 복구 쓰기를 허용한다.
		if location==path and FileAccess.file_exists(path+".bak"): blocked = false
	return {} if blocked else fresh()

func write(data: Dictionary) -> bool:
	if blocked or not valid(data): return false
	var temp := path+".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if not file: return false
	file.store_string(JSON.stringify(data))
	file.close()
	if not valid(read_file(temp)): return false
	var old := migrate(read_file(path))
	if old.has("version") and old.version!=1 and old.version!=2: return false
	if valid(old):
		if DirAccess.copy_absolute(path,path+".bak.tmp")!=OK: return false
		if DirAccess.rename_absolute(path+".bak.tmp",path+".bak")!=OK: return false
	return DirAccess.rename_absolute(temp,path)==OK
